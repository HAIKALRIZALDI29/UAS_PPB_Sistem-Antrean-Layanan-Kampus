/// Pengecekan jam operasional loket.
///
/// Format jam di Firestore: "08:00" atau "08.00". Jika jam buka atau
/// jam tutup kosong atau tidak bisa dibaca, loket dianggap tidak dibatasi
/// jam (hanya mengikuti tombol buka/tutup petugas).
class OperatingHours {
  const OperatingHours._();

  /// Mengubah "08:30" / "08.30" menjadi menit sejak tengah malam.
  static int? parseMinutes(String value) {
    final match = RegExp(r'^\s*(\d{1,2})[:.](\d{2})\s*$').firstMatch(value);
    if (match == null) return null;

    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour > 23 || minute > 59) return null;

    return hour * 60 + minute;
  }

  /// true jika [now] berada di antara jam buka (termasuk) dan jam tutup
  /// (tidak termasuk). Jam tidak valid dianggap tidak membatasi.
  static bool isWithin({
    required String jamBuka,
    required String jamTutup,
    DateTime? now,
  }) {
    final open = parseMinutes(jamBuka);
    final close = parseMinutes(jamTutup);
    if (open == null || close == null || open == close) return true;

    final time = now ?? DateTime.now();
    final current = time.hour * 60 + time.minute;

    if (open < close) {
      return current >= open && current < close;
    }

    // Jam operasional melewati tengah malam, contoh 20:00 sampai 02:00.
    return current >= open || current < close;
  }

  /// true jika [time] sudah lewat jam tutup hari [today] (atau sudah
  /// berganti hari). Jam tidak valid atau jam yang melewati tengah malam
  /// dianggap tidak membatasi.
  static bool isPastClosing({
    required DateTime time,
    required String jamBuka,
    required String jamTutup,
    DateTime? today,
  }) {
    final open = parseMinutes(jamBuka);
    final close = parseMinutes(jamTutup);
    if (open == null || close == null || open >= close) return false;

    final base = today ?? DateTime.now();
    final sameDay = time.year == base.year &&
        time.month == base.month &&
        time.day == base.day;
    if (!sameDay) return time.isAfter(base);

    return time.hour * 60 + time.minute >= close;
  }

  /// Kalimat untuk pengguna saat loket di luar jam layanan.
  static String closedMessage({
    required String jamBuka,
    required String jamTutup,
  }) {
    return 'Loket hanya melayani pukul ${jamBuka.trim()} sampai '
        '${jamTutup.trim()}.';
  }
}
