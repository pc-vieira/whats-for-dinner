import 'package:cloud_firestore/cloud_firestore.dart';

class ExpirationFormatter {
  static String formatExpirationDays(
    dynamic expirationDate, {
    DateTime? referenceDate,
  }) {
    if (expirationDate == null) return '';
    DateTime? date;
    if (expirationDate is Timestamp) {
      date = expirationDate.toDate();
    } else if (expirationDate is DateTime) {
      date = expirationDate;
    } else if (expirationDate is String) {
      date = DateTime.tryParse(expirationDate);
    }
    if (date == null) return '';

    final DateTime now = referenceDate ?? DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime exp = DateTime(date.year, date.month, date.day);
    final int difference = exp.difference(today).inDays;

    if (difference < 0) {
      return 'Expired!';
    } else if (difference == 0) {
      return 'Expires Today!';
    } else if (difference == 1) {
      return 'Expires Tomorrow';
    } else {
      return 'Expires in $difference days';
    }
  }
}
