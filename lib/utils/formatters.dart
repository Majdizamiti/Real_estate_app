import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'app_localizations.dart';

/// Locale-aware display formatting for prices, numbers, and chat dates.
///
/// Formatters are cached per language code. If the active locale's data
/// has not been initialized (e.g. in tests), formatting falls back to
/// en_US instead of throwing.
final Map<String, NumberFormat> _priceFormatters = {};
final Map<String, NumberFormat> _integerFormatters = {};
final Map<String, DateFormat> _timeFormatters = {};
final Map<String, DateFormat> _shortDateFormatters = {};
final Map<String, DateFormat> _fullDateFormatters = {};

String _languageCodeOf(BuildContext context) =>
    AppLocalizations.of(context).locale.languageCode;

NumberFormat _priceFormatterFor(String languageCode) {
  return _priceFormatters.putIfAbsent(languageCode, () {
    try {
      return NumberFormat.currency(
        locale: languageCode,
        symbol: 'TND',
        decimalDigits: 0,
      );
    } catch (_) {
      return NumberFormat.currency(
        locale: 'en_US',
        symbol: 'TND',
        decimalDigits: 0,
      );
    }
  });
}

NumberFormat _integerFormatterFor(String languageCode) {
  return _integerFormatters.putIfAbsent(languageCode, () {
    try {
      return NumberFormat.decimalPattern(locale: languageCode);
    } catch (_) {
      return NumberFormat.decimalPattern(locale: 'en_US');
    }
  });
}

DateFormat _timeFormatterFor(String languageCode) {
  return _timeFormatters.putIfAbsent(languageCode, () {
    try {
      return DateFormat.jm(languageCode);
    } catch (_) {
      return DateFormat.jm('en_US');
    }
  });
}

DateFormat _shortDateFormatterFor(String languageCode) {
  return _shortDateFormatters.putIfAbsent(languageCode, () {
    try {
      return DateFormat.yMMMd(languageCode);
    } catch (_) {
      return DateFormat.yMMMd('en_US');
    }
  });
}

DateFormat _fullDateFormatterFor(String languageCode) {
  return _fullDateFormatters.putIfAbsent(languageCode, () {
    try {
      return DateFormat.yMMMMd(languageCode);
    } catch (_) {
      return DateFormat.yMMMMd('en_US');
    }
  });
}

/// TND price with locale grouping, e.g. `TND 267,000` (en) or
/// `267 000 TND` (fr).
String formatPrice(BuildContext context, num price) =>
    _priceFormatterFor(_languageCodeOf(context)).format(price);

/// Plain grouped integer, e.g. `10,000` sqft (en).
String formatInteger(BuildContext context, num value) =>
    _integerFormatterFor(_languageCodeOf(context)).format(value);

/// Medium localized date, e.g. `May 3, 2025` (en).
String formatDate(BuildContext context, DateTime date) =>
    _shortDateFormatterFor(_languageCodeOf(context)).format(date);

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool _isYesterday(DateTime date, DateTime now) {
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  return _isSameDay(date, yesterday);
}

/// Time of day for a chat message, e.g. `2:05 PM` (en).
String formatTimeOfDay(BuildContext context, int timestampMs) {
  final date = DateTime.fromMillisecondsSinceEpoch(timestampMs);
  return _timeFormatterFor(_languageCodeOf(context)).format(date);
}

/// Conversation-list timestamp: time today, "Yesterday" for the previous
/// day, otherwise a short date. Returns '' for a zero timestamp.
String formatSmartTimestamp(BuildContext context, int timestampMs) {
  if (timestampMs == 0) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(timestampMs);
  final now = DateTime.now();
  if (_isSameDay(date, now)) {
    return formatTimeOfDay(context, timestampMs);
  }
  final loc = AppLocalizations.of(context);
  if (_isYesterday(date, now)) {
    return loc.translate('yesterday');
  }
  return formatDate(context, date);
}

/// Day separator label for grouping chat messages: "Today"/"Yesterday"
/// (localized), otherwise a full date.
String chatDayHeader(BuildContext context, int timestampMs) {
  final date = DateTime.fromMillisecondsSinceEpoch(timestampMs);
  final now = DateTime.now();
  final loc = AppLocalizations.of(context);
  if (_isSameDay(date, now)) {
    return loc.translate('today');
  }
  if (_isYesterday(date, now)) {
    return loc.translate('yesterday');
  }
  return _fullDateFormatterFor(_languageCodeOf(context)).format(date);
}
