import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/operating_hours.dart';
import '../../core/utils/queue_utils.dart';
import '../../core/utils/ui_text.dart';
import '../../models/service_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/queue_service.dart';
import '../../widgets/counter_builder.dart';
import '../../widgets/cq_widgets.dart';

/// Pilih keperluan di satu loket, lalu ambil nomor antrean.
class ServiceDetailScreen extends StatefulWidget {
  final String layananId;

  const ServiceDetailScreen({super.key, required this.layananId});

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final QueueService _queueService = QueueService();

  late final Stream<ServiceModel?> _serviceStream = _firestoreService
      .watchServiceById(widget.layananId);

  String? _selected;
  bool _isSubmitting = false;

  Future<void> _takeTicket(ServiceModel service) async {
    final uid = context.read<AuthProvider>().userProfile?.uid;
    final keperluan = _selected;
    final messenger = ScaffoldMessenger.of(context);

    if (keperluan == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Pilih keperluanmu dulu.')),
      );
      return;
    }
    if (uid == null || _isSubmitting) return;

    final router = GoRouter.of(context);
    setState(() => _isSubmitting = true);

    try {
      final antreanId = await _queueService.takeTicket(
        layananId: service.id,
        uid: uid,
        keperluan: keperluan,
      );
      router.go('/mahasiswa/tiket/$antreanId');
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(UiText.error(error))));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<ServiceModel?>(
          stream: _serviceStream,
          builder: (context, snapshot) {
            const header = CqHeader(
              title: 'Ambil antrean',
              backTo: '/mahasiswa/layanan',
            );

            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                children: [header, const LoadingView()],
              );
            }

            final service = snapshot.data;
            if (snapshot.hasError || service == null) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                children: [
                  header,
                  MessageView(
                    text: snapshot.hasError
                        ? 'Loket gagal dimuat. ${UiText.error(snapshot.error!)}'
                        : 'Loket ini tidak ditemukan. Kembali dan pilih loket lain.',
                  ),
                ],
              );
            }

            final withinHours = OperatingHours.isWithin(
              jamBuka: service.jamBuka,
              jamTutup: service.jamTutup,
            );
            final canTake = service.isOpen && withinHours;

            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              children: [
                header,
                const SizedBox(height: 14),
                _ServiceHero(service: service, withinHours: withinHours),
                const SizedBox(height: 14),
                SectionCard(
                  title: 'Pilih keperluanmu',
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (service.keperluan.isEmpty)
                        const MessageView(
                          text: 'Loket ini belum mengisi daftar keperluan.',
                        ),
                      for (var i = 0; i < service.keperluan.length; i++)
                        _PurposeTile(
                          label: service.keperluan[i],
                          selected: _selected == service.keperluan[i],
                          showDivider: i < service.keperluan.length - 1,
                          enabled: canTake && !_isSubmitting,
                          onTap: () {
                            setState(() => _selected = service.keperluan[i]);
                          },
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FilledButton(
                              onPressed: (!canTake || _isSubmitting)
                                  ? null
                                  : () => _takeTicket(service),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      !service.isOpen
                                          ? 'Loket sedang tutup'
                                          : withinHours
                                          ? 'Ambil nomor antrean'
                                          : 'Di luar jam layanan',
                                    ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Satu tiket aktif per loket setiap hari.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ServiceHero extends StatelessWidget {
  final ServiceModel service;
  final bool withinHours;

  const _ServiceHero({required this.service, required this.withinHours});

  @override
  Widget build(BuildContext context) {
    final lokasi = service.lokasi.isEmpty ? '' : '${service.lokasi}. ';
    final jam = (service.jamBuka.isNotEmpty && service.jamTutup.isNotEmpty)
        ? 'Buka ${service.jamBuka} sampai ${service.jamTutup}. '
        : '';

    return HeroCard(
      children: [
        Text(
          service.nama,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        CounterBuilder(
          layananId: service.id,
          builder: (context, counter) {
            final dilayani = counter.currentNumber > 0
                ? QueueService.formatQueueNumber(
                    service.id,
                    counter.currentNumber,
                  )
                : null;
            final menit = QueueProgress.estimatedMinutes(
              aheadCount: counter.outstanding,
              estimasiMenit: service.estimasiMenit,
            );

            final kondisi = !service.isOpen
                ? 'Loket sedang tutup, jadi nomor belum bisa diambil.'
                : !withinHours
                ? '${OperatingHours.closedMessage(jamBuka: service.jamBuka, jamTutup: service.jamTutup)} '
                      'Datang lagi saat jam layanan.'
                : dilayani == null
                    ? 'Belum ada yang dipanggil hari ini. '
                          '${counter.outstanding} orang sudah mengambil nomor.'
                    : 'Sedang melayani $dilayani dengan '
                          '${counter.outstanding} orang menunggu'
                          '${menit > 0 ? '. Kalau ambil nomor sekarang, perkiraan dilayani pukul ${UiText.jam(DateTime.now().add(Duration(minutes: menit)))} (${_durasi(menit)} lagi).' : '.'}';

            return Text(
              '$lokasi$jam$kondisi',
              style: const TextStyle(
                fontSize: 14,
                height: 1.55,
                color: AppColors.onHero,
              ),
            );
          },
        ),
      ],
    );
  }

  static String _durasi(int menit) {
    if (menit < 60) return '$menit menit';
    final jam = menit ~/ 60;
    final sisa = menit % 60;
    return sisa == 0 ? '$jam jam' : '$jam jam $sisa menit';
  }
}

class _PurposeTile extends StatelessWidget {
  final String label;
  final bool selected;
  final bool showDivider;
  final bool enabled;
  final VoidCallback onTap;

  const _PurposeTile({
    required this.label,
    required this.selected,
    required this.showDivider,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.skyTint : Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: BoxDecoration(
              border: showDivider
                  ? const Border(bottom: BorderSide(color: AppColors.lineSoft))
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: selected ? AppColors.teal : AppColors.textFaint,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: enabled ? AppColors.ink : AppColors.textFaint,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
