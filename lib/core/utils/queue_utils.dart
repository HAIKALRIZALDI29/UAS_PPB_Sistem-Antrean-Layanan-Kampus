/// Perhitungan posisi dan estimasi antrean untuk halaman mahasiswa.
///
/// Mahasiswa tidak boleh membaca tiket mahasiswa lain (Security Rules),
/// sehingga posisi dihitung dari nomor tiket dan `currentNumber` pada
/// counter harian. Hasilnya PERKIRAAN: tiket yang dibatalkan atau dilewati
/// di antara dua nomor belum dikurangi.
class QueueProgress {
  const QueueProgress._();

  /// Mengambil angka urut dari nomor antrean. "A012" -> 12, "K001" -> 1.
  /// Mengembalikan 0 jika nomor tidak memiliki angka di akhir.
  static int sequenceFromNomor(String nomor) {
    final match = RegExp(r'(\d+)$').firstMatch(nomor);

    if (match == null) return 0;

    return int.parse(match.group(1)!);
  }

  /// Jumlah antrean di depan tiket.
  /// Contoh: tiket A005, sedang dilayani A002 -> 2 (A003 dan A004).
  static int aheadCount({required String nomor, required int currentNumber}) {
    final sequence = sequenceFromNomor(nomor);

    final ahead = sequence - currentNumber - 1;

    return ahead > 0 ? ahead : 0;
  }

  /// Estimasi waktu tunggu dalam menit = antrean di depan x estimasi per orang.
  static int estimatedMinutes({
    required int aheadCount,
    required int estimasiMenit,
  }) {
    if (aheadCount <= 0 || estimasiMenit <= 0) return 0;

    return aheadCount * estimasiMenit;
  }

  /// Perkiraan jam dilayani = sekarang + (antrean di depan x estimasi).
  /// Mengembalikan null jika estimasi per orang belum diisi petugas.
  /// Jika tidak ada antrean di depan, hasilnya sama dengan [now].
  static DateTime? estimatedServeTime({
    required int aheadCount,
    required int estimasiMenit,
    DateTime? now,
  }) {
    if (estimasiMenit <= 0) return null;

    final menit = estimatedMinutes(
      aheadCount: aheadCount,
      estimasiMenit: estimasiMenit,
    );

    return (now ?? DateTime.now()).add(Duration(minutes: menit));
  }
}
