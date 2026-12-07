import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:intl/intl.dart';

import '../../models/queue_model.dart';
import '../constants/app_constants.dart';
import 'date_utils.dart';

/// Teks yang dipakai bersama oleh halaman mahasiswa.
class UiText {
  const UiText._();

  /// Pesan error dari service (StateError) atau error lain.
  static String error(Object error) {
    if (error is StateError) return error.message;
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Akses ditolak oleh server. Coba masuk ulang.';
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  /// Pesan error login dan registrasi.
  static String auth(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Format email belum benar.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email atau password salah.';
        case 'email-already-in-use':
          return 'Email ini sudah terdaftar. Masuk saja.';
        case 'weak-password':
          return 'Password minimal 6 karakter.';
        case 'network-request-failed':
          return 'Tidak ada koneksi internet.';
        case 'too-many-requests':
          return 'Terlalu banyak percobaan. Tunggu sebentar.';
        default:
          return error.message ?? 'Gagal masuk (${error.code}).';
      }
    }
    return UiText.error(error);
  }

  /// Label status tiket untuk mahasiswa.
  static String status(String status) {
    switch (status) {
      case QueueStatus.menunggu:
        return 'Menunggu dipanggil';
      case QueueStatus.dipanggil:
        return 'Giliranmu sekarang';
      case QueueStatus.selesai:
        return 'Selesai dilayani';
      case QueueStatus.dilewati:
        return 'Dilewati';
      case QueueStatus.batal:
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  /// Tiket hari sebelumnya yang tidak sempat dipanggil atau diselesaikan.
  static bool isExpired(QueueModel ticket) {
    final active = ticket.status == QueueStatus.menunggu ||
        ticket.status == QueueStatus.dipanggil;
    return active && ticket.tanggal.compareTo(DateKeyUtils.today()) < 0;
  }

  /// Label status yang memperhitungkan tiket kedaluwarsa.
  static String statusOf(QueueModel ticket) {
    return isExpired(ticket) ? 'Kedaluwarsa' : status(ticket.status);
  }

  /// Jam dalam format Indonesia, contoh 09.15.
  static String jam(DateTime time) => DateFormat('HH.mm').format(time);

  /// Tanggal singkat dari kunci yyyy-MM-dd, contoh 7 Des 2026.
  static String tanggal(String key) {
    final parsed = DateTime.tryParse(key);
    if (parsed == null) return key;
    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${parsed.day} ${bulan[parsed.month - 1]} ${parsed.year}';
  }

  /// Nama layanan tanpa awalan "Layanan ", untuk daftar yang ringkas.
  static String namaPendek(String nama) {
    return nama.startsWith('Layanan ') ? nama.substring(8) : nama;
  }
}
