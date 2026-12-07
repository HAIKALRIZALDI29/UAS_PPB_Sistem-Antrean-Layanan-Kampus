// Pengujian unit perkiraan jam dilayani (tanpa Firebase).

import 'package:flutter_test/flutter_test.dart';

import 'package:campus_queue/core/utils/operating_hours.dart';
import 'package:campus_queue/core/utils/queue_utils.dart';

void main() {
  final now = DateTime(2026, 12, 7, 9, 0);

  group('QueueProgress.estimatedServeTime', () {
    test('3 orang di depan x 5 menit = pukul 09.15', () {
      expect(
        QueueProgress.estimatedServeTime(
          aheadCount: 3,
          estimasiMenit: 5,
          now: now,
        ),
        DateTime(2026, 12, 7, 9, 15),
      );
    });

    test('tidak ada yang di depan = sekarang', () {
      expect(
        QueueProgress.estimatedServeTime(
          aheadCount: 0,
          estimasiMenit: 5,
          now: now,
        ),
        now,
      );
    });

    test('estimasi belum diisi petugas = null', () {
      expect(
        QueueProgress.estimatedServeTime(
          aheadCount: 3,
          estimasiMenit: 0,
          now: now,
        ),
        isNull,
      );
    });
  });

  group('OperatingHours.isPastClosing', () {
    test('sebelum jam tutup', () {
      expect(
        OperatingHours.isPastClosing(
          time: DateTime(2026, 12, 7, 14, 59),
          jamBuka: '08:00',
          jamTutup: '15:00',
          today: now,
        ),
        isFalse,
      );
    });

    test('tepat dan sesudah jam tutup', () {
      for (final minute in [0, 30]) {
        expect(
          OperatingHours.isPastClosing(
            time: DateTime(2026, 12, 7, 15, minute),
            jamBuka: '08:00',
            jamTutup: '15:00',
            today: now,
          ),
          isTrue,
        );
      }
    });

    test('sudah berganti hari', () {
      expect(
        OperatingHours.isPastClosing(
          time: DateTime(2026, 12, 8, 8, 30),
          jamBuka: '08:00',
          jamTutup: '15:00',
          today: now,
        ),
        isTrue,
      );
    });

    test('jam kosong tidak membatasi', () {
      expect(
        OperatingHours.isPastClosing(
          time: DateTime(2026, 12, 7, 23, 0),
          jamBuka: '',
          jamTutup: '',
          today: now,
        ),
        isFalse,
      );
    });
  });
}
