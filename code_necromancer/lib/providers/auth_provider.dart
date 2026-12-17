import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http; // WAJIB pakai alias "as http" (Modul 14)
import 'package:logger/logger.dart';
import '../config/api_config.dart';
import '../services/local_storage_service.dart';

/// Global State Management untuk Autentikasi Google Sign-In v7.x + Firebase Auth
/// + Verifikasi ID Token ke Backend PHP & MySQL (Modul 14 hal. 10–14)
/// serta penyimpanan sesi di SharedPreferences (Modul 11).
class AuthProvider with ChangeNotifier {
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance; // singleton v7.x
  final LocalStorageService _localStorage = LocalStorageService();
  final Logger _logger = Logger();

  FirebaseAuth? _auth;
  User? _user;
  String? _savedEmail;
  String? _lastServerMessage;
  bool _initialized = false;
  bool _isLoading = false;

  User? get user => _user;
  String? get savedEmail => _savedEmail;
  String? get lastServerMessage => _lastServerMessage;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _initAuthListener();
    _initGoogleSignIn();
    _loadSavedEmail();
  }

  void _initAuthListener() {
    try {
      _auth = FirebaseAuth.instance;
      _user = _auth?.currentUser;
      _auth?.authStateChanges().listen((User? newUser) {
        _user = newUser;
        notifyListeners();
      });
    } catch (e) {
      _logger.w('FirebaseAuth belum diinisialisasi: $e');
    }
  }

  Future<void> _loadSavedEmail() async {
    _savedEmail = await _localStorage.getSavedEmail();
    notifyListeners();
  }

  Future<void> _initGoogleSignIn() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _googleSignIn.initialize(); // wajib dipanggil sebelum authenticate
      _googleSignIn.attemptLightweightAuthentication();
    } catch (e) {
      _logger.w('Gagal inisialisasi GoogleSignIn: $e');
    }
  }

  /// Login dengan Google menggunakan google_sign_in v7.x (.authenticate() + idToken)
  /// lalu autentikasi ke Firebase dan kirim id_token ke backend PHP untuk disimpan ke MySQL.
  Future<User?> signInWithGoogle({bool rememberMe = true}) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _initGoogleSignIn();

      // API v7.x: .authenticate() menggantikan .signIn()
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

      // Hanya idToken yang tersedia di google_sign_in v7.x
      final String? idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        _logger.e('Error: ID Token tidak ditemukan.');
        return null;
      }

      // Login ke Firebase menggunakan ID Token
      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
      );
      final auth = _auth ?? FirebaseAuth.instance;
      final userCredential = await auth.signInWithCredential(credential);
      _user = userCredential.user;

      final email = _user?.email ?? googleUser.email;
      _savedEmail = email;
      await _localStorage.saveLoginSession(
        email: email,
        rememberMe: rememberMe,
      );

      // Kirim ID Token ke backend PHP untuk verifikasi ke Google & simpan ke MySQL
      await _syncUserToBackendPhp(idToken);

      return _user;
    } catch (e) {
      _logger.e('Error Google Sign-In', error: e);
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _syncUserToBackendPhp(String idToken) async {
    try {
      _logger.i('Mengirim ID Token ke PHP: ${ApiConfig.googleLoginEndpoint}');
      final response = await http
          .post(
            ApiConfig.googleLoginEndpoint,
            body: {'id_token': idToken},
          )
          .timeout(const Duration(seconds: 5));

      _logger.i('Status HTTP PHP: ${response.statusCode}');
      _logger.d('Response body PHP: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        if (responseData is Map<String, dynamic>) {
          _lastServerMessage = responseData['message']?.toString();
          _logger.i('Pesan dari Server PHP: $_lastServerMessage');
        }
      }
    } catch (e) {
      // Tetap izinkan login Firebase berjalan meski backend PHP lokal sedang offline
      _logger.w('Gagal sinkronisasi user ke backend PHP (offline?): $e');
    }
  }

  /// Simpan email login manual ke state & SharedPreferences
  Future<void> setManualLoginSession({
    required String email,
    required bool rememberMe,
  }) async {
    _savedEmail = email.trim();
    await _localStorage.saveLoginSession(
      email: email,
      rememberMe: rememberMe,
    );
    notifyListeners();
  }

  /// Sign Out dari Google, Firebase, dan hapus sesi di SharedPreferences (Modul 11 & 14)
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      _logger.w('Google signOut warning: $e');
    }
    try {
      await (_auth ?? FirebaseAuth.instance).signOut();
    } catch (e) {
      _logger.w('Firebase signOut warning: $e');
    }
    await _localStorage.clearLoginSession();
    _user = null;
    _savedEmail = null;
    _lastServerMessage = null;
    notifyListeners();
  }
}
