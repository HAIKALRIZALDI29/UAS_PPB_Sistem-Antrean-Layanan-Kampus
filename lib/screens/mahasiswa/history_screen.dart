import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/ui_text.dart';
import '../../models/queue_model.dart';
import '../../models/service_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/cq_widgets.dart';

/// Riwayat semua tiket mahasiswa, dikelompokkan per tanggal.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(current: '/mahasiswa/riwayat'),
      body: SafeArea(
        child: StreamBuilder<List<ServiceModel>>(
          stream: _servicesStream,
          builder: (context, serviceSnapshot) {
            final names = {
              for (final s in serviceSnapshot.data ?? const <ServiceModel>[])
                s.id: UiText.namaPendek(s.nama),
            };

            return StreamBuilder<List<QueueModel>>(
              stream: _historyStream,
              builder: (context, snapshot) {
                final children = <Widget>[
                  const CqHeader(title: 'Riwayat antrean', backTo: '/mahasiswa'),
                  const SizedBox(height: 14),
                ];

                if (_historyStream == null ||
                    (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData)) {
                  children.add(const LoadingView());
                } else if (snapshot.hasError) {
                  children.add(
                    MessageView(
                      text: 'Riwayat gagal dimuat. '
                          '${UiText.error(snapshot.error!)}',
                    ),
                  );
                } else {
                  final items = snapshot.data ?? const <QueueModel>[];
                  if (items.isEmpty) {
                    children.add(
                      SectionCard(
                        title: 'Belum ada riwayat',
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Tiket yang pernah kamu ambil akan tercatat di sini.',
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.55,
                                color: AppColors.textBody,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: () =>
                                  context.go('/mahasiswa/layanan'),
                              child: const Text('Ambil antrean'),
                            ),
                          ],
                        ),
                      ),
                    );
                  } else {
                    // Kelompokkan per tanggal (data sudah urut terbaru dulu).
                    final groups = <String, List<QueueModel>>{};
                    for (final item in items) {
                      groups.putIfAbsent(item.tanggal, () => []).add(item);
                    }
                    for (final entry in groups.entries) {
                      children.add(
                        SectionCard(
                          title: UiText.tanggal(entry.key),
                          child: Column(
                            children: [
                              for (var i = 0; i < entry.value.length; i++)
                                _HistoryRow(
                                  item: entry.value[i],
                                  layanan: names[entry.value[i].layananId] ??
                                      entry.value[i].layananId,
                                  showDivider: i < entry.value.length - 1,
                                ),
                            ],
                          ),
                        ),
                      );
                      children.add(const SizedBox(height: 14));
                    }
                  }
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  children: children,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final QueueModel item;
  final String layanan;
  final bool showDivider;

  const _HistoryRow({
    required this.item,
    required this.layanan,
    required this.showDivider,
  });

  @override
  Widget build(BuildContext context) {
    final expired = UiText.isExpired(item);
    final aktif = !expired &&
        (item.status == QueueStatus.menunggu ||
            item.status == QueueStatus.dipanggil);

    final statusColor = switch (item.status) {
      _ when expired => AppColors.textFaint,
      QueueStatus.selesai => AppColors.success,
      QueueStatus.dilewati || QueueStatus.batal => AppColors.textFaint,
      _ => AppColors.tealDark,
    };

    final keperluan = item.keperluan.isEmpty ? '' : ', ${item.keperluan}';

    return DividedRow(
      showDivider: showDivider,
      onTap: aktif ? () => context.go('/mahasiswa/tiket/${item.id}') : null,
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(
              item.nomor,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: aktif ? AppColors.navy : AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$layanan$keperluan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Pukul ${UiText.jam(item.createdAt)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            UiText.statusOf(item),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
}
