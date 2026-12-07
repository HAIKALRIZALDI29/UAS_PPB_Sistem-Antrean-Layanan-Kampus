import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/utils/seed_data.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'routes/app_router.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/mahasiswa/history_screen.dart';
import 'screens/mahasiswa/home_screen.dart';
import 'screens/mahasiswa/service_detail_screen.dart';
import 'screens/mahasiswa/service_list_screen.dart';
import 'screens/mahasiswa/ticket_screen.dart';
import 'screens/petugas/petugas_dashboard_screen.dart';
import 'services/notification_service.dart';
import 'services/queue_alert_watcher.dart';

// =====================================================
// 1. ENTRY POINT
// =====================================================
// Alur: Firebase init -> AuthProvider -> AppRouter -> Screens
// AuthProvider dibuat SETELAH Firebase siap, karena AuthService
// memakai FirebaseAuth.instance.

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    runApp(FirebaseErrorApp(error: error));
    return;
  }

  // Mengisi data awal layanan. Hanya berjalan di mode debug dan hanya jika
  // diminta secara eksplisit:
  //   flutter run --dart-define=SEED=true
  // Jalankan SEBELUM firestore.rules di-deploy (rules menolak penulisan
  // koleksi layanan dari aplikasi). Dokumen yang sudah ada tidak ditimpa.
  const shouldSeed = bool.fromEnvironment('SEED');

  if (kDebugMode && shouldSeed) {
    try {
      await SeedData.seedServices();
      debugPrint('Seed layanan selesai.');
    } catch (error) {
      debugPrint('Seed layanan gagal: $error');
    }
  }

  // Notifikasi lokal (Android dan iOS). Gagal disiapkan tidak menghentikan
  // aplikasi; hanya notifikasinya yang tidak muncul.
  await NotificationService.instance.init();

  runApp(const CampusQueueApp());
}

// =====================================================
// 2. ROOT APLIKASI
// =====================================================

class CampusQueueApp extends StatefulWidget {
  const CampusQueueApp({super.key});

  @override
  State<CampusQueueApp> createState() => _CampusQueueAppState();
}

class _CampusQueueAppState extends State<CampusQueueApp> {
  late final AuthProvider _authProvider;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();

    _authProvider = AuthProvider();

    // Halaman mahasiswa (Anggota A) dan dashboard petugas (Anggota B).
    _appRouter = AppRouter(
      authProvider: _authProvider,
      loginBuilder: (context, state) => const LoginScreen(),
      registerBuilder: (context, state) => const RegisterScreen(),
      mahasiswaHomeBuilder: (context, state) => const HomeScreen(),
      serviceListBuilder: (context, state) => const ServiceListScreen(),
      serviceDetailBuilder: (context, state) =>
          ServiceDetailScreen(layananId: state.pathParameters['layananId']!),
      ticketBuilder: (context, state) =>
          TicketScreen(antreanId: state.pathParameters['antreanId']!),
      // Monitoring memakai halaman tiket yang sudah realtime.
      monitoringBuilder: (context, state) =>
          TicketScreen(antreanId: state.pathParameters['antreanId']!),
      historyBuilder: (context, state) => const HistoryScreen(),
      petugasDashboardBuilder: (context, state) =>
          const PetugasDashboardScreen(),
    );

    // Mengetuk notifikasi membuka halaman tiket terkait.
    NotificationService.instance.onOpenTicket = (antreanId) {
      _appRouter.router.go('/mahasiswa/tiket/$antreanId');
    };

    // Pemantau notifikasi hanya aktif untuk akun mahasiswa.
    _authProvider.addListener(_syncQueueAlerts);
    _syncQueueAlerts();
  }

  void _syncQueueAlerts() {
    final profile = _authProvider.userProfile;

    if (profile != null && profile.role == 'mahasiswa') {
      QueueAlertWatcher.instance.start(profile.uid);
    } else {
      QueueAlertWatcher.instance.stop();
    }
  }

  @override
  void dispose() {
    _authProvider.removeListener(_syncQueueAlerts);
    QueueAlertWatcher.instance.stop();
    NotificationService.instance.onOpenTicket = null;
    _appRouter.dispose();
    _authProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>.value(
      value: _authProvider,
      child: MaterialApp.router(
        title: 'CampusQueue',
        debugShowCheckedModeBanner: false,
        routerConfig: _appRouter.router,

        // Tema aplikasi dari lib/core/theme/app_theme.dart (Anggota A).
        theme: AppTheme.light,
      ),
    );
  }
}

// =====================================================
// 3. LAYAR ERROR INISIALISASI FIREBASE
// =====================================================

class FirebaseErrorApp extends StatelessWidget {
  final Object error;

  const FirebaseErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Firebase gagal diinisialisasi',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('$error', textAlign: TextAlign.center),
                const SizedBox(height: 8),
                const Text(
                  'Pastikan lib/firebase_options.dart dan '
                  'google-services.json tersedia di komputer ini.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}