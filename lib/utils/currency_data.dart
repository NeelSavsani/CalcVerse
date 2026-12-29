import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyInfo {
  final String code;
  final String name;
  final String symbol;
  final double usdRate; // 1 USD = usdRate units of this currency
  final int decimals;

  const CurrencyInfo({
    required this.code,
    required this.name,
    required this.symbol,
    required this.usdRate,
    this.decimals = 2,
  });
}

/// Built-in reference rates (1 USD base) so the converter works offline
/// immediately and matches the CalcVerse mockup values.
const List<CurrencyInfo> kCurrencies = [
  CurrencyInfo(code: 'USD', name: 'US Dollar', symbol: r'$', usdRate: 1.0),
  CurrencyInfo(code: 'EUR', name: 'Euro', symbol: '€', usdRate: 0.92),
  CurrencyInfo(code: 'GBP', name: 'British Pound', symbol: '£', usdRate: 0.79),
  CurrencyInfo(code: 'INR', name: 'Indian Rupee', symbol: '₹', usdRate: 84.50),
  CurrencyInfo(
    code: 'JPY',
    name: 'Japanese Yen',
    symbol: '¥',
    usdRate: 154.20,
    decimals: 0,
  ),
  CurrencyInfo(
    code: 'CAD',
    name: 'Canadian Dollar',
    symbol: r'C$',
    usdRate: 1.40,
  ),
  CurrencyInfo(
    code: 'AUD',
    name: 'Australian Dollar',
    symbol: r'A$',
    usdRate: 1.54,
  ),
  CurrencyInfo(code: 'CHF', name: 'Swiss Franc', symbol: 'CHF ', usdRate: 0.88),
  CurrencyInfo(code: 'CNY', name: 'Chinese Yuan', symbol: '¥', usdRate: 7.24),
  CurrencyInfo(
    code: 'SGD',
    name: 'Singapore Dollar',
    symbol: r'S$',
    usdRate: 1.34,
  ),
  CurrencyInfo(code: 'AED', name: 'UAE Dirham', symbol: 'AED ', usdRate: 3.67),
  CurrencyInfo(code: 'SAR', name: 'Saudi Riyal', symbol: 'SAR ', usdRate: 3.75),
  CurrencyInfo(
    code: 'HKD',
    name: 'Hong Kong Dollar',
    symbol: r'HK$',
    usdRate: 7.78,
  ),
  CurrencyInfo(
    code: 'NZD',
    name: 'New Zealand Dollar',
    symbol: r'NZ$',
    usdRate: 1.70,
  ),
  CurrencyInfo(
    code: 'KRW',
    name: 'South Korean Won',
    symbol: '₩',
    usdRate: 1395.0,
    decimals: 0,
  ),
];

const List<String> kPopularCurrencyCodes = [
  'EUR',
  'GBP',
  'INR',
  'JPY',
  'CAD',
  'USD',
];

CurrencyInfo currencyByCode(String code) {
  return kCurrencies.firstWhere(
    (c) => c.code == code,
    orElse: () => kCurrencies.first,
  );
}

Map<String, double> defaultUsdRates() {
  return {for (final c in kCurrencies) c.code: c.usdRate};
}

double convertCurrencyAmount({
  required double amount,
  required String fromCode,
  required String toCode,
  required Map<String, double> usdRates,
}) {
  final double fromRate = usdRates[fromCode] ?? currencyByCode(fromCode).usdRate;
  final double toRate = usdRates[toCode] ?? currencyByCode(toCode).usdRate;
  if (fromRate <= 0) {
    return 0;
  }
  return (amount / fromRate) * toRate;
}

double exchangeRateBetween({
  required String fromCode,
  required String toCode,
  required Map<String, double> usdRates,
}) {
  final double fromRate = usdRates[fromCode] ?? currencyByCode(fromCode).usdRate;
  final double toRate = usdRates[toCode] ?? currencyByCode(toCode).usdRate;
  if (fromRate <= 0) {
    return 0;
  }
  return toRate / fromRate;
}

String _addCommas(String intPart) {
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < intPart.length; i++) {
    final int remaining = intPart.length - i;
    buffer.write(intPart[i]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(',');
    }
  }
  return buffer.toString();
}

String formatCurrencyAmount(double value, CurrencyInfo currency) {
  if (!value.isFinite) {
    return '—';
  }
  final bool isNegative = value < 0;
  final double absVal = value.abs();
  final String fixed = absVal.toStringAsFixed(currency.decimals);
  final List<String> parts = fixed.split('.');
  final String intPart = _addCommas(parts[0]);
  final String sign = isNegative ? '-' : '';
  if (parts.length > 1) {
    return '$sign${currency.symbol}$intPart.${parts[1]}';
  }
  return '$sign${currency.symbol}$intPart';
}

const String _ratesCacheKey = 'calcverse_currency_rates_v1';
const String _ratesLastDateKey = 'calcverse_currency_last_date_v1';

Future<({Map<String, double> rates, DateTime? lastUpdated})>
    loadCachedUsdRates() async {
  final Map<String, double> fallback = defaultUsdRates();
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? rawRates = prefs.getString(_ratesCacheKey);
    final String? rawDate = prefs.getString(_ratesLastDateKey);
    final DateTime? lastUpdated =
        rawDate != null ? DateTime.tryParse(rawDate) : null;

    if (rawRates != null && rawRates.isNotEmpty) {
      final Object? decoded = jsonDecode(rawRates);
      if (decoded is Map) {
        final Map<String, double> cached = Map<String, double>.from(fallback);
        for (final c in kCurrencies) {
          final Object? r = decoded[c.code];
          if (r is num && r > 0 && r.isFinite) {
            cached[c.code] = r.toDouble();
          }
        }
        return (rates: cached, lastUpdated: lastUpdated);
      }
    }
    return (rates: fallback, lastUpdated: lastUpdated);
  } catch (_) {
    return (rates: fallback, lastUpdated: null);
  }
}

Future<void> saveCachedUsdRates(
  Map<String, double> rates,
  DateTime updatedAt,
) async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ratesCacheKey, jsonEncode(rates));
    await prefs.setString(_ratesLastDateKey, updatedAt.toIso8601String());
  } catch (_) {
    // Ignore storage errors so UI stays responsive.
  }
}

String formatLastUpdatedDate(DateTime date) {
  const List<String> months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final String day = date.day.toString().padLeft(2, '0');
  final String month = months[date.month - 1];
  return '$day $month ${date.year}';
}

/// Fetches latest USD-based exchange rates from open.er-api.com.
/// Returns null on error, timeout, or unsupported platforms.
Future<Map<String, double>?> fetchLiveUsdRates() async {
  if (kIsWeb) {
    return null;
  }
  HttpClient? client;
  try {
    client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    final HttpClientRequest request = await client
        .getUrl(Uri.parse('https://open.er-api.com/v6/latest/USD'))
        .timeout(const Duration(seconds: 4));
    final HttpClientResponse response =
        await request.close().timeout(const Duration(seconds: 4));
    if (response.statusCode != 200) {
      return null;
    }
    final String body = await response.transform(utf8.decoder).join();
    final Object? decoded = jsonDecode(body);
    if (decoded is! Map || decoded['rates'] is! Map) {
      return null;
    }
    final Map<dynamic, dynamic> rawRates = decoded['rates'] as Map;
    final Map<String, double> parsed = defaultUsdRates();
    for (final c in kCurrencies) {
      final Object? r = rawRates[c.code];
      if (r is num && r > 0 && r.isFinite) {
        parsed[c.code] = r.toDouble();
      }
    }
    return parsed;
  } catch (_) {
    return null;
  } finally {
    client?.close(force: true);
  }
}
