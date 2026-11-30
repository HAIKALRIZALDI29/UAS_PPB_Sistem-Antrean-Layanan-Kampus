// =====================================================
// ALUR SEMENTARA MAHASISWA (UNTUK PENGUJIAN INTEGRASI)
// =====================================================
// Layar minimal agar alur F2 (ambil nomor), F3 (pantau realtime), dan
// F5 (batal, riwayat) bisa diuji end-to-end terhadap QueueService dan
// Security Rules sebelum UI Anggota A tersambung.
//
// BUKAN pengganti UI Anggota A. Saat halaman asli siap, ganti builder
// di main.dart lalu hapus folder screens/temp/. Panggilan service di
// file ini adalah contoh pemakaian yang benar untuk UI asli:
//   - QueueService.takeTicket(...)
//   - FirestoreService.watchTicket(...), watchDailyCounter(...)
//   - QueueService.cancelQueue(...)
//   - FirestoreService.watchQueueHistory(...)
//   - QueueProgress.aheadCount(...), QueueProgress.estimatedMinutes(...)

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/queue_utils.dart';
import '../../models/daily_counter_model.dart';
import '../../models/queue_model.dart';
import '../../models/service_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/queue_service.dart';

String _errorText(Object error) {
  if (error is StateError) return error.message;

  return error.toString();
}

// -----------------------------------------------------
// DETAIL LAYANAN: pilih keperluan, ambil nomor
// -----------------------------------------------------

class TempServiceDetailScreen extends StatefulWidget {
  final String layananId;

  const TempServiceDetailScreen({super.key, required this.layananId});

  @override
  State<TempServiceDetailScreen> createState() =>
      _TempServiceDetailScreenState();
}

class _TempServiceDetailScreenState extends State<TempServiceDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  final QueueService _queueService = QueueService();

  late final Stream<ServiceModel?> _serviceStream = _firestoreService
      .watchServiceById(widget.layananId);

  String? _selectedKeperluan;

  bool _isSubmitting = false;

  Future<void> _takeTicket(ServiceModel service) async {
    final uid = context.read<AuthProvider>().userProfile?.uid;
    final keperluan = _selectedKeperluan;

    if (uid == null || keperluan == null || _isSubmitting) return;

    final messenger = ScaffoldMessenger.of(context);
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
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengambil nomor: ${_errorText(error)}')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ambil Nomor Antrean'),
        leading: BackButton(onPressed: () => context.go('/mahasiswa')),
      ),
      body: StreamBuilder<ServiceModel?>(
        stream: _serviceStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat: ${snapshot.error}'));
          }

          final service = snapshot.data;

          if (service == null) {
            return const Center(child: Text('Layanan tidak ditemukan.'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                service.nama,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text('Lokasi: ${service.lokasi.isEmpty ? '-' : service.lokasi}'),
              Text('Jam: ${service.jamBuka} - ${service.jamTutup}'),
              Text('Estimasi: ${service.estimasiMenit} menit/orang'),
              const SizedBox(height: 8),
              Text(
                service.isOpen ? 'Status: buka' : 'Status: tutup',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: service.isOpen ? Colors.green : Colors.red,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Pilih keperluan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in service.keperluan)
                    ChoiceChip(
                      label: Text(item),
                      selected: _selectedKeperluan == item,
                      onSelected: (_) {
                        setState(() => _selectedKeperluan = item);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed:
                    (service.isOpen &&
                        _selectedKeperluan != null &&
                        !_isSubmitting)
                    ? () => _takeTicket(service)
                    : null,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Ambil Nomor'),
              ),
              if (!service.isOpen)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Layanan sedang ditutup.'),
                ),
            ],
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------
// TIKET: status realtime, posisi, estimasi, batal
// -----------------------------------------------------

class TempTicketScreen extends StatefulWidget {
  final String antreanId;

  const TempTicketScreen({super.key, required this.antreanId});

  @override
  State<TempTicketScreen> createState() => _TempTicketScreenState();
}

class _TempTicketScreenState extends State<TempTicketScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  final QueueService _queueService = QueueService();

  late final Stream<QueueModel?> _ticketStream = _firestoreService.watchTicket(
    widget.antreanId,
  );

  // Stream counter dan layanan dibuat sekali setelah layananId diketahui.
  String? _streamKey;
  Stream<DailyCounter>? _counterStream;
  Stream<ServiceModel?>? _serviceStream;

  bool _isCancelling = false;

  void _prepareStreams(QueueModel ticket) {
    final key = '${ticket.layananId}|${ticket.tanggal}';

    if (_streamKey == key) return;

    _streamKey = key;

    _counterStream = _firestoreService.watchDailyCounter(
      layananId: ticket.layananId,
      tanggal: ticket.tanggal,
    );

    _serviceStream = _firestoreService.watchServiceById(ticket.layananId);
  }

  Future<void> _cancel(QueueModel ticket) async {
    final uid = context.read<AuthProvider>().userProfile?.uid;

    if (uid == null || _isCancelling) return;

    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan antrean?'),
        content: Text('Tiket ${ticket.nomor} akan dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCancelling = true);

    try {
      await _queueService.cancelQueue(antreanId: ticket.id, uid: uid);

      messenger.showSnackBar(
        const SnackBar(content: Text('Antrean dibatalkan.')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal membatalkan: ${_errorText(error)}')),
      );
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  String _statusMessage(String status) {
    switch (status) {
      case QueueStatus.menunggu:
        return 'Menunggu giliran.';
      case QueueStatus.dipanggil:
        return 'Giliran Anda. Silakan menuju loket.';
      case QueueStatus.selesai:
        return 'Pelayanan selesai.';
      case QueueStatus.dilewati:
        return 'Antrean dilewati karena tidak hadir.';
      case QueueStatus.batal:
        return 'Antrean dibatalkan.';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tiket Antrean'),
        leading: BackButton(onPressed: () => context.go('/mahasiswa')),
      ),
      body: StreamBuilder<QueueModel?>(
        stream: _ticketStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat tiket: ${snapshot.error}'));
          }

          final ticket = snapshot.data;

          if (ticket == null) {
            return const Center(child: Text('Tiket tidak ditemukan.'));
          }

          _prepareStreams(ticket);

          final isActive =
              ticket.status == QueueStatus.menunggu ||
              ticket.status == QueueStatus.dipanggil;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Text(
                  ticket.nomor,
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Center(child: Text('Status: ${ticket.status}')),
              const SizedBox(height: 4),
              Center(child: Text(_statusMessage(ticket.status))),
              const SizedBox(height: 16),
              Text('Keperluan: ${ticket.keperluan}'),
              Text('Tanggal: ${ticket.tanggal}'),
              const SizedBox(height: 16),
              if (isActive)
                StreamBuilder<DailyCounter>(
                  stream: _counterStream,
                  builder: (context, counterSnapshot) {
                    final counter =
                        counterSnapshot.data ?? const DailyCounter();

                    final ahead = QueueProgress.aheadCount(
                      nomor: ticket.nomor,
                      currentNumber: counter.currentNumber,
                    );

                    return StreamBuilder<ServiceModel?>(
                      stream: _serviceStream,
                      builder: (context, serviceSnapshot) {
                        final estimasi = QueueProgress.estimatedMinutes(
                          aheadCount: ahead,
                          estimasiMenit:
                              serviceSnapshot.data?.estimasiMenit ?? 0,
                        );

                        final nowServing = counter.currentNumber > 0
                            ? QueueService.formatQueueNumber(
                                ticket.layananId,
                                counter.currentNumber,
                              )
                            : '-';

                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Sedang dilayani: $nowServing'),
                                Text('Antrean di depan Anda: $ahead'),
                                Text('Perkiraan waktu tunggu: $estimasi menit'),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              const SizedBox(height: 16),
              if (ticket.status == QueueStatus.menunggu)
                OutlinedButton(
                  onPressed: _isCancelling ? null : () => _cancel(ticket),
                  child: const Text('Batalkan Antrean'),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/mahasiswa/riwayat'),
                child: const Text('Lihat riwayat'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------
// RIWAYAT ANTREAN
// -----------------------------------------------------

class TempHistoryScreen extends StatefulWidget {
  const TempHistoryScreen({super.key});

  @override
  State<TempHistoryScreen> createState() => _TempHistoryScreenState();
}

class _TempHistoryScreenState extends State<TempHistoryScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  Stream<List<QueueModel>>? _historyStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final uid = context.read<AuthProvider>().userProfile?.uid;

    if (uid != null && _historyStream == null) {
      _historyStream = _firestoreService.watchQueueHistory(uid: uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Antrean'),
        leading: BackButton(onPressed: () => context.go('/mahasiswa')),
      ),
      body: _historyStream == null
          ? const Center(child: Text('Profil belum termuat.'))
          : StreamBuilder<List<QueueModel>>(
              stream: _historyStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Gagal memuat riwayat: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final items = snapshot.data ?? [];

                if (items.isEmpty) {
                  return const Center(
                    child: Text('Belum ada riwayat antrean.'),
                  );
                }

                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];

                    return ListTile(
                      title: Text('${item.nomor} - ${item.keperluan}'),
                      subtitle: Text('${item.tanggal} | ${item.status}'),
                      onTap: () => context.go('/mahasiswa/tiket/${item.id}'),
                    );
                  },
                );
              },
            ),
    );
  }
}
