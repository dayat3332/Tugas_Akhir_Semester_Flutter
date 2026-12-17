# LAPORAN PENGEMBANGAN APLIKASI MOBILE 1

> **Ditujukan untuk memenuhi nilai Tugas Besar mata kuliah Pemrograman Mobile 1**  
> **Semester Ganjil 2026/2027**  
> **Dosen Pengampu:** Fachrul Pralienka Bani Muhamad, S.ST., M.Kom.

---

**Disusun oleh:**  
Nama : `Diding Hidayat` *(sesuaikan dengan nama lengkap resmi)*  
NIM : `<ISI NIM ANDA>`  
Kelas : `D4RPL.2X` *(sesuaikan kelas Anda)*  
Link Repository Git : https://github.com/dayat3332/Tugas_Akhir_Semester_Flutter

**PROGRAM STUDI D4 REKAYASA PERANGKAT LUNAK**  
**JURUSAN TEKNIK INFORMATIKA**  
**POLITEKNIK NEGERI INDRAMAYU**

---

> **Catatan Penugasan:**  
> *Unggahlah Laporan Tugas Besar PM1 (`*.pdf`) sesuai dengan template yang telah dibagikan (`[rev] Format Laporan TUBES PM1 (2026).docx`) beserta instruksi penugasannya.*  
> File `README.md` ini disusun mengikuti urutan bab dan rubrik penilaian pada template tersebut agar siap langsung disalin ke dokumen Word/Google Docs lalu diekspor menjadi berkas `.pdf`.

---

## DAFTAR ISI

1. [PENDAHULUAN](#1-pendahuluan)
2. [LANGKAH PEMBUATAN](#2-langkah-pembuatan)
3. [IMPLEMENTASI SHARED PREFERENCES](#3-implementasi-shared-preferences)
4. [IMPLEMENTASI CRUD MYSQL](#4-implementasi-crud-mysql)
5. [IMPLEMENTASI AUTENTIKASI GOOGLE SIGN IN](#5-implementasi-autentikasi-google-sign-in)
6. [IMPLEMENTASI REALTIME PUSH NOTIFICATION](#6-implementasi-realtime-push-notification)
7. [IMPLEMENTASI GLOBAL STATE MANAGEMENT PROVIDER](#7-implementasi-global-state-management-provider)
8. [(BONUS) IMPLEMENTASI REALTIME UI WEBSOCKET](#8-bonus-implementasi-realtime-ui-websocket)

---

## 1. PENDAHULUAN

**CodeNecromancer** adalah aplikasi mobile *marketplace* aset kode (*source code blueprint*) dan hak kekayaan intelektual (*Intellectual Property / IP*) perangkat lunak yang dibangun menggunakan framework **Flutter**. Aplikasi ini dirancang untuk menjembatani pengembang (*developer*) yang ingin menjual arsitektur aplikasi siap pakai (*production-ready blueprints* seperti Next.js, Laravel, Flutter, FastAPI, Python AI, dan React) dengan pembeli yang membutuhkan pondasi sistem terverifikasi (*AST Verified 100%*) tanpa harus membangun ulang dari nol.

Tujuan utama pembuatan aplikasi CodeNecromancer adalah menyediakan ekosistem jual-beli *blueprint* perangkat lunak yang terstruktur, aman, dan interaktif sekaligus menerapkan seluruh materi praktikum Pemrograman Mobile 1 (Modul 08 hingga Modul 15), meliputi: desain antarmuka responsif dan ekstraksi *widget*, navigasi multi-halaman, pemrograman asinkron, penyimpanan lokal menggunakan `SharedPreferences`, pengelolaan data CRUD MySQL berbasis REST API PHP dalam container Docker, manajemen *state* global menggunakan `Provider` (`MultiProvider` dengan 2 `ChangeNotifier`), autentikasi akun Google (*Google Sign-In* terintegrasi Firebase dan backend PHP), serta fitur pengumuman *realtime* dan notifikasi lokal menggunakan WebSocket (`Socket.IO`).

Aplikasi CodeNecromancer memiliki **tiga aktor pengguna** dengan halaman pasca-login yang terpisah sesuai perannya:

1. **Buyer / Developer** (`buyer@codenecromancer.io` atau Login Google): Dapat menjelajahi katalog *blueprint* di **Buyer Marketplace**, melakukan pencarian dan penyaringan (*Filter & Pencarian*), melihat detail IP dan melakukan akuisisi dengan animasi interaktif (`Acquire IP` → `IP Acquired`), menyimpan proyek ke **Wishlist** beserta kalkulasi anggaran sprint, mengakses lisensi aktif di **Pustaka Repositori (Library)**, mengajukan permintaan *custom blueprint*, serta mengelola profil & *Lanyard Card* developer.
2. **Seller / Publisher** (`seller@codenecromancer.io`): Masuk langsung ke **Seller Studio** untuk mengelola katalog *blueprint* (Create, Read, Update, Delete ke MySQL Docker), mengunggah gambar preview *blueprint*, serta mengatur alamat host/IP server backend.
3. **Administrator** (`admin@codenecromancer.io`): Masuk ke **Admin Control Center** yang terdiri dari 3 tab (**Overview**, **Moderasi AST**, dan **Sistem**) untuk memantau status server & metrik katalog, memverifikasi atau memoderasi status *AST Verified*, melakukan CRUD penuh, mengelola endpoint server, serta menyiarkan pengumuman *realtime* ke seluruh perangkat.

### Lampiran Gambar Akhir Tampilan Aplikasi

| Layar 1: Splash Screen | Layar 2: Login Screen | Layar 3: Google Sign-In Picker |
| :---: | :---: | :---: |
| ![Splash Screen](foto%20dokumentasi%20tampilan/4199ffbb-6433-4b46-8ef3-ccc6cd732f34.jpeg) | ![Login Screen](foto%20dokumentasi%20tampilan/5dd4e8ad-69eb-4c4f-8480-2ee19a3600ce.jpeg) | ![Google Sign-In](foto%20dokumentasi%20tampilan/c3c5d202-9a6e-422b-8a9c-081c9e0f603c.jpeg) |
| *Tampilan awal aplikasi CodeNecromancer v1.0.0* | *Halaman masuk email/sandi, Remember Me, & OAuth* | *Pemilihan akun Google melalui Firebase Auth* |

| Layar 4: Buyer Marketplace (Home) | Layar 5: Katalog Featured Blueprint | Layar 6: Filter & Pencarian |
| :---: | :---: | :---: |
| ![Home Screen](foto%20dokumentasi%20tampilan/7bc655e2-5f87-4e81-8a93-0cd9ee6c3450.jpeg) | ![Featured Blueprints](foto%20dokumentasi%20tampilan/e8fbbacf-a7d0-4883-93fe-4ae8307283be.jpeg) | ![Filter Screen](foto%20dokumentasi%20tampilan/d4f1777f-ceb3-424c-a0bf-da7c19a27d1f.jpeg) |
| *Buyer Marketplace, Welcome Banner, & katalog terbaru* | *Kartu blueprint interaktif dengan skor AST & harga* | *Penyaringan kategori, tech stack, & rentang harga* |

| Layar 7: Detail Blueprint (Acquire IP) | Layar 8: Animasi Acquire IP | Layar 9: IP Acquired & Wishlist |
| :---: | :---: | :---: |
| ![Detail Blueprint](foto%20dokumentasi%20tampilan/67a4b94a-eeff-4fc7-8bb2-fcb5d39db6b5.jpeg) | ![Animasi Acquire IP](foto%20dokumentasi%20tampilan/ea642818-3190-40f4-8be8-1dd542cbe49e.jpeg) | ![IP Acquired](foto%20dokumentasi%20tampilan/1cff8cee-58c6-4dc1-9845-e52b2080bb04.jpeg) |
| *Detail spesifikasi blueprint, harga, & CTA Acquire IP* | *Animasi van pengiriman saat proses akuisisi IP* | *Status berubah menjadi IP Acquired & tersimpan* |

| Layar 10: Wishlist Proyek | Layar 11: Pustaka Repositori (Library) | Layar 12: Profil & Lanyard Developer |
| :---: | :---: | :---: |
| ![Wishlist Screen](foto%20dokumentasi%20tampilan/f91e37c3-3a60-460a-a37f-84f0ccbb10a8.jpeg) | ![Library Screen](foto%20dokumentasi%20tampilan/85c527b3-438e-4263-b00c-4f436b9012b4.jpeg) | ![Profile Lanyard](foto%20dokumentasi%20tampilan/cf968cd8-34fd-496e-a67c-63e2c6b51686.jpeg) |
| *Estimasi anggaran sprint & expandable card detail* | *Daftar lisensi aktif & rincian akses source code* | *Kartu Lanyard interaktif yang tersinkronisasi* |

| Layar 13: Seller Studio (MySQL Online) | Layar 14: Admin Studio — Overview | Layar 15: Admin Studio — Moderasi AST |
| :---: | :---: | :---: |
| ![Seller Studio](foto%20dokumentasi%20tampilan/ab7d64be-7588-4f30-a581-0be3c9e997d2.jpeg) | ![Admin Overview](foto%20dokumentasi%20tampilan/33d5c1c1-6151-4131-8bea-ffe0c5c31e05.jpeg) | ![Admin Moderasi](foto%20dokumentasi%20tampilan/41237dca-c8fc-46f6-bab9-a9207705377b.jpeg) |
| *Kelola Blueprint Seller dengan koneksi Docker hijau* | *Dasbor Administrator, Indeks AST, & distribusi stack* | *Moderasi status AST Verified ↔ In Audit* |

| Layar 16: Admin Studio — Sistem & Server | Layar 17: Pengumuman Realtime (WebSocket) | Layar 18: Notifikasi Realtime (Android) |
| :---: | :---: | :---: |
| ![Admin Sistem](foto%20dokumentasi%20tampilan/0475207e-196c-45b0-a194-4d8049d978f0.jpeg) | ![Pengumuman Realtime](foto%20dokumentasi%20tampilan/caefcb55-7268-4846-9a02-87682ff50734.jpeg) | ![Notifikasi Android](foto%20dokumentasi%20tampilan/84c50827-cfa7-47f2-830e-d059ff73997c.jpeg) |
| *Monitoring endpoint Docker API, Auth, & Socket.IO* | *Broadcast pengumuman realtime via Socket.IO* | *Notifikasi lokal muncul langsung di perangkat lain* |

---

## 2. LANGKAH PEMBUATAN

### 2.1 Inisiasi Proyek Flutter & Repository Git
Kode sumber proyek dikelola menggunakan Git dan dapat diakses melalui tautan berikut:  
**Repository Git:** https://github.com/dayat3332/Tugas_Akhir_Semester_Flutter

Proyek diawali dengan pembuatan proyek Flutter bernama `code_necromancer` dan penyusunan struktur direktori terpisah berdasarkan tanggung jawab (*separation of concerns*):

```bash
flutter create code_necromancer
cd code_necromancer
```

Struktur direktori utama di dalam `code_necromancer/`:
- `lib/main.dart` — Entry point, inisialisasi Firebase & NotificationService, konfigurasi `MultiProvider`, `MaterialApp`, dan daftar `routes`.
- `lib/config/api_config.dart` — Pengaturan host & endpoint REST API PHP MySQL (port `8085`) serta server Socket.IO (port `3005`).
- `lib/models/` — Model data `BlueprintModel` (dengan `fromJson`/`toJson` dan konsep PBO).
- `lib/providers/` — Global State Management (`AuthProvider`, `BlueprintProvider`).
- `lib/services/` — `ApiService` (HTTP CRUD), `LocalStorageService` (`SharedPreferences`), `AuthService`, `SocketService` (WebSocket), dan `NotificationService`.
- `lib/screens/` — Halaman terorganisir menurut peran (`buyer/`, `seller/`, `admin/`, `login_screen.dart`, `register_screen.dart`, `profile_screen.dart`, `blueprint_form_screen.dart`, `realtime_announcement_screen.dart`).
- `lib/widgets/` & `lib/navigation/` — Komponen *Widget Extraction* seperti `WelcomeBannerWidget`, `AppTopBar`, `SellerTopBar`, `DepotAcquireButton`, `PrestigeExpandableCard`, `BlueprintImageUploader`, `AvatarUploadWidget`, dan `LanyardBadge`.
- `htdocs/` & `database/` & `docker-compose.yml` — Backend PHP REST API, database MySQL, dan phpMyAdmin dalam Docker.
- `realtime_server/` — Server Node.js + Express + Socket.IO untuk fitur pengumuman realtime.

### 2.2 Instalasi Package (`pubspec.yaml`)
Seluruh dependensi yang diperlukan ditambahkan pada file `code_necromancer/pubspec.yaml`, kemudian diunduh menggunakan `flutter pub get`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.2.2
  provider: ^6.1.2
  shared_preferences: ^2.3.3
  firebase_core: ^3.10.1
  firebase_auth: ^5.4.1
  google_sign_in: ^7.1.0
  logger: ^2.8.0
  socket_io_client: ^3.1.6
  flutter_local_notifications: ^19.5.0
  image_picker: ^1.2.4
  flutter_svg: ^2.0.10+1
```

Konfigurasi tambahan pada Android (`android/app/build.gradle.kts` dan `AndroidManifest.xml`):
- Mengatur `minSdk = 23` dan mengaktifkan `isCoreLibraryDesugaringEnabled = true` (`desugar_jdk_libs:2.1.4`) untuk mendukung `flutter_local_notifications`.
- Menambahkan izin `INTERNET`, `POST_NOTIFICATIONS`, serta `android:usesCleartextTraffic="true"` agar komunikasi HTTP lokal ke Docker/Node.js berjalan lancar.
- Memasang `android/app/google-services.json` dengan SHA-1 debug keystore terdaftar di Firebase Console.

### 2.3 Konfigurasi Backend Docker & Server WebSocket
1. **Menjalankan Backend MySQL & PHP API (Docker):**
   ```bash
   cd code_necromancer
   docker compose up -d --build
   ```
   Layanan aktif pada port `8085` (PHP Apache REST API), `3308` (MySQL), dan `8086` (phpMyAdmin).
2. **Menjalankan Server Realtime Socket.IO (Node.js):**
   ```bash
   cd code_necromancer/realtime_server
   npm install
   node server.js
   ```
   Server mendengarkan koneksi WebSocket pada `http://0.0.0.0:3005`.

### 2.4 Peta Navigasi Antar Layar (Lebih dari 6 UI Saling Terhubung)
Aplikasi memiliki lebih dari 14 layar aktif yang saling terhubung melalui `Navigator.push`, `Navigator.pushReplacement`, dan *named routes* pada `main.dart`:
- `SplashScreen` (`/`) → `LoginScreen` (`/login`) ↔ `RegisterScreen` (`/register`)
- Dari `LoginScreen`:
  - Role **Buyer** / Google Sign-In → `HomeScreen` (`/home`) ↔ `FilterSearchScreen` (`/filter`) ↔ `IPDetailScreen` ↔ `WishlistScreen` (`/wishlist`) ↔ `LibraryScreen` (`/library`) ↔ `ProfileScreen` (`/profile`) ↔ `RequestCodeScreen` (`/request-code`) ↔ `RealtimeAnnouncementScreen` (`/announcements`)
  - Role **Seller** → `SellScreen` (`/sell`) ↔ `BlueprintFormScreen` (Create/Edit) ↔ `IPDetailScreen` ↔ `RealtimeAnnouncementScreen`
  - Role **Admin** → `AdminDashboardScreen` (`/admin`: Tab Overview, Moderasi AST, Sistem) ↔ `BlueprintFormScreen` ↔ `IPDetailScreen` ↔ `HomeScreen` ↔ `RealtimeAnnouncementScreen`

### 2.5 Pengujian dan Running Aplikasi
Aplikasi dijalankan dan diuji pada **dua perangkat sekaligus** (perangkat fisik Android `RMX3624` dan Android Emulator `fcm_emulator`) serta diverifikasi analisis statis dan unit test:

```bash
# Verifikasi analisis statis & unit test
flutter analyze
flutter test test/crud_test.dart

# Menjalankan di HP Fisik (mode JIT debug)
flutter run -d 2B24295210BA0EE5

# Menjalankan di Emulator Android (mode JIT debug)
flutter emulators --launch fcm_emulator
flutter run -d emulator-5554

# Build APK (mode AOT / debug)
flutter build apk --debug
```

---

## 3. IMPLEMENTASI SHARED PREFERENCES

Penyimpanan data lokal menggunakan package `shared_preferences` dipusatkan secara modular pada kelas `LocalStorageService` di file `code_necromancer/lib/services/local_storage_service.dart`. Kelas ini menerapkan siklus lengkap **inisiasi (`SharedPreferences.getInstance()`), penyimpanan (`setString`, `setBool`, `setStringList`), pembacaan (`getString`, `getBool`, `getStringList`), hingga penghapusan (`remove`)**.

### 3.1 Inisiasi, Penyimpanan, Pembacaan, dan Penghapusan Sesi Login

```dart
// File: lib/services/local_storage_service.dart
class LocalStorageService {
  static const String _keySavedEmail = 'saved_user_email';
  static const String _keyRememberMe = 'remember_me';
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserRole = 'user_role';
  static const String _keyProfileName = 'profile_display_name';
  static const String _keyAvatarPath = 'profile_avatar_path';
  static const String _keyBookmarkedIds = 'bookmarked_blueprint_ids';
  static const String _keyAcquiredIds = 'acquired_blueprint_ids';

  // 1. Menyimpan sesi login (Save)
  Future<void> saveLoginSession({
    required String email,
    required bool rememberMe,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setBool(_keyRememberMe, rememberMe);
    if (rememberMe) {
      await prefs.setString(_keySavedEmail, email);
    } else {
      await prefs.remove(_keySavedEmail);
    }
  }

  // 2. Membaca sesi login (Read)
  Future<String?> getSavedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keySavedEmail);
  }

  // 3. Menghapus sesi saat Sign Out (Delete / Remove)
  Future<void> clearLoginSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUserRole);
    final remember = prefs.getBool(_keyRememberMe) ?? false;
    if (!remember) {
      await prefs.remove(_keySavedEmail);
    }
  }
}
```

### 3.2 Penyimpanan Data Profil, Wishlist, Library, dan Konfigurasi Server
Selain sesi login, `SharedPreferences` juga digunakan secara persisten untuk:
- **Profil & Lanyard Developer** (`saveProfileName`, `saveAvatarPath`, `saveDeveloperBio`, `saveDeveloperSkills`, `saveGithubUsername`, `savePayoutConfig`, `saveAstSecurityLevel`, `saveAppLanguage`) yang dibaca saat `ProfileScreen.initState()` sehingga perubahan nama, foto, dan bio langsung tersinkron ke *Lanyard Card* dan tetap bertahan setelah aplikasi ditutup.
- **Wishlist & Acquired IP** (`saveBookmarkedIds`, `saveAcquiredIds`) yang dipanggil oleh `BlueprintProvider` setiap kali pengguna menandai atau mengakuisisi *blueprint*.
- **Konfigurasi IP Backend** (`saveApiHost`, `clearApiHost`) agar alamat IP server Docker dan Socket.IO tetap tersimpan antar sesi.

### 3.3 Bukti Implementasi Shared Preferences

| Edit Profil & Lanyard | Konfigurasi GitHub | Konfigurasi Dompet Payout | Preferensi Bahasa |
| :---: | :---: | :---: | :---: |
| ![Edit Profil](foto%20dokumentasi%20tampilan/7765d9d2-4db3-4a35-a63a-c102fe99a44b.jpeg) | ![Tautkan GitHub](foto%20dokumentasi%20tampilan/c8287485-e44e-4f2d-94a3-d7d471fd02d7.jpeg) | ![Dompet Payout](foto%20dokumentasi%20tampilan/2e52e237-c9a4-40be-beab-48fbb2c2ca9f.jpeg) | ![Bahasa](foto%20dokumentasi%20tampilan/48d487b2-821d-4cf2-9679-ad8add25492d.jpeg) |

---

## 4. IMPLEMENTASI CRUD MYSQL

Operasi **Create, Read, Update, dan Delete (CRUD)** penuh terhadap database MySQL diterapkan pada entitas *Blueprint* (`tb_blueprints`) menggunakan arsitektur **Flutter (`http`) ↔ PHP REST API (Docker Apache port `8085`) ↔ MySQL (Docker port `3308`)**.

### 4.1 Struktur Tabel MySQL (`database/init.sql`)
Tabel `tb_blueprints` menyimpan kolom `id`, `title`, `author`, `price`, `stack_label`, `stack_svg`, `description`, `is_verified`, serta `created_at`.

### 4.2 Konfigurasi Endpoint (`lib/config/api_config.dart`)
```dart
class ApiConfig {
  static String get baseUrl => 'http://$host:$port/api_blueprint';
  static Uri get readEndpoint => Uri.parse('$baseUrl/read.php');
  static Uri get createEndpoint => Uri.parse('$baseUrl/create.php');
  static Uri get updateEndpoint => Uri.parse('$baseUrl/update.php');
  static Uri get deleteEndpoint => Uri.parse('$baseUrl/delete.php');
}
```

### 4.3 Implementasi Operasi Create, Read, Update, Delete (`lib/services/api_service.dart`)

```dart
// READ — Mengambil seluruh blueprint dari MySQL (GET)
Future<List<BlueprintModel>> getBlueprints() async {
  final response = await http.get(ApiConfig.readEndpoint).timeout(timeout);
  if (response.statusCode == 200) {
    final decoded = jsonDecode(response.body);
    final List<dynamic> listData = decoded is List ? decoded : (decoded['data'] ?? []);
    return listData
        .map((e) => BlueprintModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
  throw Exception('HTTP ${response.statusCode}: Gagal mengambil data');
}

// CREATE — Menambahkan blueprint baru ke MySQL (POST)
Future<bool> createBlueprint(BlueprintModel bp) async {
  final response = await http.post(
    ApiConfig.createEndpoint,
    headers: {'Content-Type': 'application/json; charset=UTF-8'},
    body: jsonEncode(bp.toJson()),
  ).timeout(timeout);
  if (response.statusCode == 200 || response.statusCode == 201) {
    final body = jsonDecode(response.body);
    return body['status'] == 'success' || body['success'] == true;
  }
  return false;
}

// UPDATE — Memperbarui data blueprint berdasarkan ID (PUT)
Future<bool> updateBlueprint(BlueprintModel bp) async {
  final response = await http.put(
    ApiConfig.updateEndpoint,
    headers: {'Content-Type': 'application/json; charset=UTF-8'},
    body: jsonEncode(bp.toJson()),
  ).timeout(timeout);
  if (response.statusCode == 200) {
    final body = jsonDecode(response.body);
    return body['status'] == 'success' || body['success'] == true;
  }
  return false;
}

// DELETE — Menghapus blueprint berdasarkan ID (DELETE)
Future<bool> deleteBlueprint(int id) async {
  final response = await http.delete(
    ApiConfig.deleteEndpoint,
    headers: {'Content-Type': 'application/json; charset=UTF-8'},
    body: jsonEncode({'id': id}),
  ).timeout(timeout);
  if (response.statusCode == 200) {
    final body = jsonDecode(response.body);
    return body['status'] == 'success' || body['success'] == true;
  }
  return false;
}
```

Seluruh metode `ApiService` di atas dipanggil melalui `BlueprintProvider` (`createBlueprint`, `loadBlueprints`, `updateBlueprint`, `deleteBlueprint`) dari halaman `SellScreen`, `BlueprintFormScreen`, `IPDetailScreen`, dan `AdminDashboardScreen`.

### 4.4 Bukti Eksekusi CRUD MySQL (Create, Read, Update, Delete)

| 1. Konfigurasi Host Docker (`127.0.0.1`) | 2. CREATE — Form Tambah Blueprint | 3. CREATE — Berhasil Dipublikasikan |
| :---: | :---: | :---: |
| ![Config Host](foto%20dokumentasi%20tampilan/db1fb5d5-08b6-4495-a8a0-e689bae14ec2.jpeg) | ![Create Form](foto%20dokumentasi%20tampilan/c200c8fe-b1de-43aa-8755-efa0af15939a.jpeg) | ![Create Success](foto%20dokumentasi%20tampilan/56bdb98f-daa0-4ae2-8fff-c953915a8a72.jpeg) |
| *Set host Docker API ke `127.0.0.1` via `adb reverse`* | *Input `Sistem Website UMKM` (FastAPI, Rp 1.500.000)* | *Banner Docker hijau + SnackBar berhasil dipublikasikan* |

| 4. UPDATE — Form Ubah Blueprint | 5. UPDATE — Berhasil Diperbarui | 6. DELETE — Berhasil Dihapus |
| :---: | :---: | :---: |
| ![Update Form](foto%20dokumentasi%20tampilan/dcf85821-f1f8-467f-b36e-4fe8266e71d0.jpeg) | ![Update Success](foto%20dokumentasi%20tampilan/9875eb33-776d-494e-a1c9-8ca6c1a0992e.jpeg) | ![Delete Success](foto%20dokumentasi%20tampilan/420368ae-a8c2-4ab9-9a58-de6aa3ba859e.jpeg) |
| *Ubah harga lisensi menjadi Rp 1.000.000* | *Harga ter-update di MySQL + SnackBar sukses* | *Data terhapus dari MySQL + SnackBar berhasil dihapus* |

---

## 5. IMPLEMENTASI AUTENTIKASI GOOGLE SIGN IN

Autentikasi akun Google diimplementasikan pada `AuthProvider` (`lib/providers/auth_provider.dart`) menggunakan `google_sign_in` (v7.1.0), `firebase_auth`, serta `logger` untuk pencatatan proses autentikasi, dan terhubung ke endpoint backend `htdocs/login.php` untuk sinkronisasi tabel `users` MySQL.

### 5.1 Alur Kerja Autentikasi Google Sign-In & Logout
1. Pengguna menekan tombol **Lanjutkan dengan Google** pada `LoginScreen`.
2. `AuthProvider.signInWithGoogle()` menginisialisasi `GoogleSignIn.instance`, memanggil `authenticate()` untuk menampilkan *Google Account Picker*, lalu mengambil `idToken` dan `accessToken`.
3. Kredensial dikirim ke Firebase melalui `FirebaseAuth.instance.signInWithCredential(credential)`.
4. Token `idToken` juga dikirim via `http.post` ke `ApiConfig.googleLoginEndpoint` (`login.php`) untuk verifikasi dan pencatatan user di MySQL, serta sesi disimpan ke `SharedPreferences`.
5. Saat pengguna menekan **Keluar dari Akun (Sign Out)** di `ProfileScreen` atau `AdminDashboardScreen`, `AuthProvider.signOut()` memanggil `GoogleSignIn.instance.signOut()`, `FirebaseAuth.instance.signOut()`, dan `LocalStorageService.clearLoginSession()`.

### 5.2 Potongan Kode (`lib/providers/auth_provider.dart`)

```dart
Future<User?> signInWithGoogle({bool rememberMe = true}) async {
  _isLoading = true;
  notifyListeners();
  try {
    await _ensureGoogleSignInInitialized();
    final GoogleSignInAccount googleUser =
        await GoogleSignIn.instance.authenticate();

    final GoogleSignInAuthentication googleAuth = googleUser.authentication;
    final authorization = await googleUser.authorizationClient
        .authorizationForScopes(<String>['email', 'profile']);

    final OAuthCredential credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
      accessToken: authorization?.accessToken,
    );

    final UserCredential userCredential =
        await _firebaseAuth.signInWithCredential(credential);
    _user = userCredential.user;

    // Sinkronisasi user Google ke backend PHP login.php
    await _syncWithBackend(googleAuth.idToken);
    await _localStorage.saveLoginSession(
      email: _user?.email ?? googleUser.email,
      rememberMe: rememberMe,
    );
    return _user;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}

Future<void> signOut() async {
  await GoogleSignIn.instance.signOut();
  await _firebaseAuth.signOut();
  await _localStorage.clearLoginSession();
  _user = null;
  notifyListeners();
}
```

### 5.3 Bukti Implementasi Google Sign-In

| Halaman Login (Tombol Google) | Pemilih Akun Google (`code_necromancer`) | Profil Setelah Login & Tombol Sign Out |
| :---: | :---: | :---: |
| ![Login Screen](foto%20dokumentasi%20tampilan/5dd4e8ad-69eb-4c4f-8480-2ee19a3600ce.jpeg) | ![Google Picker](foto%20dokumentasi%20tampilan/c3c5d202-9a6e-422b-8a9c-081c9e0f603c.jpeg) | ![Profile Screen](foto%20dokumentasi%20tampilan/cf968cd8-34fd-496e-a67c-63e2c6b51686.jpeg) |

---

## 6. IMPLEMENTASI REALTIME PUSH NOTIFICATION

Sistem notifikasi *realtime* diimplementasikan mengikuti **Modul 15** menggunakan `NotificationService` (`lib/services/notification_service.dart`, berbasis `flutter_local_notifications` dengan *high-importance Android notification channel*) yang dipicu secara otomatis dan *realtime* ketika perangkat menerima event `receive_announcement` melalui `SocketService`. Proyek ini juga sudah terintegrasi dengan konfigurasi Firebase (`android/app/google-services.json` dan `Firebase.initializeApp()` di `main.dart`).

### 6.1 Inisialisasi Channel & Pengiriman Notifikasi (`lib/services/notification_service.dart`)

```dart
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidSettings);
    await _notificationsPlugin.initialize(initSettings);
  }

  Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'announcement_channel',
      'Pengumuman Blueprint Realtime',
      channelDescription: 'Notifikasi untuk pengumuman blueprint realtime',
      importance: Importance.max,
      priority: Priority.high,
    );
    const NotificationDetails details =
        NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }
}
```

### 6.2 Bukti Notifikasi Realtime pada Dua Perangkat (HP Fisik & Emulator)

| Notifikasi Masuk di HP Fisik (Dari Emulator `andi`) | Notifikasi Masuk di Emulator (Dari HP Fisik `budi`) |
| :---: | :---: |
| ![Notifikasi HP Fisik](foto%20dokumentasi%20tampilan/84c50827-cfa7-47f2-830e-d059ff73997c.jpeg) | ![Notifikasi Emulator](foto%20dokumentasi%20tampilan/eec459eb-6bcd-456c-866a-9def65d12720.jpeg) |
| *Status bar HP fisik menampilkan: "Pengumuman dari andi — halo"* | *Status bar Emulator menampilkan: "Pengumuman dari budi — halo andi"* |

---

## 7. IMPLEMENTASI GLOBAL STATE MANAGEMENT PROVIDER

Aplikasi menerapkan **Global State Management** menggunakan package `provider` dengan **2 `ChangeNotifier` terpisah** (modular) yang didaftarkan melalui `MultiProvider` di tingkat root aplikasi (`lib/main.dart`):

1. **`AuthProvider`** (`lib/providers/auth_provider.dart`): Mengelola *state* autentikasi pengguna (`user`, `isLoading`, `isLoggedIn`, `errorMessage`, `signInWithGoogle`, `setManualLoginSession`, `signOut`).
2. **`BlueprintProvider`** (`lib/providers/blueprint_provider.dart`): Mengelola *state* katalog *blueprint* dari MySQL (`blueprints`, `filteredBlueprints`, `isLoading`, `isBackendConnected`), pencarian & filter kategori/harga/sortir, *state* `bookmarkedIds` (Wishlist), *state* `acquiredIds` (Library), serta operasi CRUD (`createBlueprint`, `updateBlueprint`, `deleteBlueprint`).

### 7.1 Registrasi `MultiProvider` (`lib/main.dart`)

```dart
return MultiProvider(
  providers: [
    ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(),
    ),
    ChangeNotifierProvider<BlueprintProvider>(
      create: (_) => BlueprintProvider()..loadBlueprints(),
    ),
  ],
  child: MaterialApp(
    title: 'CodeNecromancer',
    // ...
  ),
);
```

### 7.2 Alur Perubahan State (`lib/providers/blueprint_provider.dart`)

```dart
Future<void> toggleBookmark(int blueprintId) async {
  if (_bookmarkedIds.contains(blueprintId)) {
    _bookmarkedIds.remove(blueprintId);
  } else {
    _bookmarkedIds.add(blueprintId);
  }
  notifyListeners(); // Otomatis memperbarui HomeScreen, IPDetailScreen, & WishlistScreen
  await _localStorage.saveBookmarkedIds(_bookmarkedIds.toList());
}

Future<void> acquireBlueprint(int blueprintId) async {
  _acquiredIds.add(blueprintId);
  notifyListeners(); // Otomatis memperbarui IPDetailScreen, LibraryScreen, & statistik ProfileScreen
  await _localStorage.saveAcquiredIds(_acquiredIds.toList());
}
```

Ketika pengguna menekan **Acquire IP** atau **Simpan ke Wishlist** di `IPDetailScreen` (memanggil `context.read<BlueprintProvider>().acquireBlueprint(...)`), seluruh halaman lain yang mengonsumsi `context.watch<BlueprintProvider>()` (seperti `WishlistScreen`, `LibraryScreen`, dan penghitung repositori pada `ProfileScreen`) langsung ikut ter-update tanpa perlu *refresh* manual.

### 7.3 Bukti Perubahan State Global (`BlueprintProvider` & `AuthProvider`)

| 1. Trigger State di Detail IP | 2. Sinkron Otomatis ke Wishlist | 3. Sinkron Otomatis ke Library | 4. Sinkron ke Statistik Profil |
| :---: | :---: | :---: | :---: |
| ![Trigger State](foto%20dokumentasi%20tampilan/1cff8cee-58c6-4dc1-9845-e52b2080bb04.jpeg) | ![Wishlist Sync](foto%20dokumentasi%20tampilan/f91e37c3-3a60-460a-a37f-84f0ccbb10a8.jpeg) | ![Library Sync](foto%20dokumentasi%20tampilan/85c527b3-438e-4263-b00c-4f436b9012b4.jpeg) | ![Profile Sync](foto%20dokumentasi%20tampilan/cf968cd8-34fd-496e-a67c-63e2c6b51686.jpeg) |
| *`acquireBlueprint()` & `toggleBookmark()` dipanggil* | *`WishlistScreen` otomatis hitung 2 proyek & total budget* | *`LibraryScreen` otomatis tampil 1 repositori (Rp 2.500.000)* | *`ProfileScreen` otomatis update `Dibeli: 1 Repos`* |

---

## 8. (BONUS) IMPLEMENTASI REALTIME UI WEBSOCKET

Fitur *realtime* UI antar perangkat dibangun menggunakan arsitektur **WebSocket (`Socket.IO`)** yang terdiri dari server Node.js (`realtime_server/server.js`), *singleton client* `SocketService` (`lib/services/socket_service.dart`), dan antarmuka `RealtimeAnnouncementScreen` (`lib/screens/realtime_announcement_screen.dart`).

### 8.1 Server Node.js Socket.IO (`realtime_server/server.js`)

```javascript
io.on('connection', (socket) => {
  socket.on('send_announcement', (data) => {
    const payload = {
      sender: data.sender || 'Admin',
      message: data.message || '',
      timestamp: data.timestamp || new Date().toISOString(),
    };
    io.emit('receive_announcement', payload);
  });
});
```

### 8.2 Client Socket.IO di Flutter (`lib/services/socket_service.dart`)

```dart
void connect({required String url}) {
  socket = io.io(
    url,
    io.OptionBuilder()
        .setTransports(['websocket'])
        .disableAutoConnect()
        .build(),
  );

  socket!.onConnect((_) => onConnectionChange?.call(true));
  socket!.onDisconnect((_) => onConnectionChange?.call(false));

  socket!.on('receive_announcement', (data) {
    final map = Map<String, dynamic>.from(data as Map);
    onAnnouncementReceived?.call(map);
  });

  socket!.connect();
}

void sendAnnouncement(String message, String sender) {
  socket?.emit('send_announcement', {
    'message': message,
    'sender': sender,
    'timestamp': DateTime.now().toIso8601String(),
  });
}
```

Saat pengguna pada Perangkat 1 (mode **Pengirim**) menekan **Kirim Pengumuman**, event `send_announcement` dipancarkan ke server Node.js, lalu server melakukan broadcast `receive_announcement` ke semua perangkat terhubung. Perangkat 2 (mode **Penerima**) secara otomatis memperbarui daftar **Riwayat Pengumuman** di UI melalui `setState()` sekaligus memunculkan notifikasi Android.

### 8.3 Bukti Realtime UI Antar 2 Perangkat (Emulator ↔ HP Fisik)

| 1. Konfigurasi IP Socket.IO (`192.168.0.150:3005`) | 2. Emulator (`andi`) Mengirim `"halo"` | 3. HP Fisik (`budi`) Menerima `"halo"` |
| :---: | :---: | :---: |
| ![Config Socket](foto%20dokumentasi%20tampilan/d639f2b8-24f8-4f03-bcef-c08e9af467b8.jpeg) | ![Emulator Send](foto%20dokumentasi%20tampilan/05716f85-36bc-4af6-8f31-58e750fbba1d.jpeg) | ![Phone Receive](foto%20dokumentasi%20tampilan/5ea11f65-e480-4f37-b9c2-9b2471166a6d.jpeg) |

| 4. HP Fisik (`budi`) Membalas `"halo andi"` | 5. Emulator (`andi`) Menerima `"halo andi"` |
| :---: | :---: |
| ![Phone Send](foto%20dokumentasi%20tampilan/caefcb55-7268-4846-9a02-87682ff50734.jpeg) | ![Emulator Receive](foto%20dokumentasi%20tampilan/53a538e9-44ec-4b63-ae9a-ddcca6cc26e1.jpeg) |
