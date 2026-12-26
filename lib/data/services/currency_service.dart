import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyInfo {
  const CurrencyInfo({
    required this.code,
    required this.name,
    required this.symbol,
  });

  final String code;
  final String name;
  final String symbol;
}

class CurrencyRatesSnapshot {
  const CurrencyRatesSnapshot({
    required this.base,
    required this.rates,
    required this.updatedLabel,
    required this.isLive,
  });

  final String base;
  final Map<String, double> rates;
  final String updatedLabel;
  final bool isLive;

  double? rateFor(String from, String to) {
    if (from == to) return 1.0;
    final fromPerBase = from == base ? 1.0 : rates[from];
    final toPerBase = to == base ? 1.0 : rates[to];
    if (fromPerBase == null || toPerBase == null || fromPerBase == 0) {
      return null;
    }
    return toPerBase / fromPerBase;
  }
}

class CurrencyService {
  CurrencyService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _kLastFrom = 'currency_last_from';
  static const _kLastTo = 'currency_last_to';
  static const _kCachedRatesJson = 'currency_cached_usd_rates';
  static const _kCachedRatesDate = 'currency_cached_usd_date';

  static const List<CurrencyInfo> supportedCurrencies = [
    CurrencyInfo(code: 'USD', name: 'US Dollar', symbol: '\$'),
    CurrencyInfo(code: 'IDR', name: 'Rupiah Indonesia', symbol: 'Rp'),
    CurrencyInfo(code: 'SGD', name: 'Dollar Singapura', symbol: 'S\$'),
    CurrencyInfo(code: 'MYR', name: 'Ringgit Malaysia', symbol: 'RM'),
    CurrencyInfo(code: 'EUR', name: 'Euro', symbol: '€'),
    CurrencyInfo(code: 'JPY', name: 'Yen Jepang', symbol: '¥'),
    CurrencyInfo(code: 'GBP', name: 'Pound Sterling', symbol: '£'),
    CurrencyInfo(code: 'AUD', name: 'Dollar Australia', symbol: 'A\$'),
    CurrencyInfo(code: 'SAR', name: 'Riyal Saudi', symbol: 'SAR'),
    CurrencyInfo(code: 'KRW', name: 'Won Korea', symbol: '₩'),
    CurrencyInfo(code: 'CNY', name: 'Yuan Tiongkok', symbol: '¥'),
  ];

  static const Map<String, double> _fallbackUsdRates = {
    'USD': 1.0,
    'IDR': 16250.0,
    'SGD': 1.34,
    'MYR': 4.42,
    'EUR': 0.92,
    'JPY': 152.0,
    'GBP': 0.78,
    'AUD': 1.54,
    'SAR': 3.75,
    'KRW': 1405.0,
    'CNY': 7.24,
  };

  Future<({String from, String to})> getLastPair() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      from: prefs.getString(_kLastFrom) ?? 'USD',
      to: prefs.getString(_kLastTo) ?? 'IDR',
    );
  }

  Future<void> saveLastPair({required String from, required String to}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastFrom, from);
    await prefs.setString(_kLastTo, to);
  }

  Future<CurrencyRatesSnapshot> loadCachedOrFallback() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCachedRatesJson);
    final date = prefs.getString(_kCachedRatesDate);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final rates = decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
        rates['USD'] = 1.0;
        return CurrencyRatesSnapshot(
          base: 'USD',
          rates: rates,
          updatedLabel: date != null && date.isNotEmpty ? 'Cache $date' : 'Cache lokal',
          isLive: false,
        );
      } catch (_) {
        // fallback below
      }
    }
    return const CurrencyRatesSnapshot(
      base: 'USD',
      rates: _fallbackUsdRates,
      updatedLabel: 'Estimasi offline',
      isLive: false,
    );
  }

  Future<CurrencyRatesSnapshot> fetchLiveRates() async {
    try {
      final res = await _client
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final rawRates = decoded['rates'] as Map<String, dynamic>?;
        if (rawRates != null && rawRates.isNotEmpty) {
          final parsed = <String, double>{'USD': 1.0};
          for (final entry in rawRates.entries) {
            final numVal = entry.value;
            if (numVal is num) {
              parsed[entry.key] = numVal.toDouble();
            }
          }
          final now = DateTime.now();
          final hh = now.hour.toString().padLeft(2, '0');
          final mm = now.minute.toString().padLeft(2, '0');
          final label = 'Live $hh:$mm';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_kCachedRatesJson, jsonEncode(parsed));
          await prefs.setString(_kCachedRatesDate, label);
          return CurrencyRatesSnapshot(
            base: 'USD',
            rates: parsed,
            updatedLabel: label,
            isLive: true,
          );
        }
      }
    } catch (_) {
      // try secondary provider below
    }

    try {
      final res = await _client
          .get(Uri.parse('https://api.frankfurter.app/latest?from=USD'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final rawRates = decoded['rates'] as Map<String, dynamic>?;
        if (rawRates != null && rawRates.isNotEmpty) {
          final parsed = <String, double>{..._fallbackUsdRates, 'USD': 1.0};
          for (final entry in rawRates.entries) {
            final numVal = entry.value;
            if (numVal is num) {
              parsed[entry.key] = numVal.toDouble();
            }
          }
          final date = decoded['date']?.toString() ?? 'Live';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_kCachedRatesJson, jsonEncode(parsed));
          await prefs.setString(_kCachedRatesDate, date);
          return CurrencyRatesSnapshot(
            base: 'USD',
            rates: parsed,
            updatedLabel: 'Live $date',
            isLive: true,
          );
        }
      }
    } catch (_) {
      // ignore and return cached/fallback
    }

    return loadCachedOrFallback();
  }

  static String formatCurrencyValue(double value, String code) {
    if (value.isNaN || value.isInfinite) return '0';
    final decimals = (code == 'IDR' || code == 'JPY' || code == 'KRW') ? 0 : 2;
    if (decimals == 0) {
      final rounded = value.round();
      return _addThousandsSeparator(rounded.toString());
    }
    final fixed = value.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = _addThousandsSeparator(parts[0]);
    final frac = parts[1].replaceFirst(RegExp(r'0+$'), '');
    return frac.isEmpty ? intPart : '$intPart.$frac';
  }

  static String _addThousandsSeparator(String digits) {
    final neg = digits.startsWith('-');
    final raw = neg ? digits.substring(1) : digits;
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final fromRight = raw.length - i;
      buf.write(raw[i]);
      if (fromRight > 1 && fromRight % 3 == 1) {
        buf.write(',');
      }
    }
    return neg ? '-${buf.toString()}' : buf.toString();
  }
}
