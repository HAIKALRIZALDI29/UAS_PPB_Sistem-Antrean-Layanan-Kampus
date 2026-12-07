import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/cq_widgets.dart';

/// Halaman Bantuan: cara memakai CampusQueue dan daftar lokasi loket.
/// Dibuka dari menu samping (item "Bantuan").
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            // TODO 1: Header halaman.
            // Pakai CqHeader dengan title 'Bantuan' dan backTo '/mahasiswa'.

            const SizedBox(height: 14),

            // TODO 2: Kartu "Cara mengambil antrean".
            // Pakai SectionCard(title: ..., child: Column(...)).
            // Isi Column dengan 4-5 langkah, satu Text per langkah, contoh:
            //   1. Buka menu Ambil antrean.
            //   2. ...
            // Gaya teks: fontSize 14, height 1.55, color AppColors.textBody.

            const SizedBox(height: 14),

            // TODO 3: Kartu "Lokasi loket".
            // SectionCard berisi baris per loket (Akademik, Keuangan, dst).
            // Tiap baris: nama loket di kiri, lokasi di kanan (pakai Row +
            // Expanded). Ambil lokasinya dari docs/data-layanan.md.
            // Pakai DividedRow dari cq_widgets.dart supaya ada garis pemisah.

            const SizedBox(height: 14),

            // TODO 4: Kartu "Kalau nomormu dilewati".
            // Satu paragraf: apa yang terjadi bila tidak datang saat
            // dipanggil, dan bahwa mahasiswa bisa mengambil nomor baru.
          ],
        ),
      ),
    );
  }
}