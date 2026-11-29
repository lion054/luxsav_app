import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:url_launcher/url_launcher.dart';

/// What the payment page said when it handed the traveller back to the app
/// (`luxsav://booking?status=paid&code=…`). Only a hint: the portal is still
/// asked whether the money really came in.
class PaymentReturn {
  const PaymentReturn({required this.status, this.code});

  /// paid · pending · failed · cancelled · unmatched (the portal's words).
  final String status;
  final String? code;

  bool get cancelled => status == 'cancelled';

  static PaymentReturn? fromUri(Uri uri) {
    if (uri.scheme != 'luxsav' || uri.host != 'booking') return null;
    return PaymentReturn(
      status: uri.queryParameters['status'] ?? 'pending',
      code: uri.queryParameters['code'],
    );
  }
}

/// The business's payment page (LuxSav's Tanova page, with every payment
/// method LuxSav switched on), opened inside the app: Safari's secure sheet on
/// an iPhone, a Chrome custom tab on Android. Card details only ever go to the
/// payment page, never through the app.
///
/// When the gateway is done, the page sends the traveller back with
/// `luxsav://booking?...`; [returns] tells whoever is waiting, and the sheet is
/// closed.
class PaymentPage {
  PaymentPage._();

  static final _returns = StreamController<PaymentReturn>.broadcast();

  /// Each time the payment page hands the traveller back.
  static Stream<PaymentReturn> get returns => _returns.stream;

  static StreamSubscription<Uri>? _links;

  /// Listens for the app's own links. Called once at start-up (not in tests,
  /// which have no platform to listen to).
  static void listen() {
    _links ??= AppLinks().uriLinkStream.listen(handle, onError: (_) {});
  }

  /// A link that opened the app. Public so tests can hand one in.
  static void handle(Uri uri) {
    final r = PaymentReturn.fromUri(uri);
    if (r == null) return;
    unawaited(_close());
    _returns.add(r);
  }

  static Future<void> _close() async {
    try {
      await closeInAppWebView();
    } catch (_) {
      // Nothing open, or a platform that cannot close it: the app is in front.
    }
  }

  /// Opens [url] in the in-app secure browser; the phone's browser if that is
  /// not possible. False when neither could open it.
  static Future<bool> open(String url) async {
    final uri = Uri.parse(url);
    try {
      if (await launchUrl(uri, mode: LaunchMode.inAppBrowserView)) return true;
    } catch (_) {
      // Fall through to the browser.
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
