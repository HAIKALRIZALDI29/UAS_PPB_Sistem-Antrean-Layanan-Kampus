import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/operating_hours.dart';
import '../../core/utils/queue_utils.dart';
import '../../core/utils/ui_text.dart';
import '../../models/daily_counter_model.dart';
import '../../models/queue_model.dart';
import '../../models/service_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/queue_service.dart';
import '../../widgets/counter_builder.dart';
import '../../widgets/cq_widgets.dart';
import '../../widgets/minute_ticker.dart';

/// Tiket realtime: nomor, posisi di antrean, estimasi, dan pembatalan.
/// Dipakai untuk rute tiket dan monitoring.
class TicketScreen extends StatefulWidget {
  final String antreanId;

  const TicketScreen({super.key, required this.antreanId});

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final QueueService _queueService = QueueService();

  late final Stream<QueueModel?> _ticketStream = _firestoreService.watchTicket(
    widget.antreanId,
  );

  String? _serviceKey;
  Stream<ServiceModel?>? _serviceStream;
  bool _isCancelling = false;

  void _prepareService(QueueModel ticket) {
    if (_serviceKey == ticket.layananId) return;
    _serviceKey = ticket.layananId;
    _serviceStream = _firestoreService.watchServiceById(ticket.layananId);
  }

  Future<void> _cancel(QueueModel ticket) async {
    final uid = context.read<AuthProvider>().userProfile?.uid;
    if (uid == null || _isCancelling) return;

    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Batalkan ${ticket.nomor}?'),
        content: const Text(
          'Nomor ini akan hangus. Kalau masih perlu ke loket, '
          'kamu harus mengambil nomor baru dari urutan paling belakang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tetap antre'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Batalkan nomor'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCancelling = true);

    try {
      await _queueService.cancelQueue(antreanId: ticket.id, uid: uid);
      messenger.showSnackBar(
        SnackBar(content: Text('Nomor ${ticket.nomor} dibatalkan.')),
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(UiText.error(error))));
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<QueueModel?>(
          stream: _ticketStream,
          builder: (context, snapshot) {
            const live = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.successDot,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(width: 8, height: 8),
                ),
                SizedBox(width: 6),
                Text(
                  'Tersambung',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
                SizedBox(width: 8),
              ],
            );
            const header = CqHeader(
              title: 'Tiketku',
              backTo: '/mahasiswa',
              trailing: live,
            );

            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                children: const [header, LoadingView()],
              );
            }

            final ticket = snapshot.data;
            if (snapshot.hasError || ticket == null) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                children: [
                  header,
                  MessageView(
                    text: snapshot.hasError
                        ? 'Tiket gagal dimuat. ${UiText.error(snapshot.error!)}'
                        : 'Tiket tidak ditemukan.',
                  ),
                ],
              );
            }

            _prepareService(ticket);

            return StreamBuilder<ServiceModel?>(
              stream: _serviceStream,
              builder: (context, serviceSnapshot) {
                final service = serviceSnapshot.data;
                final waiting = ticket.status == QueueStatus.menunggu &&
                    !UiText.isExpired(ticket);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  children: [
                    header,
                    const SizedBox(height: 14),
                    _TicketHero(ticket: ticket, service: service),
                    const SizedBox(height: 14),
                    if (waiting)
                      CounterBuilder(
                        layananId: ticket.layananId,
                        tanggal: ticket.tanggal,
                        builder: (context, counter) => _PositionCard(
                          ticket: ticket,
                          counter: counter,
                          estimasiMenit: service?.estimasiMenit ?? 0,
                          jamBuka: service?.jamBuka ?? '',
                          jamTutup: service?.jamTutup ?? '',
                        ),
                      )
                    else
                      _StatusCard(ticket: ticket, service: service),
                    if (waiting) ...[
                      const SizedBox(height: 14),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.dangerLine),
                        ),
                        onPressed: _isCancelling ? null : () => _cancel(ticket),
                        child: Text(
                          _isCancelling ? 'Membatalkan...' : 'Batalkan antrean',
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ),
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
    final lokasi = (service?.lokasi.isNotEmpty ?? false)
        ? ' di ${service!.lokasi}'
        : '';
    final keperluan = ticket.keperluan.isNotEmpty
        ? ' untuk ${ticket.keperluan}'
        : '';
    final aktif = !UiText.isExpired(ticket) &&
        (ticket.status == QueueStatus.menunggu ||
            ticket.status == QueueStatus.dipanggil);

    return HeroCard(
      children: [
        HeroBadge(text: UiText.statusOf(ticket)),
        const SizedBox(height: 14),
        Text(
          ticket.nomor,
          style: TextStyle(
            fontSize: 96,
            height: 0.95,
            fontWeight: FontWeight.w800,
            letterSpacing: -4,
            color: aktif ? AppColors.yellow : const Color(0xB3FFFFFF),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '$namaLayanan$keperluan. Diambil pukul '
          '${UiText.jam(ticket.createdAt)}$lokasi.',
          style: const TextStyle(
            fontSize: 14,
            height: 1.55,
            color: AppColors.onHero,
          ),
        ),
      ],
    );
  }
}

/// Deretan nomor dari yang sedang dilayani sampai nomor pengguna.
class _PositionCard extends StatelessWidget {
  final QueueModel ticket;
  final DailyCounter counter;
  final int estimasiMenit;
  final String jamBuka;
  final String jamTutup;

  const _PositionCard({
    required this.ticket,
    required this.counter,
    required this.estimasiMenit,
    required this.jamBuka,
    required this.jamTutup,
  });

  @override
  Widget build(BuildContext context) {
    final mine = QueueProgress.sequenceFromNomor(ticket.nomor);
    final current = counter.currentNumber;
    final ahead = QueueProgress.aheadCount(
      nomor: ticket.nomor,
      currentNumber: current,
    );
    final menit = QueueProgress.estimatedMinutes(
      aheadCount: ahead,
      estimasiMenit: estimasiMenit,
    );

    String nomor(int seq) =>
        QueueService.formatQueueNumber(ticket.layananId, seq);

    // Isi deretan: nomor di loket, beberapa nomor di antaranya, lalu nomormu.
    final chips = <_Chip>[];
    if (current > 0 && current < mine) {
      chips.add(_Chip(nomor(current), _ChipKind.serving));
    }
    final start = current > 0 ? current + 1 : 1;
    final between = [for (var s = start; s < mine; s++) s];
    if (between.length <= 3) {
      chips.addAll(between.map((s) => _Chip(nomor(s), _ChipKind.waiting)));
    } else {
      chips.add(_Chip(nomor(between.first), _ChipKind.waiting));
      chips.add(_Chip('+${between.length - 2}', _ChipKind.gap));
      chips.add(_Chip(nomor(between.last), _ChipKind.waiting));
    }
    chips.add(_Chip(ticket.nomor, _ChipKind.mine));

    final kalimat = StringBuffer();
    if (ahead == 0) {
      kalimat.write('Kamu berikutnya. Mendekatlah ke loket sekarang.');
    } else {
      kalimat.write(
        ahead == 1
            ? 'Satu orang lagi sebelum kamu.'
            : '$ahead orang lagi sebelum kamu.',
      );
      if (menit > 0) {
        kalimat.write(
          ' Perkiraan dihitung dari rata-rata $estimasiMenit menit per orang.',
        );
      }
    }
    kalimat.write(' Halaman ini berganti sendiri saat nomormu dipanggil.');

    return SectionCard(
      title: 'Posisimu di antrean',
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (estimasiMenit > 0) ...[
            MinuteTicker(
              builder: (context, now) => _ServeEstimate(
                serveAt: QueueProgress.estimatedServeTime(
                  aheadCount: ahead,
                  estimasiMenit: estimasiMenit,
                  now: now,
                )!,
                isNext: ahead == 0,
                menit: menit,
                pastClosing: OperatingHours.isPastClosing(
                  time: now.add(Duration(minutes: menit)),
                  jamBuka: jamBuka,
                  jamTutup: jamTutup,
                  today: now,
                ),
                jamTutup: jamTutup,
              ),
            ),
            const SizedBox(height: 18),
          ],
          Semantics(
            label: 'Urutan dari nomor di loket sampai nomormu',
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(child: _ChipView(chip: chips[i])),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            kalimat.toString(),
            style: const TextStyle(
              fontSize: 14,
              height: 1.55,
              color: AppColors.textBody,
            ),
          ),
        ],
      ),
    );
  }
}

/// Blok besar "Perkiraan dilayani pukul 10.25".
class _ServeEstimate extends StatelessWidget {
  final DateTime serveAt;
  final bool isNext;
  final int menit;
  final bool pastClosing;
  final String jamTutup;

  const _ServeEstimate({
    required this.serveAt,
    required this.isNext,
    required this.menit,
    required this.pastClosing,
    required this.jamTutup,
  });

  static String _durasi(int menit) {
    if (menit < 60) return '$menit menit lagi';
    final jam = menit ~/ 60;
    final sisa = menit % 60;
    return sisa == 0 ? '$jam jam lagi' : '$jam jam $sisa menit lagi';
  }

  @override
  Widget build(BuildContext context) {
    final keterangan = isNext
        ? 'Kamu berikutnya'
        : pastClosing
        ? 'Bisa melewati jam tutup ${jamTutup.trim()}. Tanyakan ke petugas.'
        : _durasi(menit);

    return Semantics(
      label: isNext
          ? 'Kamu berikutnya dilayani'
          : 'Perkiraan dilayani pukul ${UiText.jam(serveAt)}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: pastClosing ? const Color(0xFFFFF7E6) : AppColors.skyTint,
          borderRadius: BorderRadius.circular(AppDecor.radiusControl),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Perkiraan dilayani',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    keterangan,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: pastClosing
                          ? const Color(0xFF8A5A00)
                          : AppColors.tealDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              isNext ? 'Sekarang' : UiText.jam(serveAt),
              style: TextStyle(
                fontSize: isNext ? 26 : 36,
                height: 1,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ChipKind { serving, waiting, gap, mine }

class _Chip {
  final String text;
  final _ChipKind kind;

  const _Chip(this.text, this.kind);
}

class _ChipView extends StatelessWidget {
  final _Chip chip;

  const _ChipView({required this.chip});

  @override
  Widget build(BuildContext context) {
    final caption = switch (chip.kind) {
      _ChipKind.serving => 'di loket',
      _ChipKind.mine => 'kamu',
      _ => null,
    };

    final box = switch (chip.kind) {
      _ChipKind.serving => const BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      _ChipKind.mine => BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: AppColors.navy, width: 2),
      ),
      _ChipKind.gap => const BoxDecoration(),
      _ChipKind.waiting => const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
    };

    final color = switch (chip.kind) {
      _ChipKind.serving => Colors.white,
      _ChipKind.mine => AppColors.navy,
      _ => AppColors.textMuted,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (caption != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              caption,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: chip.kind == _ChipKind.serving
                    ? AppColors.tealDark
                    : AppColors.navy,
              ),
            ),
          ),
        Container(
          height: 44,
          alignment: Alignment.center,
          decoration: box,
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                chip.text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: chip.kind == _ChipKind.waiting ||
                          chip.kind == _ChipKind.gap
                      ? FontWeight.w700
                      : FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu untuk tiket yang sudah dipanggil, selesai, dilewati, atau batal.
class _StatusCard extends StatelessWidget {
  final QueueModel ticket;
  final ServiceModel? service;

  const _StatusCard({required this.ticket, required this.service});

  @override
  Widget build(BuildContext context) {
    final lokasi = (service?.lokasi.isNotEmpty ?? false)
        ? service!.lokasi
        : 'loket ${service?.nama ?? ticket.layananId}';

    final expired = UiText.isExpired(ticket);

    final (judul, isi) = switch (ticket.status) {
      _ when expired => (
        'Tiket kedaluwarsa',
        'Tiket ini dari tanggal ${UiText.tanggal(ticket.tanggal)} dan tidak '
            'berlaku lagi. Ambil nomor baru bila masih perlu ke loket.',
      ),
      QueueStatus.dipanggil => (
        'Giliranmu sekarang',
        'Petugas sudah memanggil ${ticket.nomor}. Datang ke $lokasi dan '
            'tunjukkan nomor ini.',
      ),
      QueueStatus.selesai => (
        'Selesai dilayani',
        'Terima kasih. Tiket ini sudah masuk riwayat.',
      ),
      QueueStatus.dilewati => (
        'Nomormu dilewati',
        'Petugas memanggil ${ticket.nomor} tetapi kamu belum datang. '
            'Ambil nomor baru bila masih perlu ke loket.',
      ),
      QueueStatus.batal => (
        'Nomor dibatalkan',
        'Tiket ini sudah tidak berlaku. Ambil nomor baru bila perlu.',
      ),
      _ => ('Status tiket', UiText.status(ticket.status)),
    };

    final dipanggil = !expired && ticket.status == QueueStatus.dipanggil;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: dipanggil ? const Color(0xFFFDF1D6) : AppColors.surface,
        borderRadius: BorderRadius.circular(AppDecor.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: dipanggil ? const Color(0xFF7A4B00) : AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isi,
            style: TextStyle(
              fontSize: 14,
              height: 1.55,
              color: dipanggil ? const Color(0xFF7A4B00) : AppColors.textBody,
            ),
          ),
        ],
      ),
    );
  }
}
