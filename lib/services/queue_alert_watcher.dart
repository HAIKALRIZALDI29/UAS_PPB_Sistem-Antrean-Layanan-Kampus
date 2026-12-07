import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/queue_alert_rules.dart';
import '../core/utils/queue_utils.dart';
import '../models/daily_counter_model.dart';
import '../models/queue_model.dart';
import 'firestore_service.dart';
import 'notification_service.dart';

/// Memantau tiket mahasiswa hari ini dan mengirim notifikasi lokal saat:
/// - tinggal 2 orang lagi di depan (hampir giliran),
/// - nomor dipanggil petugas,
/// - nomor dilewati petugas.
///
/// Dijalankan dari main.dart selama mahasiswa masuk, dan dihentikan saat
/// keluar atau saat akun petugas yang masuk.
class QueueAlertWatcher {
  QueueAlertWatcher._();

  static final QueueAlertWatcher instance = QueueAlertWatcher._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirestoreService _firestoreService = FirestoreService();

  String? _uid;
  String? _tanggal;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ticketSub;

  /// Status terakhir setiap tiket, untuk mendeteksi perubahan.
  final Map<String, String> _statuses = {};
  final Map<String, QueueModel> _tickets = {};

  /// Langganan counter harian per tiket yang masih menunggu.
  final Map<String, StreamSubscription<DailyCounter>> _counterSubs = {};

  /// Tiket yang sudah mendapat notifikasi "hampir giliran".
  final Set<String> _almostSent = {};

  /// Cache nama layanan agar tidak membaca Firestore berulang.
  final Map<String, String> _serviceNames = {};

  void start(String uid) {
    final today = DateKeyUtils.today();

    if (_uid == uid && _tanggal == today && _ticketSub != null) return;

    stop();
    _uid = uid;
    _tanggal = today;

    unawaited(NotificationService.instance.requestPermission());

    // Query uid + tanggal (keduanya equality) tidak butuh composite index
    // dan lolos Security Rules karena hanya membaca tiket milik sendiri.
    _ticketSub = _db
        .collection(AppCollections.antrean)
        .where('uid', isEqualTo: uid)
        .where('tanggal', isEqualTo: today)
        .snapshots()
        .listen(
          _onTickets,
          onError: (Object error) {
            debugPrint('Pemantau notifikasi gagal: $error');
          },
        );
  }

  void stop() {
    _ticketSub?.cancel();
    _ticketSub = null;

    for (final sub in _counterSubs.values) {
      sub.cancel();
    }

    _counterSubs.clear();
    _statuses.clear();
    _tickets.clear();
    _almostSent.clear();
    _uid = null;
    _tanggal = null;
  }

  void _onTickets(QuerySnapshot<Map<String, dynamic>> snapshot) {
    for (final document in snapshot.docs) {
      final ticket = QueueModel.fromMap(document.id, document.data());
      final previous = _statuses[ticket.id];

      _statuses[ticket.id] = ticket.status;
      _tickets[ticket.id] = ticket;

      final alert = QueueAlertRules.forStatusChange(
        previous: previous,
        current: ticket.status,
      );

      if (alert != null) {
        unawaited(_notify(ticket, alert));
      }

      if (ticket.status == QueueStatus.menunggu) {
        _watchCounter(ticket);
      } else {
        _counterSubs.remove(ticket.id)?.cancel();
      }
    }
  }

  void _watchCounter(QueueModel ticket) {
    if (_counterSubs.containsKey(ticket.id)) return;

    _counterSubs[ticket.id] = _firestoreService
        .watchDailyCounter(layananId: ticket.layananId, tanggal: ticket.tanggal)
        .listen(
          (counter) {
            final latest = _tickets[ticket.id];
            if (latest == null || _almostSent.contains(ticket.id)) return;

            final ahead = QueueProgress.aheadCount(
              nomor: latest.nomor,
              currentNumber: counter.currentNumber,
            );

            final almost = QueueAlertRules.isAlmostTurn(
              status: latest.status,
              aheadCount: ahead,
              currentNumber: counter.currentNumber,
            );

            if (almost) {
              _almostSent.add(ticket.id);
              unawaited(
                _notify(latest, QueueAlert.hampirGiliran, aheadCount: ahead),
              );
            }
          },
          onError: (Object error) {
            debugPrint('Counter notifikasi gagal: $error');
          },
        );
  }

  Future<void> _notify(
    QueueModel ticket,
    QueueAlert alert, {
    int aheadCount = 0,
  }) async {
    final uid = _uid;
    final namaLayanan = await _serviceName(ticket.layananId);

    // Pengguna sudah keluar saat nama layanan sedang dibaca.
    if (uid == null || uid != _uid) return;

    await NotificationService.instance.showForTicket(
      antreanId: ticket.id,
      title: QueueAlertRules.title(alert, ticket.nomor),
      body: QueueAlertRules.body(
        alert,
        namaLayanan: namaLayanan,
        aheadCount: aheadCount,
      ),
    );
  }

  Future<String> _serviceName(String layananId) async {
    final cached = _serviceNames[layananId];
    if (cached != null) return cached;

    try {
      final service = await _firestoreService.getServiceById(layananId);
      final nama = service?.nama ?? 'loket $layananId';
      _serviceNames[layananId] = nama;
      return nama;
    } catch (_) {
      return 'loket $layananId';
    }
  }
}
