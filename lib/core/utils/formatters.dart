import 'package:intl/intl.dart';

String money(int minorUnits, String currency) {
  final isNegative = minorUnits < 0;
  final absMinor = minorUnits.abs();
  final whole = absMinor ~/ 100;
  final cents = absMinor % 100;
  final wholeFormatted = NumberFormat('#,##0', 'en_US').format(whole);
  final sign = isNegative ? '-' : '';
  return '$sign$currency $wholeFormatted.${cents.toString().padLeft(2, '0')}';
}

/// Parses a decimal string into integer minor units without floating-point drift.
int moneyToMinor(String input) {
  final cleaned = input.trim().replaceAll(',', '');
  if (cleaned.isEmpty) return 0;
  final negative = cleaned.startsWith('-');
  final unsigned = negative ? cleaned.substring(1) : cleaned;
  final parts = unsigned.split('.');
  if (parts.length > 2) return 0;
  final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
  var frac = 0;
  if (parts.length == 2) {
    final fracStr = parts[1].padRight(2, '0').substring(0, 2);
    frac = int.tryParse(fracStr) ?? 0;
  }
  final total = whole * 100 + frac;
  return negative ? -total : total;
}

String minorToDecimalString(int minorUnits) {
  final whole = minorUnits ~/ 100;
  final cents = minorUnits.abs() % 100;
  return '$whole.${cents.toString().padLeft(2, '0')}';
}

String dateLabel(DateTime? date, [String pattern = 'dd MMM yyyy']) {
  if (date == null) return 'Not set';
  return DateFormat(pattern).format(date);
}

String dateTimeLabel(DateTime? date, [String pattern = 'dd MMM yyyy']) {
  if (date == null) return 'Not set';
  return DateFormat('$pattern · HH:mm').format(date);
}

String durationLabel(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  return '${hours}h ${minutes}m';
}

String hmsLabel(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final secs = safe % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${secs.toString().padLeft(2, '0')}';
}

/// Calculates invoice tax & total using integer-safe arithmetic.
({int taxMinor, int totalMinor}) calculateInvoiceTotals({
  required int subtotalMinor,
  required double taxPercent,
  required int discountMinor,
}) {
  final safeSubtotal = subtotalMinor < 0 ? 0 : subtotalMinor;
  final safeDiscount = discountMinor < 0 ? 0 : discountMinor;
  final basisPoints = (taxPercent * 100).round();
  final taxMinor = ((safeSubtotal * basisPoints) / 10000).round();
  final rawTotal = safeSubtotal + taxMinor - safeDiscount;
  final totalMinor = rawTotal < 0 ? 0 : rawTotal;
  return (taxMinor: taxMinor, totalMinor: totalMinor);
}

bool isValidEmail(String email) {
  final trimmed = email.trim();
  if (trimmed.isEmpty) return false;
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
}

