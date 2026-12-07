import '../constants/app_constants.dart';

/// Jenis notifikasi untuk tiket mahasiswa.
enum QueueAlert { hampirGiliran, dipanggil, dilewati }

/// Aturan kapan notifikasi dikirim. Dipisah dari Firebase agar bisa
/// diuji dengan unit test.
class QueueAlertRules {
  const QueueAlertRules._();

  /// Sisa antrean di depan yang memicu notifikasi "hampir giliran".
  static const almostThreshold = 2;

  /// Notifikasi karena status tiket berubah.
  /// [previous] null berarti tiket baru terlihat (belum ada status lama),
  /// jadi tidak ada notifikasi agar tiket lama tidak memicu ulang.
  static QueueAlert? forStatusChange({
    required String? previous,
    required String current,
  }) {
    if (previous == null || previous == current) return null;

    if (current == QueueStatus.dipanggil) return QueueAlert.dipanggil;
    if (current == QueueStatus.dilewati) return QueueAlert.dilewati;

    return null;
  }

  /// Notifikasi "hampir giliran": tiket masih menunggu, petugas sudah
  /// mulai memanggil (currentNumber > 0), dan sisa di depan <= ambang.
  static bool isAlmostTurn({
    required String status,
    required int aheadCount,
    required int currentNumber,
  }) {
    return status == QueueStatus.menunggu &&
        currentNumber > 0 &&
        aheadCount > 0 &&
        aheadCount <= almostThreshold;
  }

  static String title(QueueAlert alert, String nomor) {
    switch (alert) {
      case QueueAlert.hampirGiliran:
        return 'Sebentar lagi giliran $nomor';
      case QueueAlert.dipanggil:
        return 'Nomor $nomor dipanggil';
      case QueueAlert.dilewati:
        return 'Nomor $nomor dilewati';
    }
  }

  static String body(
    QueueAlert alert, {
    required String namaLayanan,
    int aheadCount = 0,
  }) {
    switch (alert) {
      case QueueAlert.hampirGiliran:
        return 'Tinggal $aheadCount orang lagi di $namaLayanan. '
            'Mulai menuju loket.';
      case QueueAlert.dipanggil:
        return 'Segera datang ke loket $namaLayanan.';
      case QueueAlert.dilewati:
        return 'Kamu tidak ada saat dipanggil di $namaLayanan. '
            'Ambil nomor baru jika masih perlu dilayani.';
    }
  }
}
