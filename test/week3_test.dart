// Pengujian unit Minggu 3: posisi/estimasi antrean, validasi pengaturan
// layanan, dan model counter harian. Tidak memerlukan Firebase aktif.

import 'package:flutter_test/flutter_test.dart';

import 'package:campus_queue/core/utils/queue_utils.dart';
import 'package:campus_queue/models/daily_counter_model.dart';
import 'package:campus_queue/services/queue_service.dart';

void main() {
  group('QueueProgress.sequenceFromNomor', () {
    test('mengambil angka urut dari nomor', () {
      expect(QueueProgress.sequenceFromNomor('A012'), 12);
      expect(QueueProgress.sequenceFromNomor('K001'), 1);
      expect(QueueProgress.sequenceFromNomor('U1000'), 1000);
    });

    test('nomor tanpa angka menghasilkan 0', () {
      expect(QueueProgress.sequenceFromNomor('A'), 0);
      expect(QueueProgress.sequenceFromNomor(''), 0);
    });
  });

  group('QueueProgress.aheadCount', () {
    test('menghitung antrean di depan', () {
      // A005, sedang dilayani A002 -> A003 dan A004 di depan.
      expect(QueueProgress.aheadCount(nomor: 'A005', currentNumber: 2), 2);
    });

    test('tiket tepat setelah nomor yang dilayani -> 0 di depan', () {
      expect(QueueProgress.aheadCount(nomor: 'A003', currentNumber: 2), 0);
    });

    test('belum ada yang dilayani (currentNumber 0)', () {
      expect(QueueProgress.aheadCount(nomor: 'A001', currentNumber: 0), 0);
      expect(QueueProgress.aheadCount(nomor: 'A004', currentNumber: 0), 3);
    });

    test('tidak pernah negatif', () {
      expect(QueueProgress.aheadCount(nomor: 'A002', currentNumber: 5), 0);
    });
  });

  group('QueueProgress.estimatedMinutes', () {
    test('antrean di depan x estimasi per orang', () {
      expect(
        QueueProgress.estimatedMinutes(aheadCount: 3, estimasiMenit: 10),
        30,
      );
    });

    test('0 jika tidak ada antrean di depan atau estimasi belum diisi', () {
      expect(
        QueueProgress.estimatedMinutes(aheadCount: 0, estimasiMenit: 10),
        0,
      );
      expect(
        QueueProgress.estimatedMinutes(aheadCount: 3, estimasiMenit: 0),
        0,
      );
    });
  });

  group('QueueService.isValidTime', () {
    test('format HH:mm yang valid', () {
      expect(QueueService.isValidTime('07:30'), isTrue);
      expect(QueueService.isValidTime('00:00'), isTrue);
      expect(QueueService.isValidTime('23:59'), isTrue);
    });

    test('format yang tidak valid', () {
      expect(QueueService.isValidTime('7:30'), isFalse);
      expect(QueueService.isValidTime('24:00'), isFalse);
      expect(QueueService.isValidTime('12:60'), isFalse);
      expect(QueueService.isValidTime('abc'), isFalse);
      expect(QueueService.isValidTime(''), isFalse);
    });
  });

  group('QueueService.validateServiceSettings', () {
    String? validate({
      String lokasi = 'Gedung A',
      String jamBuka = '07:30',
      String jamTutup = '15:00',
      int estimasi = 10,
    }) {
      return QueueService.validateServiceSettings(
        lokasi: lokasi,
        jamBuka: jamBuka,
        jamTutup: jamTutup,
        estimasiMenit: estimasi,
      );
    }

    test('data valid -> null', () {
      expect(validate(), isNull);
    });

    test('lokasi kosong ditolak', () {
      expect(validate(lokasi: '  '), isNotNull);
    });

    test('format jam salah ditolak', () {
      expect(validate(jamBuka: '7.30'), isNotNull);
    });

    test('jam tutup tidak boleh sebelum atau sama dengan jam buka', () {
      expect(validate(jamBuka: '15:00', jamTutup: '07:30'), isNotNull);
      expect(validate(jamBuka: '08:00', jamTutup: '08:00'), isNotNull);
    });

    test('estimasi di luar 1..180 ditolak', () {
      expect(validate(estimasi: 0), isNotNull);
      expect(validate(estimasi: 181), isNotNull);
      expect(validate(estimasi: 180), isNull);
    });
  });

  group('DailyCounter', () {
    test('membaca lastNumber dan currentNumber', () {
      final counter = DailyCounter.fromMap({
        'lastNumber': 12,
        'currentNumber': 8,
      });

      expect(counter.lastNumber, 12);
      expect(counter.currentNumber, 8);
      expect(counter.outstanding, 4);
    });

    test('data kosong -> 0', () {
      final counter = DailyCounter.fromMap({});

      expect(counter.lastNumber, 0);
      expect(counter.currentNumber, 0);
      expect(counter.outstanding, 0);
    });
  });
}
