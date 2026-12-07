import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/operating_hours.dart';
import '../../core/utils/queue_utils.dart';
import '../../core/utils/ui_text.dart';
import '../../models/queue_model.dart';
import '../../models/service_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/queue_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/counter_builder.dart';
import '../../widgets/cq_widgets.dart';
import '../../widgets/minute_ticker.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  late final Stream<List<ServiceModel>> _servicesStream = _firestoreService
      .watchServices();

  Stream<List<QueueModel>>? _historyStream;
  String? _uid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.read<AuthProvider>().userProfile?.uid;
    if (uid != null && uid != _uid) {
      _uid = uid;
      _historyStream = _firestoreService.watchQueueHistory(uid: uid);
    }
  }

  /// Tiket hari ini yang masih menunggu atau sedang dipanggil.
  QueueModel? _activeTicket(List<QueueModel> items) {
    final today = DateKeyUtils.today();
    for (final item in items) {
      final active = item.status == QueueStatus.menunggu ||
          item.status == QueueStatus.dipanggil;
      if (active && item.tanggal == today) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nama = auth.userProfile?.nama ?? 'Mahasiswa';
    final namaDepan = nama.trim().split(RegExp(r'\s+')).first;

    return Scaffold(
      drawer: const AppDrawer(current: '/mahasiswa'),
      body: SafeArea(
        child: StreamBuilder<List<ServiceModel>>(
          stream: _servicesStream,
          builder: (context, serviceSnapshot) {
            final services = serviceSnapshot.data ?? const <ServiceModel>[];
            final serviceById = {for (final s in services) s.id: s};

            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              children: [
                CqHeader(avatarName: nama),
                const SizedBox(height: 14),
                StreamBuilder<List<QueueModel>>(
                  stream: _historyStream,
                  builder: (context, snapshot) {
                    final ticket = _activeTicket(snapshot.data ?? const []);
                    if (ticket == null) {
                      return _EmptyHero(namaDepan: namaDepan);
                    }
                    return _TicketHero(
                      ticket: ticket,
                      service: serviceById[ticket.layananId],
                    );
                  },
                ),
                const SizedBox(height: 14),
                SectionCard(
                  title: 'Loket hari ini',
                  titleTrailing: const Text(
                    'diperbarui langsung',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (serviceSnapshot.connectionState ==
                              ConnectionState.waiting &&
                          services.isEmpty)
                        const LoadingView()
                      else if (serviceSnapshot.hasError)
                        MessageView(
                          text: 'Daftar loket gagal dimuat. '
                              '${UiText.error(serviceSnapshot.error!)}',
                        )
                      else if (services.isEmpty)
                        const MessageView(
                          text: 'Belum ada loket yang terdaftar.',
                        )
                      else
                        for (var i = 0; i < services.length; i++)
                          _ServiceStatusRow(
                            service: services[i],
                            showDivider: i < services.length - 1,
                          ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => context.go('/mahasiswa/layanan'),
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: const Text('Ambil antrean'),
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

class _EmptyHero extends StatelessWidget {
  final String namaDepan;

  const _EmptyHero({required this.namaDepan});

  @override
  Widget build(BuildContext context) {
    return HeroCard(
      children: [
        const HeroBadge(text: 'Belum ada tiket hari ini'),
        const SizedBox(height: 14),
        Text(
          'Halo, $namaDepan.',
          style: const TextStyle(
            fontSize: 26,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text(
          'Mau urus apa hari ini?',
          style: TextStyle(
            fontSize: 26,
            height: 1.2,
            fontWeight: FontWeight.w800,
            color: AppColors.yellow,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Pilih loket, ambil nomor, lalu pantau giliranmu dari sini.',
          style: TextStyle(fontSize: 14, height: 1.55, color: AppColors.onHero),
        ),
        const SizedBox(height: 14),
        HeroPillButton(
          label: 'Ambil antrean',
          onPressed: () => context.go('/mahasiswa/layanan'),
        ),
      ],
    );
  }
}

class _TicketHero extends StatelessWidget {
  final QueueModel ticket;
  final ServiceModel? service;

  const _TicketHero({required this.ticket, required this.service});

  @override
  Widget build(BuildContext context) {
    final namaLayanan = service?.nama ?? 'Layanan ${ticket.layananId}';
    final dipanggil = ticket.status == QueueStatus.dipanggil;

    return HeroCard(
      children: [
        HeroBadge(
          text: dipanggil
              ? 'Giliranmu sekarang'
              : 'Tiketmu di $namaLayanan',
        ),
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          children: [
            Text(
              ticket.nomor,
              style: const TextStyle(
                fontSize: 68,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -2,
                color: AppColors.yellow,
              ),
            ),
            if (ticket.keperluan.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'untuk ${ticket.keperluan}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onHero,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (dipanggil)
          Text(
            'Silakan menuju ${service?.lokasi.isNotEmpty == true ? service!.lokasi : 'loket $namaLayanan'} sekarang.',
            style: const TextStyle(
              fontSize: 14,
              height: 1.55,
              color: AppColors.onHero,
            ),
          )
        else
          CounterBuilder(
            layananId: ticket.layananId,
            tanggal: ticket.tanggal,
            builder: (context, counter) {
              final ahead = QueueProgress.aheadCount(
                nomor: ticket.nomor,
                currentNumber: counter.currentNumber,
              );
              final menit = QueueProgress.estimatedMinutes(
                aheadCount: ahead,
                estimasiMenit: service?.estimasiMenit ?? 0,
              );
              final dilayani = counter.currentNumber > 0
                  ? QueueService.formatQueueNumber(
                      ticket.layananId,
                      counter.currentNumber,
                    )
                  : null;

              return MinuteTicker(
                builder: (context, now) {
                  final kalimat = StringBuffer();
                  kalimat.write(
                    dilayani == null
                        ? 'Loket belum mulai memanggil. '
                        : 'Loket sedang melayani $dilayani. ',
                  );
                  if (ahead == 0) {
                    kalimat.write('Kamu berikutnya, bersiaplah.');
                  } else {
                    kalimat.write('Masih ada $ahead orang sebelum kamu');
                    kalimat.write(
                      menit > 0
                          ? ', perkiraan dilayani pukul '
                                '${UiText.jam(now.add(Duration(minutes: menit)))}.'
                          : '.',
                    );
                  }

                  return Text(
                    kalimat.toString(),
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: AppColors.onHero,
                    ),
                  );
                },
              );
            },
          ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            HeroPillButton(
              label: 'Pantau tiket',
              onPressed: () => context.go('/mahasiswa/tiket/${ticket.id}'),
            ),
            HeroPillButton(
              label: 'Riwayat',
              outlined: true,
              onPressed: () => context.go('/mahasiswa/riwayat'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ServiceStatusRow extends StatelessWidget {
  final ServiceModel service;
  final bool showDivider;

  const _ServiceStatusRow({required this.service, required this.showDivider});

  @override
  Widget build(BuildContext context) {
    return DividedRow(
      showDivider: showDivider,
      child: CounterBuilder(
        layananId: service.id,
        builder: (context, counter) {
          final withinHours = OperatingHours.isWithin(
            jamBuka: service.jamBuka,
            jamTutup: service.jamTutup,
          );
          final open = service.isOpen && withinHours;
          final subtitle = open
              ? '${counter.outstanding} orang menunggu'
              : service.isOpen
              ? OperatingHours.closedMessage(
                  jamBuka: service.jamBuka,
                  jamTutup: service.jamTutup,
                )
              : 'Tutup${service.jamBuka.isNotEmpty ? ', buka pukul ${service.jamBuka}' : ''}';
          final dilayani = open && counter.currentNumber > 0
              ? QueueService.formatQueueNumber(
                  service.id,
                  counter.currentNumber,
                )
              : '–';

          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      UiText.namaPendek(service.nama),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: open
                            ? AppColors.ink
                            : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: open
                            ? AppColors.textMuted
                            : AppColors.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: 'Sedang dilayani',
                child: Text(
                  dilayani,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: open
                        ? AppColors.navy
                        : const Color(0xFFB8C2CE),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
