# CampusQueue

Aplikasi mobile Flutter untuk antrean layanan administrasi kampus Universitas Sebelas Maret (UNS). Proyek UAS mata kuliah Pemrograman Perangkat Bergerak.

Mahasiswa mengambil nomor antrean dari smartphone, memantau posisinya secara realtime, dan petugas unit layanan mengelola antrean lewat dashboard khusus.

## Fitur utama

1. Autentikasi dan role (mahasiswa / petugas).
2. Daftar layanan dan pengambilan nomor antrean.
3. Pemantauan antrean realtime (Firestore Stream).
4. Panel petugas: panggil, lewati, selesaikan, buka/tutup layanan.
5. Pembatalan tiket dan riwayat antrean.

## Teknologi

| Komponen | Pilihan |
|---|---|
| Framework | Flutter (Dart) |
| Database | Cloud Firestore |
| Autentikasi | Firebase Authentication (email dan password) |
| State dan routing | Provider, GoRouter |

## Struktur folder

```text
lib/
├── main.dart                 # Firebase init, AuthProvider, AppRouter
├── core/
│   ├── constants/            # nama koleksi dan status antrean
│   ├── theme/                # AppColors, AppTheme (palet dan gaya komponen)
│   └── utils/                # tanggal, posisi antrean, jam operasional, teks UI, seed data
├── models/                   # UserModel, ServiceModel, QueueModel, DailyCounter
├── services/                 # AuthService, FirestoreService, QueueService
├── providers/                # AuthProvider
├── routes/                   # AppRouter (redirect berdasarkan role)
├── widgets/                  # header, kartu hero, kartu berjudul, menu samping, counter realtime
└── screens/
    ├── auth/                 # login (dengan lupa password) dan registrasi mahasiswa
    ├── mahasiswa/            # beranda, daftar loket, pilih keperluan, tiket realtime, riwayat
    └── petugas/              # dashboard loket: panggil, selesai, lewati, buka/tutup, atur layanan
```

Detail arsitektur, kontrak integrasi, dan rancangan Firestore ada di [docs/arsitektur.md](docs/arsitektur.md).

## Setup Firebase

1. Buat project di [Firebase Console](https://console.firebase.google.com).
2. Aktifkan **Authentication** dengan provider *Email/Password*.
3. Buat database **Cloud Firestore**.
4. Hubungkan Flutter dengan FlutterFire CLI:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
5. File berikut dibuat lokal dan **tidak boleh di-commit** (sudah ada di `.gitignore`):
   - `lib/firebase_options.dart`
   - `android/app/google-services.json`
   - `ios/Runner/GoogleService-Info.plist`
6. Buat akun petugas secara manual (tidak ada registrasi publik untuk petugas):
   - Authentication > Add user (email dan password).
   - Firestore > `users/{uid}` dengan field `nama`, `nim` (`-`), `role` = `petugas`, `layananId` (contoh `A`).
7. Isi `lib/core/utils/seed_data.dart` dengan data aktual (lokasi, jam, estimasi), lalu jalankan sekali:
   ```bash
   flutter run --dart-define=SEED=true
   ```
   Seed hanya berjalan di mode debug, tidak menimpa dokumen yang sudah ada, dan harus dilakukan sebelum Rules di-deploy.
8. Deploy Security Rules dan index sesuai [docs/pengujian.md](docs/pengujian.md) bagian C.

## Menjalankan aplikasi

```bash
flutter pub get
dart format lib/
flutter analyze
flutter test
flutter run
```

## Tampilan aplikasi

| Login | Beranda mahasiswa | Pilih keperluan |
|---|---|---|
| ![Login](docs/screenshots/login.png) | ![Beranda](docs/screenshots/beranda.png) | ![Pilih keperluan](docs/screenshots/keperluan.png) |

| Tiket realtime | Riwayat | Dashboard petugas |
|---|---|---|
| ![Tiket](docs/screenshots/tiket.png) | ![Riwayat](docs/screenshots/riwayat.png) | ![Petugas](docs/screenshots/petugas.png) |

## Pengujian

Skenario fungsional dan pengujian Security Rules ada di [docs/pengujian.md](docs/pengujian.md). Unit test dijalankan dengan `flutter test`.

## Aturan antrean

- Nomor memakai kode layanan dan 3 digit (A001, K001, ...).
- Counter terpisah per layanan dan per tanggal (`layanan/{id}/harian/{yyyy-MM-dd}`).
- Satu mahasiswa hanya punya satu tiket aktif per layanan per hari.
- Status: `menunggu` → `dipanggil` → `selesai` / `dilewati`; mahasiswa dapat `batal` saat masih `menunggu`.
- Nomor hanya bisa diambil saat loket dibuka petugas dan berada di dalam jam layanan (`jamBuka` sampai `jamTutup`).
- Tiket dari hari sebelumnya yang belum dipanggil ditampilkan sebagai kedaluwarsa.

## Batasan sistem

- Notifikasi bersifat lokal (Android dan iOS): muncul selama aplikasi masih berjalan, termasuk di latar belakang. Jika aplikasi ditutup paksa, notifikasi tidak muncul karena belum memakai Firebase Cloud Messaging.
- Tanpa verifikasi lokasi, email, dan keunikan NIM saat registrasi.
- Akun petugas dan daftar keperluan loket dibuat lewat Firebase Console.
- Pengecekan satu tiket aktif per layanan dilakukan di aplikasi, bukan di Security Rules.
- Posisi antrean adalah perkiraan: tiket yang dibatalkan atau dilewati tetap terhitung.

## Tim

| Anggota | NIM | Fokus |
|---|---|---|
| Khoirul Bagus Wicaksono | K3524077 | Frontend dan produk (sisi mahasiswa) |
| Muhammad Haikal Rizaldi | K3524029 | Backend, fondasi sistem, sisi petugas |
| Maulana Albar Cassano | K3524057 | Pendataan unit layanan |
| Muhammad Rafly Caesario | K3524079 | Skenario pengujian dan dokumentasi progres |

## Status pengembangan

Bagian ini diperbarui sesuai hasil pengujian nyata. Fitur baru dinyatakan selesai hanya setelah diuji di perangkat atau emulator dan hasilnya tercatat di [docs/pengujian.md](docs/pengujian.md).

| Fitur | Kode | Diuji |
|---|---|---|
| Registrasi, login, lupa password, role | Selesai | Lihat docs/pengujian.md |
| Daftar loket dan ambil nomor (transaction) | Selesai | Lihat docs/pengujian.md |
| Tiket realtime, posisi antrean, pembatalan | Selesai | Lihat docs/pengujian.md |
| Riwayat antrean | Selesai | Lihat docs/pengujian.md |
| Dashboard petugas: panggil, selesai, lewati, buka/tutup, atur layanan | Selesai | Lihat docs/pengujian.md |
| Security Rules dan index Firestore | Selesai | Lihat docs/pengujian.md bagian C |
| Notifikasi lokal: hampir giliran, dipanggil, dilewati | Selesai | Lihat docs/pengujian.md |
