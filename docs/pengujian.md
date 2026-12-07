# Panduan Pengujian CampusQueue

Dokumen ini dipakai untuk mencatat hasil pengujian yang nyata. Kolom "Hasil" diisi setelah skenario benar-benar dijalankan.

## A. Pengujian fungsional (aplikasi)

Prasyarat: Firebase terhubung, data layanan tersedia, akun petugas dibuat di Console (`users/{uid}` dengan `role: petugas` dan `layananId`).

| No | Skenario | Langkah singkat | Hasil yang diharapkan | Hasil |
|---|---|---|---|---|
| 1 | Inisialisasi Firebase | `flutter run` | Halaman login tampil, tanpa layar error | |
| 2 | Registrasi mahasiswa | Daftar dengan data baru | Akun di Authentication dan profil di `users/{uid}` (role mahasiswa) | |
| 3 | Login mahasiswa | Login dengan akun mahasiswa | Masuk halaman mahasiswa | |
| 4 | Login petugas | Login dengan akun petugas | Masuk dashboard unit | |
| 5 | Ambil nomor | Mahasiswa pilih layanan, keperluan, Ambil Nomor | Tiket `A001` (kode layanan + 3 digit), counter `lastNumber` = 1 | |
| 6 | Nomor berurutan | Mahasiswa kedua mengambil nomor di layanan yang sama | Tiket `A002` | |
| 7 | Counter terpisah | Ambil nomor di layanan lain | Nomor mulai dari 001 dengan kode layanan itu | |
| 8 | Tiket aktif ganda | Mahasiswa yang sama ambil nomor lagi di layanan yang sama | Ditolak dengan pesan tiket aktif | |
| 9 | Layanan tutup | Petugas tutup layanan, mahasiswa ambil nomor | Ditolak (tombol nonaktif atau pesan layanan tutup) | |
| 10 | Realtime | Dua perangkat: petugas dan mahasiswa | Perubahan petugas muncul di layar mahasiswa tanpa refresh | |
| 11 | Panggil berikutnya | Petugas tekan Panggil | Tiket tertua menjadi `dipanggil`, `currentNumber` naik | |
| 12 | Selesaikan | Tekan Selesai pada antrean aktif | Status `selesai`, masuk riwayat | |
| 13 | Lewati | Panggil lagi lalu tekan Lewati | Status `dilewati` | |
| 14 | Batal | Mahasiswa batalkan tiket `menunggu` | Status `batal` | |
| 15 | Batal setelah dipanggil | Coba batalkan tiket `dipanggil` | Tidak bisa (tombol hilang atau ditolak) | |
| 16 | Riwayat | Buka riwayat | Semua tiket mahasiswa tampil, terbaru di atas | |
| 17 | Atur layanan | Petugas ubah lokasi, jam, estimasi | Nilai tersimpan dan tampil di kartu layanan | |
| 18 | Validasi atur layanan | Isi jam `7.30` atau jam tutup sebelum jam buka | Ditolak dengan pesan kesalahan | |
| 19 | Akses role | Mahasiswa mencoba membuka rute `/petugas` | Dialihkan ke halaman mahasiswa | |
| 20 | Logout | Tekan keluar | Kembali ke halaman login | |
| 21 | Akses bersamaan | Dua mahasiswa menekan Ambil Nomor hampir bersamaan | Nomor berbeda, tidak ada duplikat | |

Skenario data kosong: buka dashboard saat belum ada tiket (harus tampil keterangan kosong, bukan error).

## B. Pengujian Security Rules (Rules Playground)

Lokasi: Firebase Console > Firestore Database > Rules > Rules Playground.
Isi `Simulation type`, `Location`, dan aktifkan `Authenticated` dengan UID akun yang dites. Dokumen `users/{uid}` harus sudah ada karena Rules membacanya.

| No | Simulasi | Hasil yang diharapkan |
|---|---|---|
| R1 | `get` `layanan/A` tanpa autentikasi | Ditolak |
| R2 | `get` `layanan/A` sebagai mahasiswa | Diizinkan |
| R3 | `get` `users/{uid sendiri}` sebagai mahasiswa | Diizinkan |
| R4 | `get` `users/{uid mahasiswa lain}` | Ditolak |
| R5 | `update` `layanan/A` field `isOpen` sebagai mahasiswa | Ditolak |
| R6 | `update` `layanan/A` field `isOpen` sebagai petugas layanan A | Diizinkan |
| R7 | `update` `layanan/K` field `isOpen` sebagai petugas layanan A | Ditolak |
| R8 | `update` `layanan/A` field `nama` sebagai petugas A | Ditolak |
| R9 | `update` `layanan/A` `estimasiMenit` = 200 sebagai petugas A | Ditolak |
| R10 | `get` tiket milik mahasiswa lain sebagai mahasiswa | Ditolak |
| R11 | `get` tiket layanan A sebagai petugas A | Diizinkan |
| R12 | `get` tiket layanan K sebagai petugas A | Ditolak |
| R13 | `update` tiket `menunggu` menjadi `dipanggil` sebagai petugas A | Diizinkan |
| R14 | `update` tiket `menunggu` menjadi `selesai` sebagai petugas A | Ditolak |
| R15 | `update` tiket sendiri `menunggu` menjadi `batal` sebagai mahasiswa | Diizinkan |
| R16 | `update` tiket sendiri `dipanggil` menjadi `batal` sebagai mahasiswa | Ditolak |
| R17 | `delete` tiket apa pun | Ditolak |
| R18 | `create` `users/{uid}` dengan `role: petugas` | Ditolak |

Rules untuk pembuatan tiket mensyaratkan `createdAt == request.time` (server timestamp) yang tidak bisa disimulasikan di Playground. Uji dengan menjalankan Ambil Nomor dari aplikasi (skenario 5). Jika pembuatan tiket ditolak (`permission-denied`), cek bahwa layanan `isOpen: true` dan akun memiliki role `mahasiswa`.

## C. Deploy Rules dan Index

Urutan penting:

1. Isi data layanan dulu (seed atau manual di Console), karena Rules menolak penulisan koleksi `layanan` dari aplikasi.
2. Uji Rules di Playground (bagian B).
3. Deploy, salah satu cara:
   - **Console:** Firestore Database > Rules, tempel isi `firestore.rules`, tekan Publish. Index dibuat dari tautan pada pesan error atau manual (lihat `firestore.indexes.json`).
   - **Firebase CLI:**
     ```bash
     npm install -g firebase-tools
     firebase login
     firebase use campusqueue-b82ef
     firebase deploy --only firestore
     ```
     Perintah ini men-deploy `firestore.rules` dan `firestore.indexes.json` sekaligus.
4. Setelah deploy, ulangi skenario login, ambil nomor, dan panggil untuk memastikan Rules tidak memblokir alur yang sah.
5. Tunggu index berstatus *Enabled* (beberapa menit) sebelum menguji dashboard dan riwayat.
