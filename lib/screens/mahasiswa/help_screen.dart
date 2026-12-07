import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/ui_text.dart';
import '../../models/service_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/cq_widgets.dart';

/// Halaman Bantuan: cara memakai CampusQueue dan daftar lokasi loket.
/// Dibuka dari menu samping (item "Bantuan").
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  // Lokasi dan jam diambil dari Firestore agar selalu sama dengan data loket.
  late final Stream<List<ServiceModel>> _servicesStream = FirestoreService()
      .watchServices();

  static const _steps = [
    'Buka menu Ambil antrean, lalu pilih loket yang ingin kamu datangi.',
    'Pilih keperluanmu dan tekan Ambil nomor antrean.',
    'Pantau tiket dari beranda. Posisimu dan perkiraan waktu panggil '
        'diperbarui sendiri.',
    'Saat tiket berubah menjadi "Giliranmu sekarang", datang ke loket '
        'dan tunjukkan nomormu.',
    'Kalau batal datang, tekan Batalkan antrean agar orang berikutnya '
        'tidak menunggu.',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  CqRoundButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Kembali',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Bantuan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: 'Cara mengambil antrean',
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                children: [
                  for (var i = 0; i < _steps.length; i++)
                    DividedRow(
                      showDivider: i < _steps.length - 1,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.skyTint,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _steps[i],
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.55,
                                color: AppColors.textBody,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: 'Lokasi dan jam loket',
              child: StreamBuilder<List<ServiceModel>>(
                stream: _servicesStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const LoadingView();
                  }
                  if (snapshot.hasError) {
                    return MessageView(
                      text: 'Data loket gagal dimuat. '
                          '${UiText.error(snapshot.error!)}',
                    );
                  }

                  final services = snapshot.data ?? const <ServiceModel>[];
                  if (services.isEmpty) {
                    return const MessageView(
                      text: 'Belum ada loket yang terdaftar.',
                    );
                  }

                  return Column(
                    children: [
                      for (var i = 0; i < services.length; i++)
                        DividedRow(
                          showDivider: i < services.length - 1,
                          child: _ServiceInfoRow(service: services[i]),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            const SectionCard(
              title: 'Kalau nomormu dilewati',
              padding: EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Text(
                'Petugas melewati nomor yang tidak datang saat dipanggil, '
                'lalu memanggil nomor berikutnya. Nomor yang dilewati tidak '
                'bisa dipakai lagi. Kalau masih perlu ke loket, ambil nomor '
                'baru dari menu Ambil antrean.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: AppColors.textBody,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceInfoRow extends StatelessWidget {
  final ServiceModel service;

  const _ServiceInfoRow({required this.service});

  @override
  Widget build(BuildContext context) {
    final lokasi = service.lokasi.isEmpty ? 'Lokasi belum diisi' : service.lokasi;
    final jam = (service.jamBuka.isNotEmpty && service.jamTutup.isNotEmpty)
        ? '${service.jamBuka} sampai ${service.jamTutup}'
        : 'Jam belum diisi';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            UiText.namaPendek(service.nama),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                lokasi,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13, color: AppColors.ink),
              ),
              const SizedBox(height: 1),
              Text(
                jam,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}