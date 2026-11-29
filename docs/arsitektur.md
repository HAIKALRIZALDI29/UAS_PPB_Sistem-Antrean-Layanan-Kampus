# Arsitektur CampusQueue

## Alur komponen

```text
main.dart
   -> Firebase.initializeApp
   -> AuthProvider (status login + profil + role)
   -> AppRouter (GoRouter, redirect berdasarkan role)
   -> Screens (auth / mahasiswa / petugas)
   -> Services (AuthService, FirestoreService, QueueService)
   -> Models (UserModel, ServiceModel, QueueModel)
   -> Firebase Authentication / Cloud Firestore
```

## Kontrak rute (Anggota A dan B)

| Rute | Builder di `AppRouter` | Parameter |
|---|---|---|
| `/login` | `loginBuilder` | - |
| `/register` | `registerBuilder` | - |
| `/mahasiswa` | `mahasiswaHomeBuilder` | - |
| `/mahasiswa/layanan` | `serviceListBuilder` | - |
| `/mahasiswa/layanan/:layananId` | `serviceDetailBuilder` | `layananId` |
| `/mahasiswa/tiket/:antreanId` | `ticketBuilder` | `antreanId` |
| `/mahasiswa/monitoring/:antreanId` | `monitoringBuilder` | `antreanId` |
| `/mahasiswa/riwayat` | `historyBuilder` | - |
| `/petugas` | `petugasDashboardBuilder` | - |

Builder bertipe `Widget Function(BuildContext, GoRouterState)`. Parameter dibaca dengan `state.pathParameters['antreanId']`.

## Kontrak service untuk Anggota A

| Kebutuhan UI | Method | Catatan |
|---|---|---|
| Daftar layanan realtime | `FirestoreService.watchServices()` | |
| Satu layanan | `FirestoreService.watchServiceById(id)` | |
| Ambil nomor | `QueueService.takeTicket(layananId, uid, keperluan)` | Mengembalikan `antreanId`. Melempar `StateError` (pesan Bahasa Indonesia) jika layanan tutup, keperluan tidak valid, atau tiket aktif sudah ada. |
| Pantau tiket | `FirestoreService.watchTicket(antreanId)` | |
| Nomor yang sedang dilayani | `FirestoreService.watchDailyCounter(layananId, tanggal)` | Mengembalikan `DailyCounter` (`lastNumber`, `currentNumber`). |
| Antrean di depan dan estimasi | `QueueProgress.aheadCount(...)`, `QueueProgress.estimatedMinutes(...)` | Perkiraan dari counter harian (`lib/core/utils/queue_utils.dart`). |
| Batalkan tiket | `QueueService.cancelQueue(antreanId, uid)` | Hanya status `menunggu`. |
| Riwayat | `FirestoreService.watchQueueHistory(uid)` | |

Contoh pemakaian yang benar untuk semua method di atas ada di `lib/screens/temp/temp_flow_screens.dart`.

### Posisi antrean untuk monitoring

Security Rules membatasi mahasiswa hanya membaca tiketnya sendiri (data mahasiswa lain tidak boleh terbaca). Karena itu "jumlah antrean di depan" dihitung dari counter harian, bukan dari query semua tiket:

```text
sisa di depan = (angka dari nomor tiket) - currentNumber - 1
```

`currentNumber` dibaca dari `layanan/{id}/harian/{yyyy-MM-dd}`. Angka ini perkiraan: tiket yang dibatalkan atau dilewati belum dikurangi. Perlu disepakati bersama Anggota A.

## Rancangan Firestore

- `users/{uid}`: `nama`, `nim`, `role`, `layananId` (khusus petugas).
- `layanan/{layananId}`: `nama`, `lokasi`, `isOpen`, `jamBuka`, `jamTutup`, `estimasiMenit`, `keperluan` (List<String>).
- `layanan/{layananId}/harian/{yyyy-MM-dd}`: `lastNumber`, `currentNumber`.
- `antrean/{antreanId}`: `layananId`, `uid`, `nomor`, `tanggal`, `status`, `keperluan` (String), `createdAt`, `calledAt`, `finishedAt`.

## Pengaturan layanan oleh petugas

`QueueService.updateServiceSettings(...)` mengubah `lokasi`, `jamBuka`, `jamTutup`, dan `estimasiMenit` dengan validasi (format `HH:mm`, jam tutup setelah jam buka, estimasi 1 sampai 180 menit). Rules hanya mengizinkan petugas unit yang bersangkutan mengubah field tersebut dan `isOpen`.

## Composite index

Definisi index ada di `firestore.indexes.json` (deploy dengan `firebase deploy --only firestore`). Alternatifnya, Firestore menampilkan tautan pembuatan index di pesan error saat query pertama dijalankan. Index yang dibutuhkan:

| Koleksi | Field |
|---|---|
| `antrean` | `layananId` (asc), `tanggal` (asc), `status` (asc), `createdAt` (asc) |
| `antrean` | `uid` (asc), `createdAt` (desc) |

## Keterbatasan yang diketahui

- Pengecekan "satu tiket aktif per layanan per hari" dilakukan dengan query sebelum transaction (Firestore Flutter SDK tidak mendukung query di dalam transaction). Klik ganda yang sangat cepat secara teori bisa lolos. UI harus menonaktifkan tombol saat proses berjalan.
- `callNext` memeriksa tiket berstatus `dipanggil` di luar transaction. Aman selama satu unit dikelola satu petugas.
- Mahasiswa yang memodifikasi klien dapat menaikkan `lastNumber` tanpa membuat tiket (nomor terlewat). Tidak mengganggu data mahasiswa lain.
- Status pengujian Security Rules dicatat di `docs/pengujian.md` bagian B.
