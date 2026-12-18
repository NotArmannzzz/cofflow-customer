# Konco Space Customer App

Aplikasi Flutter untuk pelanggan coffee shop **Konco Space**. Memungkinkan pelanggan menjelajahi menu, melakukan kustomisasi pesanan, checkout dengan berbagai metode pembayaran digital/tunai, serta melacak status antrean pesanan secara real-time.

Aplikasi ini berkomunikasi langsung dengan backend Laravel melalui REST API menggunakan **Dio** dan autentikasi token **Laravel Sanctum**. Tidak ada koneksi langsung ke database — seluruh operasi data terisolasi melalui API.

> **Catatan Arsitektur:** Versi awal aplikasi ini menggunakan Supabase. Saat ini aplikasi telah **sepenuhnya dimigrasikan ke backend Laravel** (`Konco Space Admin/Backend`). Seluruh ketergantungan Supabase telah dihapus.

---

## Fitur Utama

### 1. Autentikasi & Manajemen Akun

- **Registrasi**: Pendaftaran akun baru (nama lengkap, email, nomor HP opsional, password). Registrasi langsung melakukan auto-login dan persistensi token.
- **Login**: Masuk dengan email dan password.
- **Session Persistence**: Token Sanctum dan profil pengguna tersimpan aman di perangkat via `flutter_secure_storage`.
- **Auto-Logout (401 Interceptor)**: Jika sesi kedaluwarsa atau token tidak valid, aplikasi otomatis membersihkan penyimpanan lokal dan mengarahkan kembali ke halaman Login.
- **Ganti Password**: Mengubah password lewat `PUT /auth/change-password`. Token lama dicabut dan diganti token baru.
- **Edit Profil**: Mengubah nama dan nomor HP lewat `PUT /auth/profile` (lihat [Keterbatasan Saat Ini](#keterbatasan-saat-ini)).
- **Logout**: Memutus sesi aktif via API (`POST /auth/logout`) dan membersihkan data lokal.

### 2. Beranda, Katalog & Eksplorasi Menu

- **Kartu Member**: Tampil di bawah filter kategori. Isinya mengikuti akun customer: level, jumlah poin, sisa poin ke level berikutnya, dan potongan yang didapat. Ketuk kartu untuk membuka halaman poin.
  - Data belum termuat atau gagal dimuat: kartu menampilkan ajakan umum.
  - Program poin dimatikan admin: kartu disembunyikan.
- **Filter Kategori Dinamis**: Mengambil daftar kategori secara real-time dari `GET /categories` dengan opsi default "Semua".
- **Katalog Menu**: Menampilkan grid produk dari `GET /menus` beserta foto, harga, dan deskripsi singkat.
- **Tambah Cepat dari Kartu Menu**: Tombol **+** di kartu menu langsung menambah 1 item ke keranjang tanpa membuka halaman detail, lalu berubah menjadi **− jumlah +** (seperti ShopeeFood).
  - **+** menambah 1. Jika produk sudah ada di keranjang, pilihan condiment terakhir dipakai ulang.
  - **−** mengurangi 1 dari varian yang terakhir masuk keranjang. Pada jumlah 1, item dihapus dan tombol kembali menjadi **+**.
  - Menu yang punya pilihan **wajib** (misal Ukuran) tetap membuka halaman detail pada **+** pertama, karena pilihannya harus ditentukan dulu.
  - Mengetuk bagian lain kartu tetap membuka halaman detail untuk mengatur condiment opsional dan catatan.
- **Bar Checkout**: Selama keranjang berisi, bar di bawah daftar menu menampilkan jumlah item dan subtotal beserta tombol **CHECKOUT**. Bar ini ada di Home dan di layar Semua Menu. Mengetuknya membuka tab Keranjang untuk lanjut ke pembayaran. Subtotal di bar belum dipotong diskon membership; potongan dihitung di Keranjang.
- **Lihat Semua**: Tombol "Lihat Semua" di Home membuka layar `AllProductsScreen` yang menampilkan seluruh menu (kategori "Semua") dalam grid penuh, lengkap dengan tombol tambah cepat dan bar checkout. Produk yang diketuk tetap membuka layar detail.

### 3. Detail & Kustomisasi Produk (Condiment Dinamis)

- **Grup & Opsi Condiment Dinamis**: Setiap produk memuat relasi `condiment_groups` dan `options` dari backend (contoh: _Ukuran_, _Tingkat Manis_, _Extra_).
- **Single-Select & Multi-Select**: Mendukung opsi wajib/opsional dan single/multi-select dengan penambahan harga masing-masing (`additional_price`).
- **Quantity Stepper**: Pengaturan jumlah pesanan secara langsung.
- **Sinkronisasi Backend**: Pilihan condiment dikirim sebagai `condiment_option_ids` terstruktur untuk pemotongan BOM backend, serta ringkasan teks otomatis pada `notes` per item pesanan.

### 4. Keranjang Belanja (Cart)

- Manajemen item: Tambah/kurang kuantitas atau hapus item.
- Sinkron dengan kartu menu: Perubahan isi keranjang diberitahukan lewat `AppState.cartVersion` (`ValueNotifier`), sehingga angka di kartu menu dan bar checkout ikut diperbarui.
- Kalkulasi harga dinamis: `unitPrice` dihitung dari harga dasar produk ditambah seluruh `additional_price` condiment yang dipilih. Subtotal dan total dihitung secara real-time.
- Hitungan server: `POST /orders/quote` mengembalikan subtotal, potongan membership, total, dan poin yang akan didapat. Harga akhir selalu ditentukan server.
- Identifikasi unik: Baris keranjang membedakan kombinasi condiment yang berbeda untuk produk yang sama.
- Navigasi cepat ke lembar pemilihan metode pembayaran.

### 5. Checkout & Multi-Metode Pembayaran

Mendukung 3 metode pembayaran utama:

- **Cash (Tunai)**: Pemesanan langsung masuk ke antrean, pembayaran diselesaikan di kasir fisik.
- **QRIS Dinamis**: Menampilkan kode QR (`qr_code_url` dari Midtrans) dengan mekanisme **auto-polling status setiap 4 detik**.
- **Virtual Account (VA)**: Pilihan bank transfer (**BCA**, **BNI**, **BRI**, **Mandiri**) lengkap dengan nomor VA yang teksnya bisa dipilih untuk disalin, dan auto-polling status.

### 6. Pelacakan Pesanan (Order Tracking)

- **Timeline Status Interaktif**: Pembaruan status berkala melalui **polling setiap 5 detik**:
  $$\text{Pesanan Diterima (pending)} \longrightarrow \text{Sedang Dibuat (processing)} \longrightarrow \text{Siap Diambil (ready)} \longrightarrow \text{Selesai (completed)}$$
- **Polling Resilient**: Service menangani error transien (timeout/koneksi putus) secara transparan tanpa menginterupsi antarmuka polling.
- Informasi nomor antrean (`Antrean #X`) dan estimasi waktu penyiapan.
- Dialog konfirmasi otomatis saat pesanan telah berstatus `completed`.
- **Badge Pesanan Aktif**: Ikon tab **PESANAN** di menu bawah menampilkan badge merah berisi jumlah pesanan yang masih aktif (`pending`, `processing`, `ready`). Badge muncul setelah pesanan dibuat atau pembayaran QRIS/VA lunas, angkanya turun saat polling mendapati pesanan `completed` atau `cancelled`, dan badge disembunyikan saat tidak ada pesanan aktif.

### 7. Profil & Riwayat Pesanan

- **Informasi Pengguna**: Menampilkan nama, email, nomor telepon, dan tanggal bergabung dari `GET /auth/me`.
- **Riwayat Transaksi**: Daftar seluruh pesanan sebelumnya yang ditarik dari `GET /orders`.

### 8. Membership & Poin

Aturan mengikuti pengaturan di web admin (menu **Membership**):

- **Poin otomatis**: Poin masuk saat pesanan dari aplikasi berstatus `completed`. Tidak ada klaim, tukar poin, atau voucher.
- **Jumlah poin**: Umumnya 1 poin per item yang harga menunya minimal `min_item_price` (default Rp10.000). Admin bisa mengatur poin per menu, dan nilainya tampil sebagai label "+poin".
- **Level (tier)**: Ditentukan oleh total poin. Ambang default Silver 50 dan Gold 150. Belanja tidak mengurangi poin.
- **Potongan per level**: Persentasenya diatur admin dan langsung terpasang di keranjang.
- **Halaman poin**: Menampilkan level, benefit tiap level, cara dapat poin, dan riwayat poin.

Aplikasi membaca dua format respons `/loyalty`: format dengan `lifetime_points` dan `tiers[].tier`, serta format tier dinamis dengan `points` dan `tiers[].name`.

### 9. Notifikasi & Bantuan

- **Notifikasi**: Daftar notifikasi dan jumlah yang belum dibaca. Jumlahnya diperbarui tiap 20 detik selama beranda terbuka.
- **Chat Bantuan**: Percakapan dengan admin lewat `/support/messages`.
- **Info Toko & FAQ**: Diambil dari `GET /app-info` dan diisi admin di web admin (menu **Info Toko & FAQ**). Kalau gagal dimuat, Chat Bantuan tetap bisa dibuka.

---

## Tech Stack

| Layer                | Teknologi                            | Keterangan                                               |
| -------------------- | ------------------------------------ | -------------------------------------------------------- |
| **Framework**        | Flutter 3.44.x (Dart 3.11+)          | Mobile Multiplatform (Android/iOS)                       |
| **State Management** | `StatefulWidget` + static `AppState` | State reaktif terpusat (`ValueNotifier` untuk keranjang) |
| **HTTP Client**      | `dio` ^5.4.0                         | Network client + Interceptors                            |
| **Secure Storage**   | `flutter_secure_storage` ^9.0.0      | Penyimpanan token terenkripsi                            |
| **Typography**       | `google_fonts` ^6.1.0                | Font family: Plus Jakarta Sans                           |
| **Icons**            | `lucide_icons_flutter` ^3.0.0        | Kompatibel dengan Flutter 3.44+ (`final class IconData`) |
| **Animations**       | `animations` ^2.0.11                 | Transisi halaman halus                                   |

---

## Design System

Token desain didefinisikan secara terpusat untuk menjaga konsistensi visual:

| Token          | Nilai Hex | Penggunaan                                                                |
| -------------- | --------- | ------------------------------------------------------------------------- |
| `kBrandDark`   | `#1C2C22` | Warna utama (Forest Deep Green / Espresso Dark), AppBar, tombol CTA utama |
| `kBrandAccent` | `#D4AF37` | Aksen emas, highlight status, badge, elemen aktif                         |
| `kBrandLight`  | `#F7F7F5` | Latar belakang layar (Scaffold Background)                                |
| `kBrandMuted`  | `#EEEEEB` | Border kartu, garis pembatas, background netral                           |

---

## Struktur Direktori

```
lib/
├── core/
│   ├── constants/
│   │   └── app_constants.dart       ← Konfigurasi base URL, timeout, & secure storage keys
│   ├── network/
│   │   ├── api_client.dart          ← Dio instance, AuthInterceptor, & global 401 handler
│   │   └── api_endpoints.dart       ← Konstanta seluruh endpoint API
│   ├── storage/
│   │   └── token_storage.dart       ← Helper FlutterSecureStorage (Token & User Cache)
│   └── utils/
│       └── json_parse.dart          ← Parser tipe data aman (double, int, bool, datetime)
├── services/
│   └── api_services.dart            ← Service auth, menu, pesanan, loyalty, notifikasi, chat, info toko, & profil
├── models.dart                      ← Product, CartItem, Order, UserProfile, LoyaltySummary, OrderQuote, status mapping
├── loyalty_screens.dart             ← Kartu member, halaman poin, & notifikasi
├── settings_help_screens.dart       ← Pengaturan akun, bantuan, & chat
└── main.dart                        ← Entry point, AppState, Navigasi, & layar utama
```

---

## Setup & Instalasi

### 1. Prasyarat

- Flutter SDK 3.44.x atau lebih baru
- Android Studio / VS Code dengan Flutter Plugin
- Android Emulator atau Device Fisik
- Backend Laravel (`Konco Space Backend/Admin`) aktif dan dapat diakses

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Konfigurasi Backend URL

Aplikasi menggunakan `--dart-define` untuk menyuntikkan endpoint API secara dinamis tanpa perlu mengubah kode sumber:

```bash
# 1. Android Emulator (mengarah ke localhost mesin host)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api

# 2. Perangkat Fisik (via jaringan Wi-Fi / LAN yang sama)
flutter run --dart-define=API_BASE_URL=http://<IP-KOMPUTER-ANDA>:8000/api

# 3. Web / Desktop / iOS Simulator
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api

# 4. Server produksi (HTTPS)
flutter run --dart-define=API_BASE_URL=https://cofflow.my.id/api
```

_Catatan: Nilai default fallback adalah `http://10.0.2.2:8000/api` pada `lib/core/constants/app_constants.dart`._

---

## Akun Uji Coba

Gunakan kredensial pengujian yang telah di-seed pada backend:

| Role         | Email                   | Password   |
| ------------ | ----------------------- | ---------- |
| **Customer** | `customer@cofflow.test` | `password` |

_Atau buat akun baru langsung melalui menu **Daftar** di aplikasi._

---

## Alur Pengujian End-to-End

1. **Autentikasi**: Buka aplikasi $\rightarrow$ Login menggunakan akun customer atau daftar akun baru.
2. **Eksplorasi Menu**: Di layar Home, gunakan filter kategori (misal: "Coffee") $\rightarrow$ Produk tersaring dinamis.
   - Ketuk **Lihat Semua** di sebelah "Pilihan Populer" $\rightarrow$ Layar "Semua Menu" menampilkan seluruh produk $\rightarrow$ Ketuk produk untuk membuka detail.
3. **Tambah Cepat**: Di Home, tekan **+** pada menu tanpa pilihan wajib $\rightarrow$ Tombol berubah menjadi **− 1 +** dan bar **CHECKOUT** muncul di bawah.
   - Tekan **+** / **−** beberapa kali $\rightarrow$ Angka di kartu dan subtotal di bar ikut berubah. Pada jumlah 0, tombol kembali menjadi **+** dan bar hilang.
   - Tekan **+** pada menu dengan pilihan wajib $\rightarrow$ Halaman detail terbuka.
   - Tekan **CHECKOUT** $\rightarrow$ Tab Keranjang terbuka berisi item tadi.
4. **Kustomisasi**: Pilih salah satu menu $\rightarrow$ Atur opsi condiment (Ukuran, Tingkat Manis, Extra, dll.) dan jumlah $\rightarrow$ Klik **Tambah ke Keranjang**.
5. **Keranjang**: Masuk ke tab Keranjang $\rightarrow$ Verifikasi item, pilihan condiment, potongan membership, total harga, dan poin yang didapat $\rightarrow$ Klik **Pilih Pembayaran**.
6. **Checkout**:
   - Pilih metode **Cash**, **QRIS**, atau **Virtual Account (BCA/BNI/BRI/Mandiri)**.
   - Klik **Pesan Sekarang**.
7. **Pembayaran**:
   - Jika memilih QRIS/VA: Layar menampilkan QR / Nomor VA. Polling status berjalan otomatis tiap 4 detik hingga pembayaran terdeteksi.
   - Jika memilih Cash: Pesanan langsung dialihkan ke tab tracking.
8. **Tracking Antrean**: Tab Pesanan akan melakukan polling status tiap 5 detik (`pending` $\rightarrow$ `processing` $\rightarrow$ `ready` $\rightarrow$ `completed`).
   - Verifikasi badge di ikon tab **PESANAN** menampilkan jumlah pesanan aktif. Buat pesanan kedua $\rightarrow$ angka bertambah. Ubah status pesanan menjadi `completed` dari web admin $\rightarrow$ dalam ±5 detik angka berkurang, dan badge hilang saat tidak ada pesanan aktif.
9. **Penyelesaian**: Saat status menjadi `completed`, dialog sukses muncul.
10. **Riwayat & Profil**: Buka tab Profil $\rightarrow$ Verifikasi data pengguna dan daftar riwayat transaksi.
11. **Membership**: Ketuk kartu member di Home $\rightarrow$ Verifikasi level, jumlah poin, dan riwayat. Poin bertambah setelah pesanan berstatus `completed`.
12. **Keluar**: Tekan tombol Logout $\rightarrow$ Token dihapus dan layar kembali ke halaman Login.

---

## Daftar Endpoint API

Format respons standar backend:

```json
{
  "success": true,
  "data": { ... },
  "message": "OK"
}
```

| Method  | Endpoint                       | Fungsi                                                                                |
| ------- | ------------------------------ | ------------------------------------------------------------------------------------- |
| `POST`  | `/auth/register`               | Mendaftarkan akun customer baru & mengembalikan token                                 |
| `POST`  | `/auth/login`                  | Autentikasi email & password, mengembalikan token                                     |
| `POST`  | `/auth/logout`                 | Mencabut token autentikasi aktif                                                      |
| `GET`   | `/auth/me`                     | Mengambil data profil pelanggan aktif                                                 |
| `PUT`   | `/auth/change-password`        | Mengganti password & mengembalikan token baru                                         |
| `PUT`   | `/auth/profile`                | Mengubah nama & nomor HP (**belum tersedia di backend**)                              |
| `GET`   | `/app-info`                    | Info toko & FAQ untuk halaman Bantuan                                                 |
| `GET`   | `/menus`                       | Mengambil seluruh katalog menu aktif                                                  |
| `GET`   | `/categories`                  | Mengambil daftar kategori menu                                                        |
| `POST`  | `/orders/quote`                | Menghitung subtotal, potongan, total, & estimasi poin tanpa membuat pesanan           |
| `POST`  | `/orders`                      | Membuat pesanan baru (`preorder`, metode bayar, daftar item + `condiment_option_ids`) |
| `GET`   | `/orders`                      | Mengambil riwayat seluruh pesanan milik pelanggan                                     |
| `GET`   | `/orders/{id}`                 | Mengambil detail spesifik pesanan & status pembayaran                                 |
| `GET`   | `/loyalty`                     | Level, total poin, ambang, potongan, & benefit tiap level                             |
| `GET`   | `/loyalty/history`             | Riwayat poin                                                                          |
| `GET`   | `/notifications`               | Daftar notifikasi                                                                     |
| `GET`   | `/notifications/unread-count`  | Jumlah notifikasi yang belum dibaca                                                   |
| `PATCH` | `/notifications/{id}/read`     | Menandai satu notifikasi sudah dibaca                                                 |
| `POST`  | `/notifications/mark-all-read` | Menandai semua notifikasi sudah dibaca                                                |
| `GET`   | `/support/messages`            | Mengambil pesan chat bantuan                                                          |
| `POST`  | `/support/messages`            | Mengirim pesan ke admin                                                               |

Payload pembuatan order (`POST /orders`):

```json
{
  "order_type": "preorder",
  "payment_method": "cash",
  "items": [
    {
      "menu_id": 3,
      "quantity": 1,
      "condiment_option_ids": [2, 5],
      "notes": "Large, Normal"
    }
  ]
}
```

---

## Keamanan & Standar Rilis

- **Penyimpanan Kredensial**: Token autentikasi disimpan di Keystore/EncryptedSharedPreferences melalui `flutter_secure_storage`. Kata sandi pengguna tidak pernah disimpan di storage lokal.
- **Header Autentikasi**: Header `Authorization: Bearer <token>` disematkan otomatis pada setiap request oleh `_AuthInterceptor`.
- **Logging Terproteksi**: `LogInterceptor` Dio hanya aktif pada mode debug (`kDebugMode`) dan dinonaktifkan secara otomatis pada mode release.

### Perintah Build & Analisis

```bash
# Menjalankan linter static analysis
flutter analyze

# Menjalankan tes
flutter test

# Membangun APK untuk semua jenis perangkat
flutter build apk --release --dart-define=API_BASE_URL=https://cofflow.my.id/api

# Membangun APK yang lebih kecil, khusus HP Android 64-bit
flutter build apk --release --target-platform android-arm64 --dart-define=API_BASE_URL=https://cofflow.my.id/api
```

Hasil build ada di `build/app/outputs/flutter-apk/app-release.apk`. Tanpa `--dart-define`, APK mengarah ke alamat emulator dan tidak bisa tersambung dari HP.

APK release masih ditandatangani dengan debug key. Untuk diunggah ke Play Store, siapkan keystore sendiri dan ganti `applicationId` bawaan (`com.example.flutter_customer_cofflow`).

---

## Keterbatasan Saat Ini

- **Edit profil** belum berfungsi karena `PUT /auth/profile` belum ada di backend.
- **Kolom pencarian di Home** belum menyaring menu.
- **Pesanan aktif** di tab Pesanan hanya tersimpan selama aplikasi berjalan. Setelah aplikasi ditutup, badge di tab Pesanan kembali ke 0 walaupun masih ada pesanan yang belum selesai di server. Pesanan tersebut tetap bisa dilihat di riwayat pada tab Profil.
- **Halaman pembayaran QRIS/VA** tidak bisa dibuka kembali setelah ditinggalkan.
- **Kode promo dan pembatalan pesanan** sudah didukung backend, tetapi belum ada di aplikasi.
- **Tes "Shows splash branding when logged out"** gagal karena masih mencari teks "Konco Space", sedangkan splash screen sekarang memakai gambar logo.

---

## Lisensi

Internal use only — Proyek **Konco Space**.
