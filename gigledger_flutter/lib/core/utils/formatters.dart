import 'package:intl/intl.dart';

String money(int minorUnits, String currency) {
  final amount = minorUnits / 100;
  final formatted = NumberFormat('#,##0.00', 'en_US').format(amount);
  return '$currency $formatted';
}

String dateLabel(DateTime? date) {
  if (date == null) return 'Not set';
  return DateFormat('dd MMM yyyy').format(date);
}

String durationLabel(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  return '${hours}h ${minutes}m';
}

int moneyToMinor(String input) {
  final normalized = input.trim().replaceAll(',', '');
  final value = double.tryParse(normalized) ?? 0;
  return (value * 100).round();
}
