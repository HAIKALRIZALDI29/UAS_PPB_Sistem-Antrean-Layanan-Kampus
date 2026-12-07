// Pengujian unit jam operasional loket (tanpa Firebase).

import 'package:flutter_test/flutter_test.dart';

import 'package:campus_queue/core/utils/operating_hours.dart';

void main() {
  group('OperatingHours.parseMinutes', () {
    test('membaca format titik dua dan titik', () {
      expect(OperatingHours.parseMinutes('08:00'), 480);
      expect(OperatingHours.parseMinutes('15.30'), 930);
      expect(OperatingHours.parseMinutes(' 7:05 '), 425);
    });

    test('menolak format tidak valid', () {
      expect(OperatingHours.parseMinutes(''), isNull);
      expect(OperatingHours.parseMinutes('jam 8'), isNull);
      expect(OperatingHours.parseMinutes('25:00'), isNull);
      expect(OperatingHours.parseMinutes('08:75'), isNull);
    });
  });

  group('OperatingHours.isWithin', () {
    DateTime at(int hour, int minute) => DateTime(2026, 12, 7, hour, minute);

    test('di dalam jam layanan', () {
      expect(
        OperatingHours.isWithin(
          jamBuka: '08:00',
          jamTutup: '15:00',
          now: at(9, 30),
        ),
        isTrue,
      );
    });

    test('jam buka termasuk, jam tutup tidak termasuk', () {
      expect(
        OperatingHours.isWithin(
          jamBuka: '08:00',
          jamTutup: '15:00',
          now: at(8, 0),
        ),
        isTrue,
      );
      expect(
        OperatingHours.isWithin(
          jamBuka: '08:00',
          jamTutup: '15:00',
          now: at(15, 0),
        ),
        isFalse,
      );
    });

    test('di luar jam layanan', () {
      expect(
        OperatingHours.isWithin(
          jamBuka: '08:00',
          jamTutup: '15:00',
          now: at(22, 0),
        ),
        isFalse,
      );
    });

    test('jam kosong dianggap tidak membatasi', () {
      expect(
        OperatingHours.isWithin(jamBuka: '', jamTutup: '', now: at(23, 0)),
        isTrue,
      );
    });

    test('jam yang melewati tengah malam', () {
      expect(
        OperatingHours.isWithin(
          jamBuka: '20:00',
          jamTutup: '02:00',
          now: at(1, 0),
        ),
        isTrue,
      );
      expect(
        OperatingHours.isWithin(
          jamBuka: '20:00',
          jamTutup: '02:00',
          now: at(12, 0),
        ),
        isFalse,
      );
    });
  });
}
