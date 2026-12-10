import 'package:flutter_test/flutter_test.dart';
import 'package:task_next/core/extensions/date_time_extensions.dart';

void main() {
  group('DateTimeDisplayX.toLocalDisplay', () {
    test('formats as "Mon D, YYYY · HH:mm" in local time', () {
      final instant = DateTime.utc(2026, 3, 7, 14, 5);
      final local = instant.toLocal();
      final expected =
          '${_month(local.month)} ${local.day}, ${local.year} · '
          '${local.hour.toString().padLeft(2, '0')}:'
          '${local.minute.toString().padLeft(2, '0')}';
      expect(instant.toLocalDisplay(), expected);
    });

    test('zero-pads single-digit hours and minutes', () {
      // Pick an instant whose local time has single-digit hour/minute is
      // timezone-dependent, so verify padding via the format shape instead.
      final result = DateTime.utc(2026, 1, 1).toLocalDisplay();
      expect(
        result,
        matches(RegExp(r'^[A-Z][a-z]{2} \d{1,2}, \d{4} · \d{2}:\d{2}$')),
      );
    });

    test('renders correct month abbreviations', () {
      for (var month = 1; month <= 12; month++) {
        // Noon UTC keeps the local date on the same month for all
        // timezones within ±12h.
        final dt = DateTime.utc(2026, month, 15, 12);
        final local = dt.toLocal();
        if (local.month != month) continue;
        expect(dt.toLocalDisplay(), contains(_month(month)));
      }
    });
  });
}

String _month(int month) => const [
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
][month - 1];
