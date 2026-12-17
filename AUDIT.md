# Audit Project `code_necromancer` Terhadap Materi Dosen (PDF 08–15)

> **Tanggal Audit & Revisi:** 2026-12-13  
> **Project:** `code_necromancer/` (CodeNecromancer — Digital Code & Blueprint Marketplace)  
> **Acuan:** PDF 08 s.d. 15 (Fachrul Pralienka Bani Muhamad, S.ST., M.Kom. — Politeknik Negeri Indramayu)  
> **Backup Git sebelum perubahan:** commit `f5722fe` (`Backup sebelum audit dan revisi materi dosen (PDF 08-15)`)  
> **Verifikasi Akhir:**
> - `flutter pub get`: **BERHASIL**
> - `flutter analyze`: **BERHASIL — `No issues found!`** (sebelumnya 6 info issues)
> - `flutter test test/crud_test.dart`: **BERHASIL — 5/5 passed**
> - `flutter build apk --debug`: **BERHASIL — `build/app/outputs/flutter-apk/app-debug.apk`**
> - Validasi sintaks backend: `node --check realtime_server/server.js` & `php -l htdocs/login.php`: **0 error**
> - Pengujian di emulator/HP: **Belum dilakukan** (tidak ada `adb`/emulator aktif di lingkungan ini)

---

## Ringkasan Kategori Requirement

- **WAJIB (Ketentuan Tugas Besar / TUBES):**
  1. CRUD MySQL + PHP REST API pada TUBES (`12_Flutter CRUD MySQL`, hal. 52) beserta peningkatan Latihan 1 (`hal. 50`: PBO konfigurasi IP, SnackBar delete, format currency IDR, loading state CRUD) serta `logger` & `GlobalKey` (`hal. 22, 24–25, 31`).
  2. Global State Management dengan `provider` pada TUBES (`13_Provider Global State Management`, hal. 38) beserta `ChangeNotifier`, `MultiProvider`, `context.read`, `context.watch`, `Provider.of`, `Consumer`, dan `Selector` (`hal. 3, 8–10, 23–28`).
- **MATERI (Diajarkan di PDF 08–15 & relevan dengan tema aplikasi):**
  3. Flutter Dasar: Struktur project, widget visible/non-visible, `MaterialApp`, `Scaffold`, layout (`Column`, `Row`, `Stack`), tema & aset (`08_Flutter Dasar`, hal. 6–79).
  4. Widget Extraction & Clean Code: Extracted Widget (`StatelessWidget`/`StatefulWidget` + `const` constructor) vs Helper Method, SRP, folder `lib/widgets/` (`09_01_Widget Extraction`, hal. 6–28, 36–43).
  5. Flutter Lanjut: Anonymous function, `setState`, navigasi (`push`, `pop`, `pushReplacement`, `namedRoutes`, BottomNavBar, ModalBottomSheet, AlertDialog) (`09_02_Flutter Lanjut`, hal. 3–20).
  6. Asynchronous Programming: `Future`, `async`/`await`, `CircularProgressIndicator`, error handling (`10_Asynchronous Programming`, hal. 6–28).
  7. Shared Preferences: `shared_preferences` untuk simpan/ambil/hapus preferensi & sesi login + profil + logout (`11_Shared Preferences`, hal. 3–14).
  8. Google Sign In + Firebase Auth + Backend PHP verifikasi `id_token` ke Google & simpan ke MySQL `users` (`14_Google Sign In`, hal. 1–17).
  9. Realtime WebSocket (Socket.IO) & Local Notification (`15_Realtime Websocket Flutter Notification`, hal. 1–24).

---

## Tabel Audit Akhir (Setelah Revisi)

| Requirement | Sumber (PDF, hal.) | Status | Bukti (file:baris) | Yang perlu dilakukan / Catatan |
|---|---|---|---|---|
| **[WAJIB] CRUD MySQL via PHP API (`read`, `create`, `update`, `delete`)** | `12_Flutter CRUD MySQL`, hal. 8–14, 52 | **SESUAI** | `htdocs/api_blueprint/read.php:1-44`, `create.php:1-51`, `update.php:1-58`, `delete.php:1-35`, `database/init.sql:6-16`, `lib/services/blueprint_service.dart:50-150`, `lib/screens/seller/sell_screen.dart:37-115`, `lib/screens/blueprint_form_screen.dart:62-125` | Selesai. Pastikan Docker/MySQL dijalankan saat demo. |
| **[WAJIB] Konfigurasi IP/Host dengan pendekatan PBO** | `12_Flutter CRUD MySQL`, hal. 50 | **SESUAI** | `lib/config/api_config.dart:7-97` (`baseUrl`, `googleLoginEndpoint`, `socketServerUrl`, enkapsulasi `_host`/`_port`/`_socketPort`) | Selesai. |
| **[WAJIB] Validasi Form, Loading State CRUD, SnackBar Delete, & Format Currency IDR** | `12_Flutter CRUD MySQL`, hal. 41–42, 47–50 | **SESUAI** | `lib/utils/currency_formatter.dart:1-40`, `lib/screens/blueprint_form_screen.dart:63-70,193-242`, `lib/ip_detail_screen.dart:127-156` (loading dialog + SnackBar sukses/gagal delete), `lib/providers/blueprint_provider.dart:175-189` | Selesai. |
| **[WAJIB] Package `logger` & `GlobalKey` (`navigatorKey`, `scaffoldMessengerKey`)** | `12_Flutter CRUD MySQL`, hal. 22, 24–25, 31 | **SESUAI** | `pubspec.yaml:44` (`logger: ^2.8.0`), `lib/services/blueprint_service.dart:4,22,73,76,100,124,147`, `lib/main.dart:28-30,61-62` | Selesai. |
| **[WAJIB] Global State Management (`provider`, `ChangeNotifier`, `MultiProvider`, `read`, `watch`, `Provider.of`, `Consumer`, `Selector`)** | `13_Provider`, hal. 3, 8–10, 15–30, 38 | **SESUAI** | `pubspec.yaml:39`, `lib/main.dart:46-54` (`MultiProvider` berisi `AuthProvider` & `BlueprintProvider`), `lib/providers/blueprint_provider.dart:10-262`, `lib/screens/buyer/wishlist_screen.dart:96-102` (`Consumer`), `lib/screens/buyer/library_screen.dart:100-104,270-281` (`Consumer` & `Selector`), `lib/screens/profile_screen.dart:293-330` (`Selector`) | Selesai. Wishlist, Library, dan statistik Profile kini tersinkron dinamis dengan Global State. |
| **[MATERI] Flutter Dasar (Widget Visible/Non-visible, Layout, MaterialApp, Theme, Assets)** | `08_Flutter Dasar`, hal. 12–79 | **SESUAI** | `lib/main.dart:56-79`, `lib/theme/app_theme.dart`, `lib/constants/app_assets.dart`, `pubspec.yaml:69-72` | Selesai. 3 deprecated lints (`activeColor`, `withOpacity`) sudah dibersihkan. |
| **[MATERI] Widget Extraction & Clean Code (Extracted Widget + `const` vs Helper Method)** | `09_01_Widget Extraction`, hal. 6–28, 36–43 | **SESUAI** | `lib/widgets/welcome_banner_widget.dart:5-68` (`WelcomeBannerWidget` dengan `const` constructor menggantikan `_buildWelcomeBanner()` di `lib/main.dart:287`), ditambah 13 extracted widgets lain di `lib/widgets/` | Selesai. |
| **[MATERI] Flutter Lanjut (Anonymous Function, `setState`, Navigasi & Passing Data)** | `09_02_Flutter Lanjut`, hal. 3–20 | **SESUAI** | `lib/main.dart:64-78,162-227,365-382`, `lib/navigation/bottom_nav_bar.dart:6-59` | Selesai. |
| **[MATERI] Asynchronous Programming (`Future`, `async`/`await`, loading, error handling)** | `10_Asynchronous Programming`, hal. 6–28 | **SESUAI** | `lib/services/blueprint_service.dart:50-162`, `lib/providers/blueprint_provider.dart:112-189`, `lib/providers/auth_provider.dart:55-145` | Selesai. |
| **[MATERI] Shared Preferences (Simpan, Ambil, Hapus Preferensi & Sesi Login/Logout)** | `11_Shared Preferences`, hal. 3–14 | **SESUAI** | `pubspec.yaml:40`, `lib/services/local_storage_service.dart:6-121`, `lib/screens/login_screen.dart:34-68`, `lib/screens/profile_screen.dart:33-41,65-75,143-188`, `lib/providers/auth_provider.dart:142-158` | Selesai. Logout kini menghapus sesi di `SharedPreferences` & Firebase/Google; Profile menampilkan email tersimpan dari `SharedPreferences`. |
| **[MATERI] Google Sign In (`google_sign_in` v7.x, `firebase_auth`, `AuthProvider`, Credential Manager, `minSdk = 23`, `AndroidManifest`, PHP `id_token` verify + MySQL `users`)** | `14_Google Sign In`, hal. 1–17 | **SEBAGIAN** (Kode & build **SESUAI**, tinggal konfigurasi manual Firebase/SHA-1 & uji device) | `pubspec.yaml:41-43` (`google_sign_in: ^7.1.0`), `lib/providers/auth_provider.dart:1-159`, `lib/services/auth_service.dart:1-38`, `android/app/build.gradle.kts:16,24,51-57` (`minSdk = 23` + Credential Manager deps), `android/app/src/main/AndroidManifest.xml:3,10` (`INTERNET` + `usesCleartextTraffic="true"`), `htdocs/login.php:37-68`, `database/init.sql:18-26` | **Manual user:** Daftarkan SHA-1 laptop ke Firebase Console, unduh ulang `google-services.json`, jalankan `flutterfire configure` (opsional jika ingin `firebase_options.dart`), import ulang `database/init.sql`, dan uji di HP/emulator ber-Google Play Services. |
| **[MATERI] Realtime WebSocket (Socket.IO) & Local Notification** | `15_Realtime Websocket Flutter Notification`, hal. 1–24 | **SEBAGIAN** (Kode, server Node.js & build **SESUAI**, tinggal jalankan server & uji 2 perangkat) | `pubspec.yaml:45-46` (`socket_io_client: ^3.1.6`, `flutter_local_notifications: ^19.5.0`), `android/app/src/main/AndroidManifest.xml:4` (`POST_NOTIFICATIONS`), `android/app/build.gradle.kts:16,53` (core library desugaring), `lib/services/notification_service.dart:1-60`, `lib/services/socket_service.dart:1-162`, `lib/screens/realtime_announcement_screen.dart:1-385`, `lib/widgets/app_top_bar.dart:86-98`, `lib/main.dart:35-38,76`, `realtime_server/server.js:1-51`, `realtime_server/package.json:1-14` | **Catatan kompatibilitas:** `flutter_local_notifications` dipasang di `^19.5.0` (bukan v23.x) karena v23.x mewajibkan Android SDK 37 sedangkan AGP 9.1.0/SDK terpasang adalah 36; v19.5.0 juga persis mengikuti API Modul 15. **Manual user:** `cd code_necromancer/realtime_server && npm install && node server.js`, lalu uji pada 2 perangkat Android di Wi-Fi yang sama. |
