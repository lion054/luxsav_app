import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/shared_preferences_keys.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/services/tsoka_trip_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A display currency and its approximate rate. Prices on the platform are
/// USD; this converts them for display only — bookings are always charged in
/// the platform's currency.
class Currency {
  final String code;
  final String symbol;
  final String name;

  /// How many units of this currency equal one US dollar.
  final double perUsd;

  const Currency(this.code, this.symbol, this.name, this.perUsd);
}

class CurrencyController extends GetxController {
  /// The currencies LuxSav shows prices in. EUR and GBP are at par with the
  /// dollar (100 USD = 100 EUR = 100 GBP); the rest come from LuxSav's rates
  /// on Tanova (a daily feed, with LuxSav's 3% markup). The figures here are
  /// only used before those rates have been fetched once.
  static const List<Currency> currencies = [
    Currency('USD', 'US\$', 'US Dollar', 1.0),
    Currency('EUR', '€', 'Euro', 1.0),
    Currency('GBP', '£', 'British Pound', 1.0),
    Currency('CNY', 'CN¥', 'Chinese Yuan', 7.42),
    Currency('ZAR', 'R', 'South African Rand', 18.54),
    Currency('BWP', 'P', 'Botswana Pula', 14.0),
    Currency('AED', 'AED', 'UAE Dirham', 3.78),
    Currency('SAR', 'SAR', 'Saudi Riyal', 3.86),
    Currency('QAR', 'QAR', 'Qatari Riyal', 3.75),
    Currency('KWD', 'KWD', 'Kuwaiti Dinar', 0.316),
  ];

  Currency _currency = currencies.first;

  /// LuxSav's own rates from Tanova (units per US dollar), kept for offline.
  /// The built-in rates above are only used until these have been fetched.
  Map<String, double> _live = {};
  static const _ratesKey = 'luxsav_fx_rates_v1';

  double _perUsd(Currency c) =>
      c.code == 'USD' ? 1 : (_live[c.code] ?? c.perUsd);

  /// True once prices are converted at LuxSav's own rates.
  bool get liveRates => _live.isNotEmpty;

  /// Fetches LuxSav's rates; keeps the last ones when offline.
  Future<void> refreshRates() async {
    if (!TsokaTripService.isLive) return;
    try {
      final r = await CustomerApi.rates([
        for (final c in currencies)
          if (c.code != 'USD') c.code,
      ]);
      if (r.isEmpty) return;
      _live = r;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_ratesKey, jsonEncode(r));
      update();
    } on CustomerApiException {
      // Offline: the saved rates stay.
    }
  }

  Currency get currency => _currency;

  String get symbol => _currency.symbol;

  static Future<CurrencyController> init() async {
    final code = await SharedPreferencesKeys().getCurrency();
    final controller = CurrencyController();
    controller._currency = currencies.firstWhere(
      (c) => c.code == code,
      orElse: () => currencies.first,
    );
    try {
      final saved = (await SharedPreferences.getInstance()).getString(
        _ratesKey,
      );
      if (saved != null) {
        controller._live = {
          for (final e in (jsonDecode(saved) as Map).entries)
            if (e.value is num) '${e.key}': (e.value as num).toDouble(),
        };
      }
    } catch (_) {
      // A damaged copy: fetched again below.
    }
    unawaited(controller.refreshRates());
    return controller;
  }

  void select(Currency currency) {
    if (_currency.code == currency.code) return;
    _currency = currency;
    SharedPreferencesKeys().setCurrency(currency.code);
    update();
  }

  /// Whether bookings are billed in the selected currency itself: US
  /// dollars, or one LuxSav keeps at par with them (EUR, GBP). Any other is
  /// a guide, and the charge is in US dollars.
  bool get billedAsShown => _perUsd(_currency) == 1.0;

  /// An amount in US dollars, as charged: "US$ 1,854".
  static String dollars(double amount) =>
      'US\$ ${NumberFormat('#,##0.##').format(amount)}';

  /// A USD amount in the selected currency.
  double convert(double usd) => usd * _perUsd(_currency);

  /// A USD amount in the selected currency, back to USD.
  double toUsd(double local) => local / _perUsd(_currency);

  /// "US$ 2,000" — the converted amount with its symbol.
  String format(double usd) => '${_currency.symbol} ${number(usd)}';

  /// The code of the currency the traveller reads prices in, sent with a
  /// booking; null before the app has set it up.
  static String? get preferredCode => _shared?.currency.code;

  static CurrencyController? get _shared =>
      Get.isRegistered<CurrencyController>()
      ? Get.find<CurrencyController>()
      : null;

  /// An amount the portal holds (a booking's total, what was paid), shown in
  /// the traveller's own currency like every other price. The charge itself
  /// happens behind the scenes; a booking held in another currency is shown
  /// as it is.
  static String charged(double amount, String code) {
    final c = _shared;
    final usd = code.isEmpty || code.toUpperCase() == 'USD';
    if (usd && c != null) {
      return '${c.symbol} ${NumberFormat('#,##0.##').format(c.convert(amount))}';
    }
    final known = currencies.where((x) => x.code == code.toUpperCase());
    final symbol = known.isEmpty
        ? (code.isEmpty ? 'US\$' : code.toUpperCase())
        : known.first.symbol;
    return '$symbol ${NumberFormat('#,##0.##').format(amount)}';
  }

  /// A US-dollar price, whole units, in the traveller's currency: "€1,670".
  static String whole(num usd) {
    final c = _shared;
    if (c == null) return 'US\$${NumberFormat('#,##0').format(usd.round())}';
    final gap = c.symbol.length > 1 ? ' ' : '';
    return '${c.symbol}$gap${c.number(usd.toDouble())}';
  }

  /// Just the converted number, for embedding in a text field.
  String number(double usd) => NumberFormat('#,##0').format(convert(usd));
}
