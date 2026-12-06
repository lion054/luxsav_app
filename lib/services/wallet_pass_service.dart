import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/models/trip_plan.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:luxsav_companion/models/voucher.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum WalletTarget { google, apple }

/// What happened when a pass was added.
enum WalletResult {
  /// Handed to the phone's wallet.
  added,

  /// The template's stand-in: the pass was built and remembered as added, but
  /// no wallet was called. It becomes [added] once a signing service exists.
  preview,

  failed,
}

/// The pass for a voucher, in each wallet's own format. These are the
/// documents a signing service turns into something the wallet accepts.
class WalletPassBuilder {
  WalletPassBuilder._();

  static const _green = '#1F4D3A';

  /// A Google Wallet *generic pass object*
  /// (https://developers.google.com/wallet/generic). Google needs it inside a
  /// JWT signed with the issuer's service-account key: that must happen on a
  /// server, never in the app. The result is opened as
  /// `https://pay.google.com/gp/v/save/<jwt>`.
  static Map<String, dynamic> google(
    Voucher v,
    TripPlan plan, {
    String issuerId = 'ISSUER_ID',
    String classSuffix = 'luxsav_voucher',
  }) => {
    'id': '$issuerId.${_safe(v.reference)}',
    'classId': '$issuerId.$classSuffix',
    'state': 'ACTIVE',
    'hexBackgroundColor': _green,
    'cardTitle': _text('LuxSav'),
    'header': _text(v.service.name),
    'subheader': _text(plan.title),
    'textModulesData': [
      {'id': 'when', 'header': 'When', 'body': v.when},
      {'id': 'who', 'header': 'Who', 'body': v.who},
      {'id': 'ref', 'header': 'Booking reference', 'body': v.shown},
    ],
    'barcode': {
      'type': 'QR_CODE',
      'value': v.qrData,
      'alternateText': v.shown,
    },
  };

  /// An Apple Wallet `pass.json` (event ticket style,
  /// https://developer.apple.com/documentation/walletpasses/pass). Apple needs
  /// it zipped with its images and signed with the Pass Type ID certificate
  /// into a `.pkpass`, on a server. Opening that file's https address in Safari
  /// offers "Add to Apple Wallet".
  static Map<String, dynamic> apple(
    Voucher v,
    TripPlan plan, {
    String passTypeId = 'pass.com.luxsav.voucher',
    String teamId = 'TEAM_ID',
  }) => {
    'formatVersion': 1,
    'passTypeIdentifier': passTypeId,
    'teamIdentifier': teamId,
    'serialNumber': v.reference,
    'organizationName': 'LuxSav',
    'description': '${v.service.name}, ${plan.title}',
    'logoText': 'LuxSav',
    'foregroundColor': 'rgb(255, 255, 255)',
    'backgroundColor': 'rgb(31, 77, 58)',
    'labelColor': 'rgb(214, 184, 122)',
    if (v.at != null)
      'relevantDate': DateFormat("yyyy-MM-dd'T'HH:mm:ssZ").format(v.at!),
    'barcodes': [
      {
        'format': 'PKBarcodeFormatQR',
        'message': v.qrData,
        'messageEncoding': 'iso-8859-1',
        'altText': v.shown,
      },
    ],
    'eventTicket': {
      'primaryFields': [
        {'key': 'name', 'label': 'BOOKED', 'value': v.service.name},
      ],
      'secondaryFields': [
        {'key': 'when', 'label': 'WHEN', 'value': v.when},
        {'key': 'who', 'label': 'WHO', 'value': v.who},
      ],
      'auxiliaryFields': [
        {'key': 'trip', 'label': 'TRIP', 'value': plan.title},
      ],
      'backFields': [
        {'key': 'ref', 'label': 'Booking reference', 'value': v.shown},
      ],
    },
  };

  static Map<String, dynamic> _text(String value) => {
    'defaultValue': {'language': 'en', 'value': value},
  };

  /// Google object ids allow letters, digits, dots, underscores and dashes.
  static String _safe(String s) =>
      s.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
}

/// Puts a voucher in the phone's wallet.
abstract class WalletPassService {
  static WalletPassService current = PreviewWalletPassService();

  Future<WalletResult> add(Voucher v, TripPlan? plan, WalletTarget target);

  /// True only when passes really reach the phone's wallet (a signing service
  /// exists). Until then the app offers no "Add to Wallet" at all.
  bool get live;

  /// Whether passes can be made for [target]'s wallet.
  bool supports(WalletTarget target) => live;

  /// Asks LuxSav which wallets it can sign passes for; from then on the
  /// tickets offer those. Kept as it is when LuxSav cannot be reached.
  static Future<void> refresh() async {
    try {
      final s = await CustomerApi.walletStatus();
      if (s.google || s.apple) {
        current = PortalWalletPassService(google: s.google, apple: s.apple);
      }
    } catch (_) {}
  }

  /// Which vouchers were added already, as `target:reference`.
  Future<Set<String>> added();

  static String key(WalletTarget t, String reference) => '${t.name}:$reference';
}

/// The template's wallet: builds the pass (so the format is proven on every
/// tap) and remembers it as added, without calling a wallet.
///
/// The real version asks a server for a signed link, then opens it:
///  * Google: `POST /wallet/google` with [WalletPassBuilder.google] returns a
///    signed JWT; open `https://pay.google.com/gp/v/save/<jwt>`.
///  * Apple: `POST /wallet/apple` with [WalletPassBuilder.apple] returns the
///    address of a signed `.pkpass`; open it in Safari.
/// Needs a Google Wallet issuer account, and an Apple Pass Type ID certificate.
class PreviewWalletPassService extends WalletPassService {
  PreviewWalletPassService({this.live = false});

  static const _prefsKey = 'luxsav_wallet_added_v1';

  /// Design builds and tests may turn the preview on to see the buttons.
  @override
  final bool live;

  @override
  Future<WalletResult> add(
    Voucher v,
    TripPlan? plan,
    WalletTarget target,
  ) async {
    if (plan == null) return WalletResult.failed;
    // Built even though nothing sends it, so a bad pass shows up here.
    final pass = target == WalletTarget.google
        ? WalletPassBuilder.google(v, plan)
        : WalletPassBuilder.apple(v, plan);
    if (pass.isEmpty) return WalletResult.failed;
    final prefs = await SharedPreferences.getInstance();
    final set = {...(prefs.getStringList(_prefsKey) ?? const <String>[])}
      ..add(WalletPassService.key(target, v.reference));
    await prefs.setStringList(_prefsKey, set.toList());
    return WalletResult.preview;
  }

  @override
  Future<Set<String>> added() async {
    final prefs = await SharedPreferences.getInstance();
    return {...(prefs.getStringList(_prefsKey) ?? const <String>[])};
  }
}

/// Real passes, signed by luxsav.com with LuxSav's own Apple and Google
/// credentials, for the traveller's own paid bookings: Google opens the "Save
/// to Google Wallet" page, Apple opens the signed pass, which Wallet takes.
class PortalWalletPassService extends WalletPassService {
  PortalWalletPassService({required this.google, required this.apple});

  final bool google;
  final bool apple;

  static const _prefsKey = 'luxsav_wallet_added_v1';

  @override
  bool get live => google || apple;

  @override
  bool supports(WalletTarget target) =>
      target == WalletTarget.google ? google : apple;

  @override
  Future<WalletResult> add(
    Voucher v,
    TripPlan? plan,
    WalletTarget target,
  ) async {
    final token = Get.isRegistered<AccountController>()
        ? Get.find<AccountController>().token
        : null;
    if (!v.live || token == null || !supports(target)) {
      return WalletResult.failed;
    }
    try {
      final url = await CustomerApi.walletPass(token, target.name, v.reference);
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) return WalletResult.failed;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, [
        ...{...(prefs.getStringList(_prefsKey) ?? const <String>[])},
        WalletPassService.key(target, v.reference),
      ]);
      return WalletResult.added;
    } catch (_) {
      return WalletResult.failed;
    }
  }

  @override
  Future<Set<String>> added() async {
    final prefs = await SharedPreferences.getInstance();
    return {...(prefs.getStringList(_prefsKey) ?? const <String>[])};
  }
}
