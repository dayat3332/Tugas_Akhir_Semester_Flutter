import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../constants/app_assets.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import '../services/local_storage_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/social_login_buttons.dart';
import 'register_screen.dart';
import 'buyer/home_screen.dart';
import 'seller/sell_screen.dart';
import 'admin/admin_dashboard_screen.dart';

enum _RoleDestination { buyer, seller, admin }

class _DemoAccount {
  final String role;
  final String email;
  final String password;
  final _RoleDestination destination;

  const _DemoAccount({
    required this.role,
    required this.email,
    required this.password,
    required this.destination,
  });
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  final LocalStorageService _localStorage = LocalStorageService();
  bool _isGoogleLoading = false;
  bool _rememberMe = true;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSavedLoginSession();
  }

  Future<void> _loadSavedLoginSession() async {
    final savedEmail = await _localStorage.getSavedEmail();
    final remember = await _localStorage.getRememberMe();
    if (!mounted) return;
    if (savedEmail != null && savedEmail.isNotEmpty) {
      setState(() {
        _emailController.text = savedEmail;
        _rememberMe = remember;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  static const List<_DemoAccount> _demoAccounts = <_DemoAccount>[
    _DemoAccount(
      role: 'Buyer / Developer',
      email: 'buyer@codenecromancer.io',
      password: 'buyer123',
      destination: _RoleDestination.buyer,
    ),
    _DemoAccount(
      role: 'Seller / Publisher',
      email: 'seller@codenecromancer.io',
      password: 'seller123',
      destination: _RoleDestination.seller,
    ),
    _DemoAccount(
      role: 'Admin',
      email: 'admin@codenecromancer.io',
      password: 'admin123',
      destination: _RoleDestination.admin,
    ),
  ];

  Widget _destinationWidget(_RoleDestination destination) {
    switch (destination) {
      case _RoleDestination.seller:
        return const SellScreen();
      case _RoleDestination.admin:
        return const AdminDashboardScreen();
      case _RoleDestination.buyer:
        return const HomeScreen();
    }
  }

  Future<void> _handleLogin() async {
    final String email = _emailController.text.trim().toLowerCase();
    final String password = _passwordController.text.trim();

    _DemoAccount? matchedAccount;
    for (final _DemoAccount acc in _demoAccounts) {
      if (acc.email == email) {
        matchedAccount = acc;
        break;
      }
    }

    if (matchedAccount != null && password != matchedAccount.password) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password salah untuk akun ${matchedAccount.role} (password: ${matchedAccount.password})',
          ),
          backgroundColor: const Color(0xFFE11D48),
        ),
      );
      return;
    }

    final String activeRole = matchedAccount?.role ?? 'Buyer / Developer';
    final _RoleDestination destination =
        matchedAccount?.destination ?? _RoleDestination.buyer;

    final authProvider = Provider.of<AuthProvider?>(context, listen: false);
    if (authProvider != null) {
      await authProvider.setManualLoginSession(
        email: _emailController.text.trim(),
        rememberMe: _rememberMe,
      );
    } else {
      await _localStorage.saveLoginSession(
        email: _emailController.text.trim(),
        rememberMe: _rememberMe,
      );
    }
    await _localStorage.saveUserRole(activeRole);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => _destinationWidget(destination),
      ),
    );
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _isGoogleLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider?>(context, listen: false);
      if (authProvider != null) {
        final user = await authProvider.signInWithGoogle(
          rememberMe: _rememberMe,
        );
        if (!mounted || user == null) return;
      } else {
        final credential = await _authService.signInWithGoogle();
        if (!mounted || credential == null) return;
        await _localStorage.saveLoginSession(
          email: credential.user?.email ?? '',
          rememberMe: _rememberMe,
        );
      }
      await _localStorage.saveUserRole('Buyer / Developer');
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login Google gagal. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  // App Logo
                  const Center(
                    child: AppLogo(fontSize: 20, iconSize: 28),
                  ),
                  const SizedBox(height: 36),

                  // Header
                  const Text(
                    'Selamat Datang Kembali',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Masuk ke akun developer Anda untuk mengunduh blueprint & kelola repositori produksi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Email field
                  CustomTextField(
                    label: 'Email Pengembang',
                    hintText: 'alex.vance@developer.io',
                    prefixSvg: AppAssets.email,
                    controller: _emailController,
                  ),
                  const SizedBox(height: 18),

                  // Password field
                  CustomTextField(
                    label: 'Kata Sandi',
                    hintText: '••••••••••••',
                    prefixSvg: AppAssets.lock,
                    isPassword: true,
                    controller: _passwordController,
                  ),
                  const SizedBox(height: 12),

                  // Remember me & Forgot Password
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: Checkbox(
                              value: _rememberMe,
                              activeColor: AppColors.primary,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              onChanged: (val) {
                                setState(() {
                                  _rememberMe = val ?? false;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _rememberMe = !_rememberMe;
                              });
                            },
                            child: const Text(
                              'Ingat saya',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Fitur reset password belum tersedia'),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Lupa Kata Sandi?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Submit Button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Masuk Sekarang',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 8),
                          AppSvgIcon(
                            assetName: AppAssets.arrowForward,
                            width: 14,
                            height: 14,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Social login buttons
                   _isGoogleLoading
                       ? const Center(child: CircularProgressIndicator())
                       : SocialLoginButtons(onGooglePressed: _handleGoogleLogin),
                  const SizedBox(height: 32),

                  // Register prompt
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Belum punya akun CodeNecromancer? ',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          'Daftar Sekarang',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
