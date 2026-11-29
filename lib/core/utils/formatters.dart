import 'package:intl/intl.dart';

/// Formatter tanggal bersama (locale Indonesia).
///
/// Panggil `initializeDateFormatting('id')` sekali di main().

/// "17 Agustus 2024"
String fullDateLabel(DateTime date) => DateFormat('d MMMM yyyy', 'id').format(date);

/// "Agustus 2024"
String monthYearLabel(DateTime date) => DateFormat('MMMM yyyy', 'id').format(date);

/// "17 Agu 2024"
String shortDateLabel(DateTime date) => DateFormat('d MMM yyyy', 'id').format(date);

/// Sisa hari sampai [target] dari sekarang. Negatif bila sudah lewat.
int daysUntil(DateTime target) {
  final now = DateTime.now();
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(target.year, target.month, target.day);
  return b.difference(a).inDays;
}
