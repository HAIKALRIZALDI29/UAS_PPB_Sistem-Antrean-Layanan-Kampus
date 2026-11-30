/// Counter antrean harian: layanan/{layananId}/harian/{yyyy-MM-dd}
///
/// - [lastNumber]    : nomor terakhir yang diberikan kepada mahasiswa
/// - [currentNumber] : nomor yang sedang dilayani petugas
class DailyCounter {
  final int lastNumber;
  final int currentNumber;

  const DailyCounter({this.lastNumber = 0, this.currentNumber = 0});

  factory DailyCounter.fromMap(Map<String, dynamic> data) {
    return DailyCounter(
      lastNumber: (data['lastNumber'] as num?)?.toInt() ?? 0,
      currentNumber: (data['currentNumber'] as num?)?.toInt() ?? 0,
    );
  }

  /// Jumlah nomor yang sudah diberikan tetapi belum dilayani.
  int get outstanding =>
      lastNumber > currentNumber ? lastNumber - currentNumber : 0;
}
