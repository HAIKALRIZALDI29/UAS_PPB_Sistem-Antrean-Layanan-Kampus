import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/operating_hours.dart';
import '../../core/utils/ui_text.dart';
import '../../models/service_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/counter_builder.dart';
import '../../widgets/cq_widgets.dart';

/// Daftar loket: cari, lihat yang buka, lalu pilih untuk ambil nomor.
class ServiceListScreen extends StatefulWidget {
  const ServiceListScreen({super.key});

  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _searchController = TextEditingController();

  late final Stream<List<ServiceModel>> _servicesStream = _firestoreService
      .watchServices();

  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Cocokkan nama loket atau salah satu keperluannya.
  bool _matches(ServiceModel service) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    if (service.nama.toLowerCase().contains(q)) return true;
    return service.keperluan.any((k) => k.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(current: '/mahasiswa/layanan'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            const CqHeader(title: 'Ambil antrean', backTo: '/mahasiswa'),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppDecor.radiusCard),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: AppColors.line),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Mau ke loket mana?',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onChanged: (value) {
                            setState(() => _query = value.trim());
                          },
                          decoration: const InputDecoration(
                            hintText: 'Contoh: KRS, transkrip, KTM',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        ),
                      ],
                    ),
                  ),
                  StreamBuilder<List<ServiceModel>>(
                    stream: _servicesStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                              ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const LoadingView();
                      }
                      if (snapshot.hasError) {
                        return MessageView(
                          text: 'Daftar loket gagal dimuat. '
                              '${UiText.error(snapshot.error!)}',
                        );
                      }

                      final all = snapshot.data ?? const <ServiceModel>[];
                      // Loket buka di atas, loket tutup di bawah.
                      final services = all.where(_matches).toList()
                        ..sort((a, b) {
                          if (a.isOpen == b.isOpen) {
                            return a.nama.compareTo(b.nama);
                          }
                          return a.isOpen ? -1 : 1;
                        });

                      if (services.isEmpty) {
                        return MessageView(
                          text: _query.isEmpty
                              ? 'Belum ada loket yang terdaftar.'
                              : 'Tidak ada loket untuk "$_query". '
                                    'Coba kata lain, misalnya KRS.',
                        );
                      }

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                        child: Column(
                          children: [
                            for (var i = 0; i < services.length; i++)
                              _ServiceTile(
                                service: services[i],
                                showDivider: i < services.length - 1,
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  final ServiceModel service;
  final bool showDivider;

  const _ServiceTile({required this.service, required this.showDivider});

  @override
  Widget build(BuildContext context) {
    final withinHours = OperatingHours.isWithin(
      jamBuka: service.jamBuka,
      jamTutup: service.jamTutup,
    );
    final open = service.isOpen && withinHours;
    final kode = service.id.isEmpty ? '?' : service.id[0].toUpperCase();
    final keperluan = service.keperluan.take(3).join(', ');

    final tile = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: AppColors.lineSoft))
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: open ? const Color(0xFFE3EEF8) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: open
                  ? null
                  : Border.all(color: const Color(0xFFC9D2DD), width: 1.5),
            ),
            child: Text(
              kode,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: open ? AppColors.navy : AppColors.textFaint,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  UiText.namaPendek(service.nama),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: open ? AppColors.ink : AppColors.textFaint,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  open
                      ? (keperluan.isEmpty ? service.lokasi : keperluan)
                      : service.isOpen
                      ? OperatingHours.closedMessage(
                          jamBuka: service.jamBuka,
                          jamTutup: service.jamTutup,
                        )
                      : 'Tutup${service.jamBuka.isNotEmpty ? ', buka pukul ${service.jamBuka}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: open ? AppColors.textMuted : AppColors.textFaint,
                  ),
                ),
              ],
            ),
          ),
          if (open)
            CounterBuilder(
              layananId: service.id,
              builder: (context, counter) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${counter.outstanding}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'menunggu',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );

    if (!open) return tile;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.go('/mahasiswa/layanan/${service.id}'),
        child: tile,
      ),
    );
  }
}
