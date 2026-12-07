import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/utils/seed_data.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'routes/app_router.dart';
import 'screens/petugas/petugas_dashboard_screen.dart';
import 'screens/temp/temp_auth_screens.dart';
import 'screens/temp/temp_flow_screens.dart';
import 'screens/temp/temp_mahasiswa_screens.dart';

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

    // Builder bertanda "Temp" adalah placeholder sementara.
    // Anggota A mengganti dengan halaman aslinya, contoh:
    //   loginBuilder: (context, state) => const LoginScreen(),
    //   ticketBuilder: (context, state) => TicketScreen(
    //     antreanId: state.pathParameters['antreanId']!,
    //   ),
    _appRouter = AppRouter(
      authProvider: _authProvider,
      loginBuilder: (context, state) => const TempLoginScreen(),
      registerBuilder: (context, state) => const TempRegisterScreen(),
      mahasiswaHomeBuilder: (context, state) => const TempMahasiswaHomeScreen(),
      serviceListBuilder: (context, state) =>
          const TempPlaceholderScreen(title: 'Daftar Layanan'),
      serviceDetailBuilder: (context, state) =>
          TempServiceDetailScreen(layananId: state.pathParameters['layananId']!),
      ticketBuilder: (context, state) =>
          TempTicketScreen(antreanId: state.pathParameters['antreanId']!),
      // Monitoring sementara memakai layar tiket (sudah realtime).
      monitoringBuilder: (context, state) =>
          TempTicketScreen(antreanId: state.pathParameters['antreanId']!),
      historyBuilder: (context, state) => const TempHistoryScreen(),
      petugasDashboardBuilder: (context, state) =>
          const PetugasDashboardScreen(),
    );
  }

  @override
  void dispose() {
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

        // Daftarkan delegate lokalisasi secara eksplisit. Tanpa ini, widget
        // seperti TextField bisa gagal dengan "No MaterialLocalizations found"
        // (terutama di Flutter web). Teks aplikasi tetap Bahasa Indonesia;
        // hanya label bawaan Flutter yang memakai bahasa Inggris.
        locale: const Locale('en', 'US'),
        supportedLocales: const [Locale('en', 'US')],
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],

        // Tema sementara. Digantikan app_theme.dart milik Anggota A.
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087E8B)),
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
        ),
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