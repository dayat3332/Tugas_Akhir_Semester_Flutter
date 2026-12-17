import 'package:shared_preferences/shared_preferences.dart';

/// Service Penyimpanan Lokal menggunakan SharedPreferences.
/// Menyimpan konfigurasi Host Docker API, daftar Bookmark (Wishlist),
/// daftar Akuisisi Lisensi IP, serta sesi Login ("Ingat Saya").
class LocalStorageService {
  static const String _keyDockerHost = 'docker_api_host';
  static const String _keyBookmarkedTitles = 'bookmarked_blueprints';
  static const String _keyAcquiredTitles = 'acquired_blueprints';
  static const String _keySavedEmail = 'saved_developer_email';
  static const String _keySavedRole = 'saved_developer_role';
  static const String _keyRememberMe = 'remember_me_status';
  static const String _keyGithubUsername = 'profile_github_username';
  static const String _keyPayoutMethod = 'profile_payout_method';
  static const String _keyPayoutAccount = 'profile_payout_account';
  static const String _keyDeveloperBio = 'profile_developer_bio';
  static const String _keyDeveloperSkills = 'profile_developer_skills';
  static const String _keyProfileName = 'profile_display_name';
  static const String _keyAvatarPath = 'profile_avatar_path';
  static const String _keyAstLevel = 'pref_ast_security_level';
  static const String _keyAppLanguage = 'pref_app_language';

  /// Menyimpan Host / IP Docker API ke SharedPreferences
  Future<void> saveDockerHost(String host) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyDockerHost, host.trim());
    } catch (_) {}
  }

  /// Membaca Host / IP Docker API dari SharedPreferences
  Future<String?> getDockerHost() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyDockerHost);
    } catch (_) {
      return null;
    }
  }

  /// Menghapus Host / IP Docker API custom dari SharedPreferences
  Future<void> clearDockerHost() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyDockerHost);
    } catch (_) {}
  }

  /// Menyimpan daftar judul Blueprint yang di-bookmark ke SharedPreferences
  Future<void> saveBookmarkedTitles(Set<String> titles) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyBookmarkedTitles, titles.toList());
    } catch (_) {}
  }

  /// Membaca daftar judul Blueprint yang di-bookmark dari SharedPreferences
  Future<Set<String>> getBookmarkedTitles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_keyBookmarkedTitles);
      return list != null ? list.toSet() : <String>{};
    } catch (_) {
      return <String>{};
    }
  }

  /// Menyimpan daftar judul Blueprint yang telah diakuisisi ke SharedPreferences
  Future<void> saveAcquiredTitles(Set<String> titles) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyAcquiredTitles, titles.toList());
    } catch (_) {}
  }

  /// Membaca daftar judul Blueprint yang telah diakuisisi dari SharedPreferences
  Future<Set<String>> getAcquiredTitles() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_keyAcquiredTitles);
      return list != null ? list.toSet() : <String>{};
    } catch (_) {
      return <String>{};
    }
  }

  /// Menyimpan sesi login ("Ingat Saya" & Email Pengembang) ke SharedPreferences
  Future<void> saveLoginSession({
    required String email,
    required bool rememberMe,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyRememberMe, rememberMe);
      if (rememberMe && email.trim().isNotEmpty) {
        await prefs.setString(_keySavedEmail, email.trim());
      } else {
        await prefs.remove(_keySavedEmail);
      }
    } catch (_) {}
  }

  /// Membaca email pengembang yang tersimpan di SharedPreferences
  Future<String?> getSavedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keySavedEmail);
    } catch (_) {
      return null;
    }
  }

  /// Membaca status checkbox "Ingat Saya" dari SharedPreferences
  Future<bool> getRememberMe() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyRememberMe) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Menghapus sesi login saat pengguna Sign Out
  Future<void> clearLoginSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keySavedEmail);
      await prefs.remove(_keySavedRole);
      await prefs.setBool(_keyRememberMe, false);
    } catch (_) {}
  }

  /// Menyimpan & membaca peran aktif pengguna (Buyer / Seller / Admin)
  Future<void> saveUserRole(String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keySavedRole, role.trim());
    } catch (_) {}
  }

  Future<String?> getUserRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keySavedRole);
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan & membaca username GitHub (Profile -> Status GitHub)
  Future<void> saveGithubUsername(String username) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clean = username.trim();
      if (clean.isEmpty) {
        await prefs.remove(_keyGithubUsername);
      } else {
        await prefs.setString(_keyGithubUsername, clean);
      }
    } catch (_) {}
  }

  Future<String?> getGithubUsername() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyGithubUsername);
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan & membaca konfigurasi Dompet Payout (Profile -> Dompet Pendapatan)
  Future<void> savePayoutConfig({
    required String method,
    required String account,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cleanAcc = account.trim();
      if (cleanAcc.isEmpty) {
        await prefs.remove(_keyPayoutMethod);
        await prefs.remove(_keyPayoutAccount);
      } else {
        await prefs.setString(_keyPayoutMethod, method);
        await prefs.setString(_keyPayoutAccount, cleanAcc);
      }
    } catch (_) {}
  }

  Future<Map<String, String?>> getPayoutConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'method': prefs.getString(_keyPayoutMethod),
        'account': prefs.getString(_keyPayoutAccount),
      };
    } catch (_) {
      return {'method': null, 'account': null};
    }
  }

  /// Menyimpan & membaca Bio & Keahlian Teknis Developer
  Future<void> saveBioAndSkills({
    required String bio,
    required List<String> skills,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyDeveloperBio, bio.trim());
      await prefs.setStringList(_keyDeveloperSkills, skills);
    } catch (_) {}
  }

  Future<String?> getDeveloperBio() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyDeveloperBio);
    } catch (_) {
      return null;
    }
  }

  Future<List<String>> getDeveloperSkills() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_keyDeveloperSkills) ?? [];
    } catch (_) {
      return [];
    }
  }

  /// Menyimpan & membaca Nama Tampilan kustom untuk Profile & LanyardBadge
  Future<void> saveProfileName(String name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final clean = name.trim();
      if (clean.isEmpty) {
        await prefs.remove(_keyProfileName);
      } else {
        await prefs.setString(_keyProfileName, clean);
      }
    } catch (_) {}
  }

  Future<String?> getProfileName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyProfileName);
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan & membaca path lokal Foto Profil (Avatar)
  Future<void> saveAvatarPath(String? path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (path == null || path.trim().isEmpty) {
        await prefs.remove(_keyAvatarPath);
      } else {
        await prefs.setString(_keyAvatarPath, path.trim());
      }
    } catch (_) {}
  }

  Future<String?> getAvatarPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyAvatarPath);
    } catch (_) {
      return null;
    }
  }

  /// Menyimpan & membaca preferensi Keamanan AST & Bahasa
  Future<void> saveAstSecurityLevel(String level) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyAstLevel, level);
    } catch (_) {}
  }

  Future<String> getAstSecurityLevel() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyAstLevel) ?? 'Scan otomatis level ketat';
    } catch (_) {
      return 'Scan otomatis level ketat';
    }
  }

  Future<void> saveAppLanguage(String language) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyAppLanguage, language);
    } catch (_) {}
  }

  Future<String> getAppLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyAppLanguage) ?? 'Bahasa Indonesia (ID)';
    } catch (_) {
      return 'Bahasa Indonesia (ID)';
    }
  }
}
