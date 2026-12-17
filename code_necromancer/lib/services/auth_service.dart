import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:logger/logger.dart';

/// Service autentikasi Google Sign-In v7.x + FirebaseAuth (Modul 14).
/// Untuk penggunaan di UI, direkomendasikan melalui [AuthProvider].
class AuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final Logger _logger = Logger();
  bool _initialized = false;

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;
    await _googleSignIn.initialize();
  }

  Future<UserCredential?> signInWithGoogle() async {
    await _ensureInitialized();
    final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
    _logger.i('Google user authenticated: ${googleUser.email}');

    final String? idToken = googleUser.authentication.idToken;
    if (idToken == null) {
      _logger.e('ID Token tidak ditemukan.');
      return null;
    }

    final OAuthCredential credential = GoogleAuthProvider.credential(
      idToken: idToken,
    );

    return _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    _logger.i('Melakukan sign out Google & Firebase');
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
