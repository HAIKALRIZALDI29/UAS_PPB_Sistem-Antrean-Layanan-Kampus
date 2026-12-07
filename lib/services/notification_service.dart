import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Notifikasi lokal untuk mahasiswa (Android dan iOS).
///
/// Notifikasi dibuat oleh aplikasi sendiri saat data Firestore berubah,
/// bukan push dari server. Karena itu notifikasi hanya muncul selama
/// aplikasi masih berjalan (terbuka atau di latar belakang). Jika aplikasi
/// ditutup paksa, notifikasi tidak muncul. Push dari server membutuhkan
/// Firebase Cloud Messaging dan Cloud Functions (paket Blaze).
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const _channelId = 'antrean_dipanggil';
  static const _channelName = 'Panggilan antrean';
  static const _channelDescription =
      'Pemberitahuan saat nomor antrean hampir atau sudah dipanggil.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  bool _permissionAsked = false;

  /// Dipanggil saat notifikasi diketuk. Isinya ID antrean (payload).
  void Function(String antreanId)? onOpenTicket;

  /// Notifikasi hanya diaktifkan di Android dan iOS.
  bool get isSupported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<void> init() async {
    if (_ready || !isSupported) return;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      // Izin iOS diminta lewat requestPermission(), bukan saat init.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    try {
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          final antreanId = response.payload;
          if (antreanId != null && antreanId.isNotEmpty) {
            onOpenTicket?.call(antreanId);
          }
        },
      );
      _ready = true;
    } catch (error) {
      debugPrint('Notifikasi gagal disiapkan: $error');
    }
  }

  /// Meminta izin notifikasi (Android 13+ dan iOS). Hanya sekali per sesi.
  Future<void> requestPermission() async {
    if (!_ready || _permissionAsked) return;
    _permissionAsked = true;

    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();

      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (error) {
      debugPrint('Izin notifikasi gagal diminta: $error');
    }
  }

  /// Menampilkan notifikasi untuk satu tiket. ID notifikasi diambil dari
  /// ID antrean, jadi notifikasi baru menggantikan notifikasi lama untuk
  /// tiket yang sama (misalnya "hampir giliran" diganti "dipanggil").
  Future<void> showForTicket({
    required String antreanId,
    required String title,
    required String body,
  }) async {
    if (!_ready) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.status,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentSound: true,
      ),
    );

    try {
      await _plugin.show(
        id: antreanId.hashCode & 0x7fffffff,
        title: title,
        body: body,
        notificationDetails: details,
        payload: antreanId,
      );
    } catch (error) {
      debugPrint('Notifikasi gagal ditampilkan: $error');
    }
  }
}
