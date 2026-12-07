// Pengujian unit aturan notifikasi antrean (tanpa Firebase).

import 'package:flutter_test/flutter_test.dart';

import 'package:campus_queue/core/constants/app_constants.dart';
import 'package:campus_queue/core/utils/queue_alert_rules.dart';

void main() {
  group('QueueAlertRules.forStatusChange', () {
    test('menunggu ke dipanggil mengirim notifikasi dipanggil', () {
      expect(
        QueueAlertRules.forStatusChange(
          previous: QueueStatus.menunggu,
          current: QueueStatus.dipanggil,
        ),
        QueueAlert.dipanggil,
      );
    });

    test('dipanggil ke dilewati mengirim notifikasi dilewati', () {
      expect(
        QueueAlertRules.forStatusChange(
          previous: QueueStatus.dipanggil,
          current: QueueStatus.dilewati,
        ),
        QueueAlert.dilewati,
      );
    });

    test('tiket yang baru terlihat tidak memicu notifikasi', () {
      expect(
        QueueAlertRules.forStatusChange(
          previous: null,
          current: QueueStatus.dipanggil,
        ),
        isNull,
      );
    });

    test('status sama atau selesai tidak memicu notifikasi', () {
      expect(
        QueueAlertRules.forStatusChange(
          previous: QueueStatus.dipanggil,
          current: QueueStatus.dipanggil,
        ),
        isNull,
      );
      expect(
        QueueAlertRules.forStatusChange(
          previous: QueueStatus.dipanggil,
          current: QueueStatus.selesai,
        ),
        isNull,
      );
    });
  });

  group('QueueAlertRules.isAlmostTurn', () {
    test('tinggal 1 atau 2 orang dianggap hampir giliran', () {
      for (final ahead in [1, 2]) {
        expect(
          QueueAlertRules.isAlmostTurn(
            status: QueueStatus.menunggu,
            aheadCount: ahead,
            currentNumber: 3,
          ),
          isTrue,
        );
      }
    });

    test('masih 3 orang atau lebih belum hampir giliran', () {
      expect(
        QueueAlertRules.isAlmostTurn(
          status: QueueStatus.menunggu,
          aheadCount: 3,
          currentNumber: 1,
        ),
        isFalse,
      );
    });

    test('petugas belum memanggil siapa pun', () {
      expect(
        QueueAlertRules.isAlmostTurn(
          status: QueueStatus.menunggu,
          aheadCount: 1,
          currentNumber: 0,
        ),
        isFalse,
      );
    });

    test('tiket yang sudah dipanggil tidak diberi notifikasi hampir', () {
      expect(
        QueueAlertRules.isAlmostTurn(
          status: QueueStatus.dipanggil,
          aheadCount: 1,
          currentNumber: 4,
        ),
        isFalse,
      );
    });
  });
}
