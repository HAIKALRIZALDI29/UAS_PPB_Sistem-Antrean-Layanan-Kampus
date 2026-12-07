import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/ui_text.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cq_widgets.dart';

import '../../models/service_model.dart';
import '../../models/queue_model.dart';

import '../../services/firestore_service.dart';
import '../../services/queue_service.dart';

class PetugasDashboardScreen extends StatefulWidget {
  const PetugasDashboardScreen({super.key});

  @override
  State<PetugasDashboardScreen> createState() => _PetugasDashboardScreenState();
}

class _PetugasDashboardScreenState extends State<PetugasDashboardScreen> {
  // =====================================================
  // SERVICE
  // =====================================================

  final FirestoreService _firestoreService = FirestoreService();

  final QueueService _queueService = QueueService();

  // =====================================================
  // STREAM CACHE
  // =====================================================

  String? _streamLayananId;

  Stream<ServiceModel?>? _serviceStream;

  Stream<QueueModel?>? _currentQueueStream;

  Stream<List<QueueModel>>? _waitingQueueStream;

  // =====================================================
  // STATE
  // =====================================================

  bool _isProcessing = false;

  bool _isLoggingOut = false;

  // Loket yang sedang dipilih petugas (untuk petugas multi-layanan).
  String? _selectedLayananId;

  // =====================================================
  // MENYIAPKAN STREAM FIRESTORE
  // =====================================================

  void _prepareStreams(String layananId) {
    if (_streamLayananId == layananId) {
      return;
    }

    _streamLayananId = layananId;

    _serviceStream = _firestoreService.watchServiceById(layananId);

    _currentQueueStream = _firestoreService.watchCurrentQueue(
      layananId: layananId,
    );

    _waitingQueueStream = _firestoreService.watchWaitingQueue(
      layananId: layananId,
    );
  }

  // =====================================================
  // MENAMPILKAN PESAN
  // =====================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // =====================================================
  // FORMAT ERROR
  // =====================================================

  String _errorMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  // =====================================================
  // KONFIRMASI AKSI
  // =====================================================

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmText,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(confirmText),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  // =====================================================
  // 1. MEMANGGIL ANTREAN BERIKUTNYA
  // =====================================================

  Future<void> _callNext(String layananId) async {
    if (_isProcessing) return;

    final confirmed = await _confirmAction(
      title: 'Panggil antrean berikutnya?',
      message:
          'Sistem akan memanggil mahasiswa dengan nomor '
          'antrean paling awal.',
      confirmText: 'Panggil',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final result = await _queueService.callNext(layananId: layananId);

      if (result == null) {
        _showMessage('Tidak ada antrean yang menunggu.');
      } else {
        _showMessage('Antrean ${result.nomor} berhasil dipanggil.');
      }
    } catch (error) {
      _showMessage('Gagal memanggil antrean: ${_errorMessage(error)}');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // =====================================================
  // 2. MENYELESAIKAN ANTREAN
  // =====================================================

  Future<void> _completeQueue(String antreanId) async {
    if (_isProcessing) return;

    final confirmed = await _confirmAction(
      title: 'Selesaikan antrean?',
      message: 'Apakah mahasiswa sudah selesai mendapatkan pelayanan?',
      confirmText: 'Selesaikan',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _queueService.completeQueue(antreanId: antreanId);

      _showMessage('Antrean berhasil diselesaikan.');
    } catch (error) {
      _showMessage('Gagal menyelesaikan antrean: ${_errorMessage(error)}');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // =====================================================
  // 3. MELEWATI ANTREAN
  // =====================================================

  Future<void> _skipQueue(String antreanId) async {
    if (_isProcessing) return;

    final confirmed = await _confirmAction(
      title: 'Lewati antrean?',
      message: 'Apakah Anda yakin ingin melewati mahasiswa ini?',
      confirmText: 'Lewati',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _queueService.skipQueue(antreanId: antreanId);

      _showMessage('Antrean berhasil dilewati.');
    } catch (error) {
      _showMessage('Gagal melewati antrean: ${_errorMessage(error)}');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // =====================================================
  // 4. MENGUBAH STATUS LAYANAN
  // =====================================================

  Future<void> _changeServiceStatus({
    required String layananId,
    required bool isOpen,
  }) async {
    if (_isProcessing) return;

    final confirmed = await _confirmAction(
      title: isOpen ? 'Buka layanan?' : 'Tutup layanan?',

      message: isOpen
          ? 'Mahasiswa dapat mengambil nomor antrean pada layanan ini.'
          : 'Mahasiswa tidak dapat mengambil nomor antrean baru.',

      confirmText: isOpen ? 'Buka' : 'Tutup',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _queueService.setServiceOpen(layananId: layananId, isOpen: isOpen);

      _showMessage(
        isOpen ? 'Layanan berhasil dibuka.' : 'Layanan berhasil ditutup.',
      );
    } catch (error) {
      _showMessage('Gagal mengubah status layanan: ${_errorMessage(error)}');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // =====================================================
  // 4B. MENGATUR LOKASI, JAM, DAN ESTIMASI LAYANAN
  // =====================================================

  Future<void> _editServiceSettings({
    required ServiceModel service,
    required String layananId,
  }) async {
    if (_isProcessing) return;

    final result = await showDialog<_ServiceSettingsResult>(
      context: context,
      builder: (dialogContext) => _ServiceSettingsDialog(service: service),
    );

    if (result == null || !mounted) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _queueService.updateServiceSettings(
        layananId: layananId,
        lokasi: result.lokasi,
        jamBuka: result.jamBuka,
        jamTutup: result.jamTutup,
        estimasiMenit: result.estimasiMenit,
      );

      _showMessage('Pengaturan layanan berhasil disimpan.');
    } catch (error) {
      _showMessage('Gagal menyimpan pengaturan: ${_errorMessage(error)}');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  // =====================================================
  // 5. LOGOUT
  // =====================================================

  Future<void> _logout(AuthProvider auth) async {
    if (_isLoggingOut) return;

    final confirmed = await _confirmAction(
      title: 'Keluar dari aplikasi?',
      message: 'Anda akan keluar dari akun petugas.',
      confirmText: 'Keluar',
    );

    if (!confirmed || !mounted) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await auth.signOut();
    } catch (error) {
      _showMessage('Gagal logout: ${_errorMessage(error)}');

      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  // =====================================================
  // 6. BUILD UTAMA
  // =====================================================

  /// Membuat ulang stream setelah gagal (misalnya index belum siap).
  void _retryStreams() {
    setState(() {
      _streamLayananId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final profile = auth.userProfile;

    // Memeriksa proses autentikasi.
    if (auth.isLoading) {
      return const Scaffold(body: SafeArea(child: LoadingView()));
    }

    // Memeriksa profil dan role petugas.
    if (profile == null ||
        profile.role != 'petugas' ||
        profile.layananIds.isEmpty) {
      return Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            children: [
              _buildHeader(auth: auth, nama: profile?.nama ?? ''),
              const SizedBox(height: 14),
              const SectionCard(
                title: 'Unit layanan belum diatur',
                child: MessageView(
                  text:
                      'Akun ini belum terhubung ke loket. Minta admin mengisi '
                      'field layananIds pada dokumen users akun petugas ini.',
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Daftar loket petugas, lalu tentukan loket yang sedang aktif.
    final layananIds = profile.layananIds;
    final layananId = layananIds.contains(_selectedLayananId)
        ? _selectedLayananId!
        : layananIds.first;

    // Menyiapkan stream berdasarkan unit petugas.
    _prepareStreams(layananId);

    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<ServiceModel?>(
          stream: _serviceStream,
          builder: (context, snapshot) {
            final header = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(auth: auth, nama: profile.nama),
                if (layananIds.length > 1)
                  _buildServiceSelector(ids: layananIds, selected: layananId),
              ],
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
                  const SizedBox(height: 14),
                  _buildError(
                    snapshot.hasError
                        ? 'Data loket gagal dimuat.'
                        : 'Data loket $layananId tidak ditemukan di Firestore.',
                  ),
                ],
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              children: [
                header,
                const SizedBox(height: 14),
                _buildCurrentQueue(service: service, layananId: layananId),
                const SizedBox(height: 14),
                _buildWaitingSection(layananId),
                const SizedBox(height: 14),
                _buildSettingsCard(service: service, layananId: layananId),
              ],
            );
          },
        ),
      ),
    );
  }

  // =====================================================
  // PEMILIH LOKET (petugas multi-layanan)
  // =====================================================

  Widget _buildServiceSelector({
    required List<String> ids,
    required String selected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final id in ids)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('Loket $id'),
                  selected: id == selected,
                  onSelected: _isProcessing
                      ? null
                      : (_) {
                          setState(() {
                            _selectedLayananId = id;
                          });
                        },
                ),
              ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // 7. HEADER PIL
  // =====================================================

  Widget _buildHeader({required AuthProvider auth, required String nama}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 6),
            child: CqBrand(),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.skyTint,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'Petugas',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (_isLoggingOut)
            const SizedBox(
              width: 42,
              height: 42,
              child: Padding(
                padding: EdgeInsets.all(11),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.teal,
                ),
              ),
            )
          else
            CqRoundButton(
              icon: Icons.logout_rounded,
              tooltip: nama.isEmpty ? 'Keluar' : 'Keluar dari akun $nama',
              onPressed: () => _logout(auth),
            ),
        ],
      ),
    );
  }

  // =====================================================
  // 8. HERO: NOMOR YANG SEDANG DILAYANI
  // =====================================================

  Widget _buildCurrentQueue({
    required ServiceModel service,
    required String layananId,
  }) {
    return StreamBuilder<QueueModel?>(
      stream: _currentQueueStream,
      builder: (context, snapshot) {
        final loading =
            snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final queue = snapshot.data;

        return HeroCard(
          children: [
            Row(
              children: [
                Flexible(
                  child: HeroBadge(
                    text: service.isOpen
                        ? 'Loket $layananId menerima antrean'
                        : 'Loket $layananId sedang tutup',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              service.nama,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              service.lokasi.isEmpty ? 'Lokasi belum diisi' : service.lokasi,
              style: const TextStyle(fontSize: 13, color: AppColors.onHero),
            ),
            const SizedBox(height: 18),
            Container(height: 1, color: const Color(0x33FFFFFF)),
            const SizedBox(height: 16),
            if (loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              )
            else if (snapshot.hasError)
              _buildHeroNote(
                'Nomor yang sedang dilayani gagal dimuat. '
                '${UiText.error(snapshot.error!)}',
              )
            else if (queue == null)
              _buildHeroNote(
                'Belum ada nomor yang dipanggil. Tekan "Panggil nomor '
                'berikutnya" di bawah untuk mulai melayani.',
              )
            else
              ..._buildServingContent(queue),
          ],
        );
      },
    );
  }

  Widget _buildHeroNote(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        height: 1.45,
        color: AppColors.onHero,
      ),
    );
  }

  List<Widget> _buildServingContent(QueueModel queue) {
    final calledAt = queue.calledAt == null
        ? 'baru saja'
        : 'pukul ${UiText.jam(queue.calledAt!)}';

    return [
      const Text(
        'Sedang dilayani',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.onHero,
        ),
      ),
      Text(
        queue.nomor,
        style: const TextStyle(
          fontSize: 64,
          fontWeight: FontWeight.w800,
          height: 1.05,
          letterSpacing: -1,
          color: AppColors.yellow,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        queue.keperluan.isEmpty ? 'Keperluan tidak diisi' : queue.keperluan,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Dipanggil $calledAt',
        style: const TextStyle(fontSize: 13, color: AppColors.onHero),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          HeroPillButton(
            label: 'Selesai dilayani',
            onPressed: _isProcessing ? null : () => _completeQueue(queue.id),
          ),
          const SizedBox(width: 10),
          HeroPillButton(
            label: 'Lewati',
            outlined: true,
            onPressed: _isProcessing ? null : () => _skipQueue(queue.id),
          ),
        ],
      ),
      if (_isProcessing) ...[
        const SizedBox(height: 14),
        const LinearProgressIndicator(
          color: AppColors.yellow,
          backgroundColor: Color(0x33FFFFFF),
        ),
      ],
    ];
  }

  // =====================================================
  // 9. TOMBOL PANGGIL + DAFTAR MENUNGGU
  // =====================================================

  Widget _buildWaitingSection(String layananId) {
    return StreamBuilder<List<QueueModel>>(
      stream: _waitingQueueStream,
      builder: (context, snapshot) {
        final loading =
            snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;
        final queues = snapshot.data ?? const <QueueModel>[];

        Widget list;
        if (loading) {
          list = const LoadingView();
        } else if (snapshot.hasError) {
          list = Column(
            children: [
              const MessageView(
                text:
                    'Daftar antrean gagal dimuat. Biasanya karena index '
                    'Firestore belum dibuat atau masih diproses.',
              ),
              TextButton(
                onPressed: _retryStreams,
                child: const Text('Muat ulang'),
              ),
            ],
          );
        } else if (queues.isEmpty) {
          list = const MessageView(
            text: 'Belum ada mahasiswa yang menunggu di loket ini.',
          );
        } else {
          list = Column(
            children: [
              for (var i = 0; i < queues.length; i++)
                _buildWaitingRow(
                  queue: queues[i],
                  isNext: i == 0,
                  showDivider: i != queues.length - 1,
                ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _isProcessing || queues.isEmpty
                  ? null
                  : () => _callNext(layananId),
              icon: const Icon(Icons.campaign_rounded),
              label: Text(
                _isProcessing
                    ? 'Memproses...'
                    : queues.isEmpty
                    ? 'Tidak ada yang menunggu'
                    : 'Panggil nomor berikutnya',
              ),
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: 'Menunggu',
              titleTrailing: queues.isEmpty
                  ? null
                  : Text(
                      '${queues.length} orang',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.tealDark,
                      ),
                    ),
              child: list,
            ),
          ],
        );
      },
    );
  }

  Widget _buildWaitingRow({
    required QueueModel queue,
    required bool isNext,
    required bool showDivider,
  }) {
    return DividedRow(
      showDivider: showDivider,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 68,
            child: Text(
              queue.nomor,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isNext ? AppColors.navy : AppColors.textBody,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  queue.keperluan.isEmpty
                      ? 'Keperluan tidak diisi'
                      : queue.keperluan,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ambil nomor pukul ${UiText.jam(queue.createdAt)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (isNext)
            const Padding(
              padding: EdgeInsets.only(left: 8, top: 2),
              child: Text(
                'Berikutnya',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.tealDark,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =====================================================
  // 10. PENGATURAN LOKET
  // =====================================================

  Widget _buildSettingsCard({
    required ServiceModel service,
    required String layananId,
  }) {
    final jam = service.jamBuka.isEmpty || service.jamTutup.isEmpty
        ? 'Belum diisi'
        : '${service.jamBuka} sampai ${service.jamTutup}';

    return SectionCard(
      title: 'Pengaturan loket',
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DividedRow(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Terima antrean baru',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        service.isOpen
                            ? 'Mahasiswa bisa mengambil nomor.'
                            : 'Mahasiswa tidak bisa mengambil nomor.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: service.isOpen,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.teal,
                  onChanged: _isProcessing
                      ? null
                      : (value) => _changeServiceStatus(
                          layananId: layananId,
                          isOpen: value,
                        ),
                ),
              ],
            ),
          ),
          _buildInfoRow('Kode loket', layananId),
          _buildInfoRow(
            'Lokasi',
            service.lokasi.isEmpty ? 'Belum diisi' : service.lokasi,
          ),
          _buildInfoRow('Jam layanan', jam),
          _buildInfoRow(
            'Estimasi per orang',
            service.estimasiMenit > 0
                ? '${service.estimasiMenit} menit'
                : 'Belum diisi',
            showDivider: false,
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.tealDark,
              side: const BorderSide(color: AppColors.field),
            ),
            onPressed: _isProcessing
                ? null
                : () => _editServiceSettings(
                    service: service,
                    layananId: layananId,
                  ),
            child: const Text('Ubah lokasi, jam, dan estimasi'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool showDivider = true}) {
    return DividedRow(
      showDivider: showDivider,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // 11. TAMPILAN ERROR
  // =====================================================

  Widget _buildError(String message) {
    return SectionCard(
      title: 'Terjadi kendala',
      child: Column(
        children: [
          MessageView(text: message),
          TextButton(onPressed: _retryStreams, child: const Text('Muat ulang')),
        ],
      ),
    );
  }
}

// =====================================================
// DIALOG PENGATURAN LAYANAN
// =====================================================

class _ServiceSettingsResult {
  final String lokasi;
  final String jamBuka;
  final String jamTutup;
  final int estimasiMenit;

  const _ServiceSettingsResult({
    required this.lokasi,
    required this.jamBuka,
    required this.jamTutup,
    required this.estimasiMenit,
  });
}

class _ServiceSettingsDialog extends StatefulWidget {
  final ServiceModel service;

  const _ServiceSettingsDialog({required this.service});

  @override
  State<_ServiceSettingsDialog> createState() => _ServiceSettingsDialogState();
}

class _ServiceSettingsDialogState extends State<_ServiceSettingsDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _lokasiController = TextEditingController(
    text: widget.service.lokasi,
  );

  late final TextEditingController _jamBukaController = TextEditingController(
    text: widget.service.jamBuka,
  );

  late final TextEditingController _jamTutupController = TextEditingController(
    text: widget.service.jamTutup,
  );

  late final TextEditingController _estimasiController = TextEditingController(
    text: widget.service.estimasiMenit > 0
        ? widget.service.estimasiMenit.toString()
        : '',
  );

  String? _formError;

  @override
  void dispose() {
    _lokasiController.dispose();
    _jamBukaController.dispose();
    _jamTutupController.dispose();
    _estimasiController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final estimasi = int.parse(_estimasiController.text.trim());

    // Pemeriksaan gabungan (jam tutup harus setelah jam buka).
    final error = QueueService.validateServiceSettings(
      lokasi: _lokasiController.text,
      jamBuka: _jamBukaController.text,
      jamTutup: _jamTutupController.text,
      estimasiMenit: estimasi,
    );

    if (error != null) {
      setState(() {
        _formError = error;
      });
      return;
    }

    Navigator.of(context).pop(
      _ServiceSettingsResult(
        lokasi: _lokasiController.text.trim(),
        jamBuka: _jamBukaController.text.trim(),
        jamTutup: _jamTutupController.text.trim(),
        estimasiMenit: estimasi,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Atur Layanan'),

      content: SingleChildScrollView(
        child: Form(
          key: _formKey,

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              TextFormField(
                controller: _lokasiController,

                decoration: const InputDecoration(
                  labelText: 'Lokasi loket',
                  border: OutlineInputBorder(),
                ),

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Lokasi wajib diisi.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _jamBukaController,

                keyboardType: TextInputType.datetime,

                decoration: const InputDecoration(
                  labelText: 'Jam buka (HH:mm)',
                  hintText: '07:30',
                  border: OutlineInputBorder(),
                ),

                validator: (value) {
                  if (!QueueService.isValidTime(value ?? '')) {
                    return 'Format jam HH:mm.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _jamTutupController,

                keyboardType: TextInputType.datetime,

                decoration: const InputDecoration(
                  labelText: 'Jam tutup (HH:mm)',
                  hintText: '15:00',
                  border: OutlineInputBorder(),
                ),

                validator: (value) {
                  if (!QueueService.isValidTime(value ?? '')) {
                    return 'Format jam HH:mm.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: _estimasiController,

                keyboardType: TextInputType.number,

                decoration: const InputDecoration(
                  labelText: 'Estimasi menit per orang',
                  border: OutlineInputBorder(),
                ),

                validator: (value) {
                  final number = int.tryParse((value ?? '').trim());

                  if (number == null || number < 1 || number > 180) {
                    return 'Isi angka 1 sampai 180.';
                  }
                  return null;
                },
              ),

              if (_formError != null) ...[
                const SizedBox(height: 12),

                Text(
                  _formError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),

        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}