import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/utils/expiration_formatter.dart';

void main() {
  group('ExpirationFormatter Unit Tests', () {
    final DateTime reference = DateTime(2026, 5, 24, 12, 0, 0); // May 24, 2026

    test('1. returns empty string for null input', () {
      expect(
        ExpirationFormatter.formatExpirationDays(
          null,
          referenceDate: reference,
        ),
        '',
      );
    });

    test('2. returns empty string for invalid object type', () {
      expect(
        ExpirationFormatter.formatExpirationDays(
          12345,
          referenceDate: reference,
        ),
        '',
      );
    });

    test('3. returns empty string for invalid date string format', () {
      expect(
        ExpirationFormatter.formatExpirationDays(
          'not-a-date',
          referenceDate: reference,
        ),
        '',
      );
    });

    test('4. correctly formats expired date (yesterday)', () {
      final DateTime yesterday = DateTime(2026, 5, 23, 10, 0, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          yesterday,
          referenceDate: reference,
        ),
        'Expired!',
      );
    });

    test('5. correctly formats expired date (long ago)', () {
      final DateTime longAgo = DateTime(2025, 12, 25);
      expect(
        ExpirationFormatter.formatExpirationDays(
          longAgo,
          referenceDate: reference,
        ),
        'Expired!',
      );
    });

    test('6. correctly formats expires today (exact time)', () {
      final DateTime today = DateTime(2026, 5, 24, 15, 0, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          today,
          referenceDate: reference,
        ),
        'Expires Today!',
      );
    });

    test('7. correctly formats expires today (start of day)', () {
      final DateTime todayStart = DateTime(2026, 5, 24, 0, 0, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          todayStart,
          referenceDate: reference,
        ),
        'Expires Today!',
      );
    });

    test('8. correctly formats expires today (end of day)', () {
      final DateTime todayEnd = DateTime(2026, 5, 24, 23, 59, 59);
      expect(
        ExpirationFormatter.formatExpirationDays(
          todayEnd,
          referenceDate: reference,
        ),
        'Expires Today!',
      );
    });

    test('9. correctly formats expires tomorrow (exact time)', () {
      final DateTime tomorrow = DateTime(2026, 5, 25, 12, 0, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          tomorrow,
          referenceDate: reference,
        ),
        'Expires Tomorrow',
      );
    });

    test('10. correctly formats expires tomorrow (different hour)', () {
      final DateTime tomorrowNight = DateTime(2026, 5, 25, 23, 0, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          tomorrowNight,
          referenceDate: reference,
        ),
        'Expires Tomorrow',
      );
    });

    test('11. correctly formats expires in 2 days', () {
      final DateTime inTwoDays = DateTime(2026, 5, 26, 12, 0, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          inTwoDays,
          referenceDate: reference,
        ),
        'Expires in 2 days',
      );
    });

    test('12. correctly formats expires in 7 days', () {
      final DateTime inSevenDays = DateTime(2026, 5, 31, 8, 0, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          inSevenDays,
          referenceDate: reference,
        ),
        'Expires in 7 days',
      );
    });

    test('13. correctly formats expires in 100 days', () {
      final DateTime in100Days = DateTime(2026, 9, 1, 12, 0, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          in100Days,
          referenceDate: reference,
        ),
        'Expires in 100 days',
      );
    });

    test('14. supports Timestamp input for expired', () {
      final Timestamp ts = Timestamp.fromDate(DateTime(2026, 5, 20));
      expect(
        ExpirationFormatter.formatExpirationDays(ts, referenceDate: reference),
        'Expired!',
      );
    });

    test('15. supports Timestamp input for today', () {
      final Timestamp ts = Timestamp.fromDate(DateTime(2026, 5, 24, 18, 0));
      expect(
        ExpirationFormatter.formatExpirationDays(ts, referenceDate: reference),
        'Expires Today!',
      );
    });

    test('16. supports Timestamp input for tomorrow', () {
      final Timestamp ts = Timestamp.fromDate(DateTime(2026, 5, 25));
      expect(
        ExpirationFormatter.formatExpirationDays(ts, referenceDate: reference),
        'Expires Tomorrow',
      );
    });

    test('17. supports String ISO date input for expired', () {
      final String iso = DateTime(2026, 5, 22).toIso8601String();
      expect(
        ExpirationFormatter.formatExpirationDays(iso, referenceDate: reference),
        'Expired!',
      );
    });

    test('18. supports String ISO date input for today', () {
      final String iso = DateTime(2026, 5, 24).toIso8601String();
      expect(
        ExpirationFormatter.formatExpirationDays(iso, referenceDate: reference),
        'Expires Today!',
      );
    });

    test('19. supports String ISO date input for tomorrow', () {
      final String iso = DateTime(2026, 5, 25).toIso8601String();
      expect(
        ExpirationFormatter.formatExpirationDays(iso, referenceDate: reference),
        'Expires Tomorrow',
      );
    });

    test('20. handles leap year transition correctly', () {
      final DateTime leapRef = DateTime(
        2028,
        2,
        28,
        12,
        0,
      ); // Leap year reference
      final DateTime leapDay = DateTime(2028, 2, 29, 12, 0);
      final DateTime marchFirst = DateTime(2028, 3, 1, 12, 0);
      expect(
        ExpirationFormatter.formatExpirationDays(
          leapDay,
          referenceDate: leapRef,
        ),
        'Expires Tomorrow',
      );
      expect(
        ExpirationFormatter.formatExpirationDays(
          marchFirst,
          referenceDate: leapRef,
        ),
        'Expires in 2 days',
      );
    });
  });
}
