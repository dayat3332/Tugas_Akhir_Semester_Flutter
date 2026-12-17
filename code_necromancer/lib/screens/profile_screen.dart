import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/api_config.dart';
import '../providers/auth_provider.dart';
import '../providers/blueprint_provider.dart';
import '../services/local_storage_service.dart';
import '../theme/app_theme.dart';
import '../navigation/bottom_nav_bar.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/avatar_upload_widget.dart';
import '../widgets/lanyard_badge.dart';
import '../widgets/prestige_expandable_card.dart';
import 'buyer/home_screen.dart';
import 'buyer/wishlist_screen.dart';
import 'buyer/library_screen.dart';
import 'buyer/request_code_screen.dart';
import 'seller/sell_screen.dart';
import 'admin/admin_dashboard_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final LocalStorageService _localStorage = LocalStorageService();
  String? _storedEmail;
  String? _storedRole;
  String _customDisplayName = '';
  String? _avatarPath;
  String _githubUsername = '';
  String _payoutMethod = 'Bank BCA';
  String _payoutAccount = '';
  String _developerBio = '';
  List<String> _developerSkills = [];
  String _astSecurityLevel = 'Scan otomatis level ketat';
  String _appLanguage = 'Bahasa Indonesia (ID)';

  static const List<String> _availableSkills = [
    'Flutter',
    'Laravel',
    'Next.js',
    'FastAPI',
    'Python',
    'Go',
    'Rust',
    'TypeScript',
  ];

  bool get _hasGithub => _githubUsername.trim().isNotEmpty;
  bool get _hasPayout => _payoutAccount.trim().isNotEmpty;
  bool get _hasBioOrSkills =>
      _developerBio.trim().isNotEmpty || _developerSkills.isNotEmpty;

  int get _completedSteps =>
      (_hasGithub ? 1 : 0) + (_hasPayout ? 1 : 0) + (_hasBioOrSkills ? 1 : 0);

  double get _profileCompletion => 0.25 + (_completedSteps * 0.25);

  String get _trustRankLabel {
    switch (_completedSteps) {
      case 1:
        return 'Bronze Dev';
      case 2:
        return 'Silver Dev';
      case 3:
        return 'Verified';
      default:
        return 'Unranked';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadStoredProfile();
  }

  Future<void> _loadStoredProfile() async {
    final email = await _localStorage.getSavedEmail();
    final role = await _localStorage.getUserRole();
    final customName = await _localStorage.getProfileName();
    final avatarPath = await _localStorage.getAvatarPath();
    final github = await _localStorage.getGithubUsername();
    final payout = await _localStorage.getPayoutConfig();
    final bio = await _localStorage.getDeveloperBio();
    final skills = await _localStorage.getDeveloperSkills();
    final astLevel = await _localStorage.getAstSecurityLevel();
    final lang = await _localStorage.getAppLanguage();
    if (!mounted) return;
    setState(() {
      if (email != null && email.isNotEmpty) _storedEmail = email;
      if (role != null && role.isNotEmpty) _storedRole = role;
      _customDisplayName = customName ?? '';
      _avatarPath = avatarPath;
      _githubUsername = github ?? '';
      if (payout['method'] != null && payout['method']!.isNotEmpty) {
        _payoutMethod = payout['method']!;
      }
      _payoutAccount = payout['account'] ?? '';
      _developerBio = bio ?? '';
      _developerSkills = skills;
      _astSecurityLevel = astLevel;
      _appLanguage = lang;
    });
  }

  Future<void> _showGithubDialog() async {
    final controller = TextEditingController(text: _githubUsername);
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.code_rounded, color: Color(0xFF0052CC)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tautkan Akun GitHub',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan username GitHub Anda sebagai validator authorship repositori CodeNecromancer.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Username GitHub',
                hintText: 'misal: diding-dev',
                prefixText: '@',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (_hasGithub)
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: const Text(
                'Putuskan',
                style: TextStyle(color: Color(0xFFE11D48)),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0052CC),
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result == null) return;
    final clean = result.replaceFirst(RegExp(r'^@+'), '');
    await _localStorage.saveGithubUsername(clean);
    if (!mounted) return;
    setState(() => _githubUsername = clean);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          clean.isEmpty
              ? 'Tautan GitHub diputuskan'
              : 'Akun GitHub @$clean berhasil ditautkan!',
        ),
        backgroundColor:
            clean.isEmpty ? AppColors.textSecondary : const Color(0xFF0D9488),
      ),
    );
  }

  Future<void> _showPayoutDialog() async {
    final accountController = TextEditingController(text: _payoutAccount);
    String selectedMethod = _payoutMethod;
    const methods = [
      'Bank BCA',
      'Bank BRI',
      'Bank Mandiri',
      'GoPay / E-Wallet',
      'Crypto Vault (USDT)',
    ];
    if (!methods.contains(selectedMethod)) {
      selectedMethod = methods.first;
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined,
                  color: Color(0xFF00687A)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Konfigurasi Dompet Payout',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Atur rekening bank atau dompet digital untuk menerima royalti penjualan blueprint.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedMethod,
                decoration: InputDecoration(
                  labelText: 'Metode Payout',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: methods
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedMethod = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: accountController,
                decoration: InputDecoration(
                  labelText: 'Nomor Rekening / Alamat Wallet',
                  hintText: 'misal: 1234567890 a.n. Nama Anda',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (_hasPayout)
              TextButton(
                onPressed: () {
                  accountController.clear();
                  Navigator.pop(ctx, true);
                },
                child: const Text(
                  'Nonaktifkan',
                  style: TextStyle(color: Color(0xFFE11D48)),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0052CC),
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final cleanAcc = accountController.text.trim();
    await _localStorage.savePayoutConfig(
      method: selectedMethod,
      account: cleanAcc,
    );
    if (!mounted) return;
    setState(() {
      _payoutMethod = selectedMethod;
      _payoutAccount = cleanAcc;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cleanAcc.isEmpty
              ? 'Dompet payout dinonaktifkan'
              : 'Dompet payout ($selectedMethod) berhasil diaktifkan!',
        ),
        backgroundColor: cleanAcc.isEmpty
            ? AppColors.textSecondary
            : const Color(0xFF0D9488),
      ),
    );
  }

  Future<void> _showBioSkillsDialog() async {
    final String initialName = _customDisplayName.isNotEmpty
        ? _customDisplayName
        : _resolveDefaultName();
    final TextEditingController nameController =
        TextEditingController(text: initialName);
    final TextEditingController bioController =
        TextEditingController(text: _developerBio);
    final Set<String> selectedSkills = Set<String>.from(_developerSkills);
    String? tempAvatarPath = _avatarPath;

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: <Widget>[
              Icon(Icons.badge_outlined, color: Color(0xFF0052CC)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Edit Profil & Lanyard',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // AvatarUploadWidget (konversi avatar-upload.tsx ke Flutter/Dart)
                AvatarUploadWidget(
                  avatarPath: tempAvatarPath,
                  onChanged: (String? nextPath) {
                    setDialogState(() => tempAvatarPath = nextPath);
                  },
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Nama Tampilan (Lanyard)',
                    hintText: 'Contoh: Diding Architect',
                    prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: bioController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Deskripsi / Bio Developer',
                    hintText: 'Contoh: Full-stack Flutter & Laravel Engineer',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pilih Stack & Framework Unggulan:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _availableSkills.map((String skill) {
                    final bool active = selectedSkills.contains(skill);
                    return FilterChip(
                      label: Text(skill, style: const TextStyle(fontSize: 12)),
                      selected: active,
                      selectedColor: const Color(0xFFDBEAFE),
                      checkmarkColor: const Color(0xFF0052CC),
                      onSelected: (bool val) {
                        setDialogState(() {
                          if (val) {
                            selectedSkills.add(skill);
                          } else {
                            selectedSkills.remove(skill);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0052CC),
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan Profil'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final String cleanName = nameController.text.trim();
    final String cleanBio = bioController.text.trim();
    final List<String> skillList = selectedSkills.toList();

    await _localStorage.saveProfileName(cleanName);
    await _localStorage.saveAvatarPath(tempAvatarPath);
    await _localStorage.saveBioAndSkills(bio: cleanBio, skills: skillList);
    if (!mounted) return;
    setState(() {
      _customDisplayName = cleanName;
      _avatarPath = tempAvatarPath;
      _developerBio = cleanBio;
      _developerSkills = skillList;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profil, foto & Lanyard berhasil diperbarui!'),
        backgroundColor: Color(0xFF0D9488),
      ),
    );
  }

  String _resolveDefaultName() {
    final authProvider = Provider.of<AuthProvider?>(context, listen: false);
    final emailFallback = authProvider?.savedEmail ?? _storedEmail;
    try {
      final user = authProvider?.user ?? FirebaseAuth.instance.currentUser;
      if (user != null) {
        if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
          return user.displayName!.trim();
        }
        if (user.email != null && user.email!.contains('@')) {
          final raw = user.email!.split('@').first;
          if (raw.isNotEmpty) return raw[0].toUpperCase() + raw.substring(1);
        }
      }
    } catch (_) {}
    if (emailFallback != null && emailFallback.contains('@')) {
      final raw = emailFallback.split('@').first;
      if (raw.isNotEmpty) return raw[0].toUpperCase() + raw.substring(1);
    }
    return 'Pengguna Baru';
  }

  Future<void> _showAstSecurityDialog() async {
    const options = [
      'Scan otomatis level ketat',
      'Scan standar (seimbang)',
      'Scan cepat (minimal)',
    ];
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Pengaturan Keamanan AST',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        children: options.map((opt) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, opt),
            child: Row(
              children: [
                Icon(
                  opt == _astSecurityLevel
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: const Color(0xFF0052CC),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(opt)),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (picked == null) return;
    await _localStorage.saveAstSecurityLevel(picked);
    if (!mounted) return;
    setState(() => _astSecurityLevel = picked);
  }

  Future<void> _showLanguageDialog() async {
    const options = [
      'Bahasa Indonesia (ID)',
      'English (US)',
    ];
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Bahasa Antarmuka',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        children: options.map((opt) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, opt),
            child: Row(
              children: [
                Icon(
                  opt == _appLanguage
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: const Color(0xFF0052CC),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(opt)),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (picked == null) return;
    await _localStorage.saveAppLanguage(picked);
    if (!mounted) return;
    setState(() => _appLanguage = picked);
  }

  void _showDocsSupportDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Dokumentasi & Dukungan Teknis',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CodeNecromancer v1.0.0\nDigital Code & Blueprint Marketplace',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Text(
              '• API CRUD: ${ApiConfig.baseUrl}\n'
              '• API Login: ${ApiConfig.googleLoginEndpoint}\n'
              '• Socket.IO: ${ApiConfig.socketServerUrl}',
              style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _navigateToTab(int index) {
    if (index == 3) return; // already on Profile
    Widget target;
    switch (index) {
      case 0:
        target = const HomeScreen();
        break;
      case 1:
        target = const WishlistScreen();
        break;
      case 2:
        target = const LibraryScreen();
        break;
      default:
        target = const HomeScreen();
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => target,
        transitionDuration: Duration.zero,
      ),
    );
  }

  Future<void> _handleSignOut() async {
    final authProvider = Provider.of<AuthProvider?>(context, listen: false);
    if (authProvider != null) {
      await authProvider.signOut();
    } else {
      await _localStorage.clearLoginSession();
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            const AppTopBar(),

            // Content Area
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Interactive 3D Lanyard Profile Badge (Navy & Blue CodeNecromancer)
                        _buildLanyardProfileSection(),
                        const SizedBox(height: 16),

                        // User Profile Completion & Quick Actions Card
                        _buildUserProfileCard(),
                        const SizedBox(height: 16),

                        // Stats Grid (2x2)
                        _buildStatsGrid(),
                        const SizedBox(height: 16),

                        // Panduan Memulai Card
                        _buildGettingStartedCard(),
                        const SizedBox(height: 20),

                        // Kredensial Pengembang Section
                        _buildDeveloperCredentialsSection(),
                        const SizedBox(height: 20),

                        // Keamanan & Preferensi Section
                        _buildSecurityPreferencesSection(),
                        const SizedBox(height: 16),

                        // Bottom Action Buttons
                        _buildBottomActionButtons(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Navigation Bar (Tab 3: Profile is active)
            BottomNavBar(
              currentIndex: 3,
              onTap: _navigateToTab,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanyardProfileSection() {
    String userName = 'Pengguna Baru';
    String userEmail = 'developer@codenecromancer.io';
    String memberId = 'CN-2026-0842';

    final authProvider = Provider.of<AuthProvider?>(context);
    final emailFallback = authProvider?.savedEmail ?? _storedEmail;

    try {
      final user = authProvider?.user ?? FirebaseAuth.instance.currentUser;
      if (user != null) {
        if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
          userName = user.displayName!.trim();
        } else if (user.email != null && user.email!.contains('@')) {
          final raw = user.email!.split('@').first;
          if (raw.isNotEmpty) {
            userName = raw[0].toUpperCase() + raw.substring(1);
          }
        }
        if (user.email != null && user.email!.trim().isNotEmpty) {
          userEmail = user.email!.trim();
        }
        if (user.uid.length >= 6) {
          memberId = 'CN-${user.uid.substring(0, 6).toUpperCase()}';
        }
      } else if (emailFallback != null && emailFallback.isNotEmpty) {
        userEmail = emailFallback;
        if (emailFallback.contains('@')) {
          final raw = emailFallback.split('@').first;
          if (raw.isNotEmpty) {
            userName = raw[0].toUpperCase() + raw.substring(1);
          }
        }
      }
    } catch (_) {
      if (emailFallback != null && emailFallback.isNotEmpty) {
        userEmail = emailFallback;
        if (emailFallback.contains('@')) {
          final raw = emailFallback.split('@').first;
          if (raw.isNotEmpty) {
            userName = raw[0].toUpperCase() + raw.substring(1);
          }
        }
      }
    }

    final String effectiveName =
        _customDisplayName.isNotEmpty ? _customDisplayName : userName;
    final String effectiveRole = _developerSkills.isNotEmpty
        ? _developerSkills.take(2).join(' · ')
        : (_storedRole ?? 'Verified Developer');

    return LanyardBadge(
      title: 'CodeNecromancer',
      subtitle: 'VERIFIED MEMBER · 2026',
      name: effectiveName,
      role: effectiveRole,
      description: _developerBio.isNotEmpty ? _developerBio : null,
      avatarPath: _avatarPath,
      email: userEmail,
      memberId: memberId,
      strapLabel: 'CODENECROMANCER',
      strapColor: const Color(0xFF0F172A),
      inkColor: const Color(0xFF3B82F6),
      cardColor: Colors.white,
      cardWidth: 210,
      height: 440,
      onEditProfile: _showBioSkillsDialog,
    );
  }

  Widget _buildUserProfileCard() {
    final percentInt = (_profileCompletion * 100).round();
    final remaining = 3 - _completedSteps;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 14,
                    color: Color(0xFF0052CC),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Kelengkapan Profil',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                '$percentInt%',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: remaining == 0
                      ? const Color(0xFF0D9488)
                      : const Color(0xFF0052CC),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _profileCompletion,
              minHeight: 6,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: AlwaysStoppedAnimation(
                remaining == 0
                    ? const Color(0xFF0D9488)
                    : const Color(0xFF0052CC),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            remaining == 0
                ? 'Profil lengkap! Status Publisher terverifikasi Anda kini aktif.'
                : 'Selesaikan $remaining langkah tersisa untuk mengaktifkan status Publisher terverifikasi.',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    final hasBpProvider =
        Provider.of<BlueprintProvider?>(context, listen: false) != null;

    return Column(
      children: [
        // Row 1: Dibeli & Diterbitkan (Selector<BlueprintProvider, int> sesuai Modul 13)
        Row(
          children: [
            Expanded(
              child: hasBpProvider
                  ? Selector<BlueprintProvider, int>(
                      selector: (_, p) => p.acquiredTitles.length,
                      builder: (_, acquiredCount, __) => _buildStatItem(
                        label: 'Dibeli',
                        icon: Icons.shopping_bag_outlined,
                        iconColor: const Color(0xFF0052CC),
                        mainValue: '$acquiredCount',
                        subText: 'Repos',
                      ),
                    )
                  : _buildStatItem(
                      label: 'Dibeli',
                      icon: Icons.shopping_bag_outlined,
                      iconColor: const Color(0xFF0052CC),
                      mainValue: '0',
                      subText: 'Repos',
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: hasBpProvider
                  ? Selector<BlueprintProvider, int>(
                      selector: (_, p) => p.blueprints.length,
                      builder: (_, publishedCount, __) => _buildStatItem(
                        label: 'Diterbitkan',
                        icon: Icons.inventory_2_outlined,
                        iconColor: const Color(0xFF00687A),
                        mainValue: '$publishedCount',
                        subText: 'Modul',
                      ),
                    )
                  : _buildStatItem(
                      label: 'Diterbitkan',
                      icon: Icons.inventory_2_outlined,
                      iconColor: const Color(0xFF00687A),
                      mainValue: '0',
                      subText: 'Modul',
                    ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Row 2: Skor Kepercayaan & Senioritas
        Row(
          children: [
            Expanded(
              child: _buildStatItem(
                label: 'Skor Kepercayaan',
                icon: Icons.shield_outlined,
                iconColor: _completedSteps == 3
                    ? const Color(0xFF0D9488)
                    : const Color(0xFF0052CC),
                mainValue: _trustRankLabel,
                subText: '${(_completedSteps * 100 / 3).round()}% Aktivitas',
                isFullWidthValue: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatItem(
                label: 'Senioritas',
                icon: Icons.calendar_today_outlined,
                iconColor: const Color(0xFF0052CC),
                mainValue: '2025',
                subText: 'Baru Gabung',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatItem({
    required String label,
    required IconData icon,
    required Color iconColor,
    required String mainValue,
    required String subText,
    bool isFullWidthValue = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (isFullWidthValue) ...[
            Text(
              mainValue,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subText,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.textSecondary,
              ),
            ),
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  mainValue,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    subText,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGettingStartedCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x05000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Rocket Icon
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PANDUAN MEMULAI',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0052CC),
                        letterSpacing: 0.8,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Bangun Reputasi Developer',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Lengkapi data dasar untuk mulai membeli, menjual arsitektur, dan menggunakan token CLI.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.rocket_launch_outlined,
                  size: 18,
                  color: Color(0xFF0052CC),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Step 1: Hubungkan Akun GitHub
          _buildGuideStep(
            icon: _hasGithub ? Icons.check_circle_rounded : Icons.code_rounded,
            iconBg: _hasGithub
                ? const Color(0xFFECFDF5)
                : const Color(0xFFF1F5F9),
            iconColor: _hasGithub
                ? const Color(0xFF0D9488)
                : const Color(0xFF0052CC),
            title: 'Hubungkan Akun GitHub',
            subtitle: _hasGithub
                ? 'Terhubung sebagai @$_githubUsername'
                : 'Tautkan GitHub untuk lencana verifikasi dev dan repo.',
            buttonText: _hasGithub ? 'Ubah' : 'Hubungkan',
            isPrimaryButton: !_hasGithub,
            onPressed: _showGithubDialog,
          ),
          const SizedBox(height: 10),

          // Step 2: Atur Dompet Payout
          _buildGuideStep(
            icon: _hasPayout
                ? Icons.check_circle_rounded
                : Icons.account_balance_wallet_outlined,
            iconBg: _hasPayout
                ? const Color(0xFFECFDF5)
                : const Color(0xFFF1F5F9),
            iconColor: _hasPayout
                ? const Color(0xFF0D9488)
                : const Color(0xFF00687A),
            title: 'Atur Dompet Payout',
            subtitle: _hasPayout
                ? '$_payoutMethod • $_payoutAccount'
                : 'Detail rekening atau vault kripto untuk menerima royalti kode.',
            buttonText: _hasPayout ? 'Ubah' : 'Atur',
            isPrimaryButton: false,
            onPressed: _showPayoutDialog,
          ),
          const SizedBox(height: 10),

          // Step 3: Bio & Keahlian Teknis
          _buildGuideStep(
            icon: _hasBioOrSkills
                ? Icons.check_circle_rounded
                : Icons.code_rounded,
            iconBg: _hasBioOrSkills
                ? const Color(0xFFECFDF5)
                : const Color(0xFFF1F5F9),
            iconColor: _hasBioOrSkills
                ? const Color(0xFF0D9488)
                : const Color(0xFF4338CA),
            title: 'Bio & Keahlian Teknis',
            subtitle: _hasBioOrSkills
                ? (_developerSkills.isNotEmpty
                    ? 'Stack: ${_developerSkills.join(', ')}'
                    : _developerBio)
                : 'Daftarkan stack bahasa (Rust, C++, Go) dan framework unggulan.',
            buttonText: _hasBioOrSkills ? 'Ubah' : 'Tambah',
            isPrimaryButton: false,
            onPressed: _showBioSkillsDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildGuideStep({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String buttonText,
    required bool isPrimaryButton,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 34,
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: isPrimaryButton
                    ? const Color(0xFF0052CC)
                    : const Color(0xFFDBEAFE),
                foregroundColor: isPrimaryButton
                    ? Colors.white
                    : const Color(0xFF1E293B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                elevation: 0,
              ),
              child: Text(
                buttonText,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isPrimaryButton
                      ? Colors.white
                      : const Color(0xFF1E293B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeveloperCredentialsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Kredensial Pengembang',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            SizedBox(width: 8),
            Text(
              'v2.4.0 Engine',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Card 1: Status GitHub (PrestigeExpandableCard)
        PrestigeExpandableCard(
          heroTag: 'profile-credential-github',
          eyebrow: 'KREDENSIAL GIT',
          title: 'Status GitHub',
          meta: <String>[
            _hasGithub ? '@$_githubUsername' : 'Belum ditautkan',
            'Validator Authorship',
          ],
          summary: _hasGithub
              ? 'Terhubung dengan akun GitHub @$_githubUsername sebagai validator authorship modul legacy.'
              : 'Identitas Git publik digunakan sebagai validator authorship modul legacy & akses repo private.',
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _hasGithub
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.alt_route_rounded,
              size: 18,
              color: _hasGithub
                  ? const Color(0xFF047857)
                  : AppColors.textPrimary,
            ),
          ),
          trailingBadge: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _hasGithub
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _hasGithub ? 'Terhubung' : 'Belum Terhubung',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _hasGithub
                    ? const Color(0xFF047857)
                    : const Color(0xFF64748B),
              ),
            ),
          ),
          cue: _hasGithub ? 'Kelola tautan GitHub' : 'Tautkan GitHub',
          footnote: _hasGithub ? 'Status: Aktif' : 'Langkah +25% Profil',
          sections: <ExpandableCardSection>[
            ExpandableCardSection(
              title: 'Status Koneksi Saat Ini',
              body: _hasGithub
                  ? 'Akun GitHub @$_githubUsername aktif dan tersimpan di SharedPreferences perangkat Anda.'
                  : 'Anda belum menautkan akun GitHub. Tautkan username GitHub untuk memverifikasi kepemilikan modul.',
            ),
            const ExpandableCardSection(
              title: 'Manfaat Verifikasi GitHub',
              items: <String>[
                'Lencana Verified Developer pada halaman Detail Blueprint.',
                'Sinkronisasi undangan kolaborator repositori private otomatis.',
                'Menambah +25% Kelengkapan Profil & menaikkan Skor Kepercayaan.',
              ],
            ),
          ],
          action: ExpandableCardAction(
            label: _hasGithub ? 'Ubah Username GitHub' : 'Tautkan GitHub Sekarang',
            backgroundColor: AppColors.primary,
            onPressed: _showGithubDialog,
          ),
        ),
        const SizedBox(height: 12),

        // Card 2: Dompet Pendapatan (PrestigeExpandableCard)
        PrestigeExpandableCard(
          heroTag: 'profile-credential-payout',
          eyebrow: 'ROYALTI PUBLISHER',
          title: 'Dompet Pendapatan',
          meta: <String>[
            _hasPayout ? _payoutMethod : 'Belum diatur',
            'Payout Otomatis',
          ],
          summary: _hasPayout
              ? 'Aktif: $_payoutMethod ($_payoutAccount). Siap menerima royalti penjualan blueprint.'
              : 'Diperlukan untuk menerima pendapatan publisher penjualan modul, blueprint, dan snippet.',
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _hasPayout
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.payments_outlined,
              size: 18,
              color: _hasPayout
                  ? const Color(0xFF047857)
                  : const Color(0xFF00687A),
            ),
          ),
          trailingBadge: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _hasPayout
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _hasPayout ? 'Aktif' : 'Nonaktif',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _hasPayout
                    ? const Color(0xFF047857)
                    : const Color(0xFF64748B),
              ),
            ),
          ),
          cue: _hasPayout
              ? 'Kelola rekening payout'
              : 'Konfigurasi rekening payout',
          footnote: _hasPayout ? 'Payout: $_payoutMethod' : 'Langkah +25% Profil',
          sections: <ExpandableCardSection>[
            ExpandableCardSection(
              title: 'Detail Rekening / Wallet',
              body: _hasPayout
                  ? 'Metode aktif: $_payoutMethod\nTujuan pencairan: $_payoutAccount'
                  : 'Belum ada rekening bank atau wallet kripto yang dikonfigurasi.',
            ),
            const ExpandableCardSection(
              title: 'Ketentuan Pencairan Royalti',
              items: <String>[
                'Mendukung transfer Bank lokal (BCA, BRI, Mandiri), E-Wallet, dan Crypto Vault.',
                'Data konfigurasi tersimpan secara persisten di perangkat Anda.',
                'Menambah +25% Kelengkapan Profil untuk aktivasi Publisher.',
              ],
            ),
          ],
          action: ExpandableCardAction(
            label: _hasPayout
                ? 'Ubah Rekening Payout'
                : 'Konfigurasi Rekening',
            backgroundColor: const Color(0xFF00687A),
            onPressed: _showPayoutDialog,
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityPreferencesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Keamanan & Preferensi',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              // Item 1: Pengaturan Keamanan AST
              _buildPreferenceItem(
                icon: Icons.shield_outlined,
                title: 'Pengaturan Keamanan AST',
                subtitle: _astSecurityLevel,
                trailing: const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
                onTap: _showAstSecurityDialog,
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),

              // Item 2: Tema Tampilan
              _buildPreferenceItem(
                icon: Icons.wb_sunny_outlined,
                title: 'Tema Tampilan',
                subtitle: 'Lazarus Precision Light',
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Aktif',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0052CC),
                    ),
                  ),
                ),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Tema Lazarus Precision Light aktif'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),

              // Item 3: Bahasa Antarmuka
              _buildPreferenceItem(
                icon: Icons.translate_outlined,
                title: 'Bahasa Antarmuka',
                subtitle: _appLanguage,
                trailing: const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
                onTap: _showLanguageDialog,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreferenceItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: const Color(0xFF0052CC)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionButtons() {
    final String roleLower = (_storedRole ?? '').toLowerCase();
    final bool isAdmin = roleLower.contains('admin');
    final bool isSeller = roleLower.contains('seller');

    return Column(
      children: [
        // Button 0: Aksi sesuai role (Admin / Seller / Buyer)
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            onPressed: () {
              if (isAdmin) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => const AdminDashboardScreen(),
                  ),
                );
              } else if (isSeller) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => const SellScreen(),
                  ),
                );
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RequestCodeScreen(),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isAdmin ? const Color(0xFF4F46E5) : AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            icon: Icon(
              isAdmin
                  ? Icons.admin_panel_settings_outlined
                  : isSeller
                      ? Icons.storefront_outlined
                      : Icons.code_rounded,
              size: 18,
            ),
            label: Text(
              isAdmin
                  ? 'Buka Admin Control Center'
                  : isSeller
                      ? 'Buka Seller Studio (Kelola Blueprint)'
                      : 'Ajukan Request Custom Blueprint',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Button 1: Dokumentasi & Dukungan Teknis
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: _showDocsSupportDialog,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            icon: const Icon(
              Icons.help_outline_rounded,
              size: 18,
              color: AppColors.textPrimary,
            ),
            label: const Text(
              'Dokumentasi & Dukungan Teknis',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Button 2: Keluar dari Akun (Sign Out)
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: _handleSignOut,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            icon: const Icon(
              Icons.logout_rounded,
              size: 18,
              color: Color(0xFFDC2626),
            ),
            label: const Text(
              'Keluar dari Akun (Sign Out)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFFDC2626),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
