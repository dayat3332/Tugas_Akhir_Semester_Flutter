import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/api_config.dart';
import '../../constants/app_assets.dart';
import '../../ip_detail_screen.dart';
import '../../models/blueprint_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/blueprint_provider.dart';
import '../../services/local_storage_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/liquid_glass_tab_bar.dart';
import '../blueprint_form_screen.dart';
import '../buyer/home_screen.dart';
import '../login_screen.dart';
import '../profile_screen.dart';
import '../realtime_announcement_screen.dart';

/// Halaman khusus Role Admin (`admin@codenecromancer.io`):
/// Admin Control Center dengan 3 tab: Overview, Moderasi AST & CRUD, serta Sistem.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final LocalStorageService _localStorage = LocalStorageService();
  int _tabIndex = 0;
  String _moderationFilter = 'Semua';

  static const List<LiquidGlassTabItem> _adminTabs = <LiquidGlassTabItem>[
    LiquidGlassTabItem(
      id: 'overview',
      label: 'Overview',
      icon: Icons.dashboard_outlined,
    ),
    LiquidGlassTabItem(
      id: 'moderation',
      label: 'Moderasi',
      icon: Icons.verified_user_outlined,
    ),
    LiquidGlassTabItem(
      id: 'system',
      label: 'Sistem',
      icon: Icons.dns_outlined,
    ),
    LiquidGlassTabItem(
      id: 'profile',
      label: 'Profile',
      icon: Icons.person_outline_rounded,
    ),
  ];

  void _onAdminTabTap(int idx) {
    if (idx == 3) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          pageBuilder: (_, __, ___) => const ProfileScreen(),
          transitionDuration: Duration.zero,
        ),
      );
      return;
    }
    setState(() => _tabIndex = idx);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = Provider.of<BlueprintProvider?>(context, listen: false);
      if (provider != null &&
          provider.blueprints.isEmpty &&
          !provider.isLoading) {
        provider.loadBlueprints();
      }
    });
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
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  void _showConfigureIpDialog(BuildContext parentContext) {
    final provider = parentContext.read<BlueprintProvider>();
    final TextEditingController controller =
        TextEditingController(text: ApiConfig.host);
    showDialog<void>(
      context: parentContext,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Konfigurasi Host Server',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Gunakan 10.0.2.2 untuk Emulator, 127.0.0.1 untuk adb reverse, atau IP Wi-Fi laptop untuk HP fisik.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Host / IP Address',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              provider.resetApiHost();
            },
            child: const Text('Reset Default'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              provider.updateApiHost(controller.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleAstVerification(
    BuildContext ctx,
    BlueprintModel bp,
  ) async {
    final updated = bp.copyWith(isVerified: !bp.isVerified);
    final success =
        await ctx.read<BlueprintProvider>().updateBlueprint(updated);
    if (!ctx.mounted) return;
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (updated.isVerified
                  ? '"${bp.title}" disetujui (AST Verified 100%)'
                  : '"${bp.title}" dikembalikan ke antrean audit')
              : 'Gagal memperbarui status AST ke database',
        ),
        backgroundColor:
            success ? const Color(0xFF0D9488) : const Color(0xFFE11D48),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext ctx, BlueprintModel bp) async {
    final bool? confirm = await showDialog<bool>(
      context: ctx,
      builder: (BuildContext dCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Blueprint (Admin)',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Hapus "${bp.title}" secara permanen dari MySQL database?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true && ctx.mounted) {
      final success =
          await ctx.read<BlueprintProvider>().deleteBlueprint(bp.id);
      if (!ctx.mounted) return;
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Blueprint "${bp.title}" berhasil dihapus'
                : 'Gagal menghapus blueprint dari database',
          ),
          backgroundColor:
              success ? const Color(0xFF0D9488) : const Color(0xFFE11D48),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BlueprintProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _buildAdminHeader(context),
            Expanded(
              child: RefreshIndicator(
                onRefresh: provider.loadBlueprints,
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: _tabIndex == 0
                          ? _buildOverviewTab(context, provider)
                          : _tabIndex == 1
                              ? _buildModerationTab(context, provider)
                              : _buildSystemTab(context, provider),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: LiquidGlassTabBar(
                  items: _adminTabs,
                  currentIndex: _tabIndex,
                  onTap: _onAdminTabTap,
                  activeColor: AppColors.primary,
                  inactiveColor: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
        ),
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              AppAssets.logo,
              width: 34,
              height: 34,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Admin Studio',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'CodeNecromancer Administrator',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Konfigurasi IP Docker',
            onPressed: () => _showConfigureIpDialog(context),
            icon: const Icon(
              Icons.settings_ethernet_rounded,
              size: 22,
              color: AppColors.primary,
            ),
          ),
          IconButton(
            tooltip: 'Pengumuman Realtime',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RealtimeAnnouncementScreen(),
                ),
              );
            },
            icon: const Icon(
              Icons.notifications_outlined,
              size: 23,
              color: AppColors.textPrimary,
            ),
          ),
          GestureDetector(
            onTap: () => _onAdminTabTap(3),
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF0052CC),
              ),
              child: const Center(
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageHeading({
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 10),
          trailing,
        ],
      ],
    );
  }

  Widget _buildDockerStatusCard(
    BuildContext context,
    BlueprintProvider provider,
  ) {
    final bool isConnected = provider.isBackendConnected;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isConnected ? const Color(0xFFF0FDF4) : const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              isConnected ? const Color(0xFFBBF7D0) : const Color(0xFFFECDD3),
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isConnected
                ? Icons.check_circle_rounded
                : Icons.warning_amber_rounded,
            color:
                isConnected ? const Color(0xFF16A34A) : const Color(0xFFE11D48),
            size: 24,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isConnected
                      ? 'Docker MySQL Backend Terhubung'
                      : 'Docker Backend Belum Terhubung',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isConnected
                        ? const Color(0xFF15803D)
                        : const Color(0xFFBE123C),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Endpoint: ${ApiConfig.baseUrl}',
                  style: TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: isConnected
                        ? const Color(0xFF166534)
                        : const Color(0xFF9F1239),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang koneksi',
            onPressed: provider.loadBlueprints,
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context, BlueprintProvider provider) {
    final List<BlueprintModel> all = provider.blueprints;
    final int verifiedCount =
        all.where((BlueprintModel b) => b.isVerified).length;
    final int pendingCount = all.length - verifiedCount;
    final double verifiedRatio =
        all.isEmpty ? 0.0 : verifiedCount / all.length;
    final int totalValuation = all.fold<int>(
      0,
      (int sum, BlueprintModel b) =>
          sum + CurrencyFormatter.parseAmount(b.price),
    );

    // Hitung distribusi Tech Stack untuk analitik Admin
    final Map<String, int> stackCounts = <String, int>{};
    for (final BlueprintModel bp in all) {
      stackCounts[bp.stackLabel] = (stackCounts[bp.stackLabel] ?? 0) + 1;
    }
    final List<MapEntry<String, int>> sortedStacks = stackCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildPageHeading(
          title: 'Dasbor Administrator',
          subtitle: 'Analitik ekosistem, audit AST, & kontrol layanan',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: provider.isBackendConnected
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: provider.isBackendConnected
                    ? const Color(0xFFBBF7D0)
                    : const Color(0xFFFECDD3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: provider.isBackendConnected
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFE11D48),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  provider.isBackendConnected ? 'MySQL Live' : 'Offline',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: provider.isBackendConnected
                        ? const Color(0xFF15803D)
                        : const Color(0xFFBE123C),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Kartu Kesehatan Audit AST (Khas Admin)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  const Text(
                    'Indeks Kelulusan Audit AST',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${(verifiedRatio * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: verifiedRatio,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFF1F5F9),
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '$verifiedCount dari ${all.length} blueprint lolos audit keamanan AST • Valuasi total ${CurrencyFormatter.formatAmount(totalValuation)}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2x2 Metrics Grid
        Row(
          children: <Widget>[
            Expanded(
              child: _AdminStatTile(
                label: 'Total Blueprint',
                value: '${all.length}',
                icon: Icons.layers_rounded,
                accent: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AdminStatTile(
                label: 'AST Verified',
                value: '$verifiedCount',
                icon: Icons.verified_rounded,
                accent: const Color(0xFF0D9488),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _AdminStatTile(
                label: 'Butuh Audit',
                value: '$pendingCount',
                icon: Icons.pending_actions_rounded,
                accent: const Color(0xFFD97706),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AdminStatTile(
                label: 'Valuasi Katalog',
                value: CurrencyFormatter.formatAmount(totalValuation),
                icon: Icons.account_balance_rounded,
                accent: AppColors.primary,
                compactValue: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Distribusi Tech Stack (Analitik Khusus Admin)
        if (sortedStacks.isNotEmpty) ...<Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Distribusi Tech Stack Katalog',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ...sortedStacks.map((MapEntry<String, int> entry) {
                  final double ratio =
                      all.isEmpty ? 0 : entry.value / all.length;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              entry.key,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${entry.value} modul (${(ratio * 100).round()}%)',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],

        const Text(
          'Kontrol Cepat Administrator',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        _AdminActionTile(
          icon: Icons.campaign_rounded,
          color: AppColors.primary,
          title: 'Broadcast Pengumuman Realtime',
          subtitle: 'Kirim notifikasi ke semua Buyer & Seller via Socket.IO',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RealtimeAnnouncementScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _AdminActionTile(
          icon: Icons.verified_user_outlined,
          color: const Color(0xFF0D9488),
          title: 'Buka Antrean Moderasi AST',
          subtitle: 'Setujui atau tinjau kelayakan source code publisher',
          onTap: () => setState(() => _tabIndex = 1),
        ),
        const SizedBox(height: 10),
        _AdminActionTile(
          icon: Icons.explore_outlined,
          color: const Color(0xFF4338CA),
          title: 'Pratinjau Marketplace Buyer',
          subtitle: 'Lihat tampilan katalog publik yang diakses pembeli',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildModerationTab(BuildContext context, BlueprintProvider provider) {
    final List<BlueprintModel> all = provider.blueprints;
    final List<BlueprintModel> items = _moderationFilter == 'AST Verified'
        ? all.where((BlueprintModel b) => b.isVerified).toList()
        : _moderationFilter == 'Butuh Audit'
            ? all.where((BlueprintModel b) => !b.isVerified).toList()
            : all;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildPageHeading(
          title: 'Antrean Moderasi AST',
          subtitle: 'Tinjau kelayakan keamanan & status verifikasi aset',
        ),
        const SizedBox(height: 14),

        // Filter Chip khusus Admin
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <String>['Semua', 'AST Verified', 'Butuh Audit']
              .map((String label) {
            final bool selected = _moderationFilter == label;
            return ChoiceChip(
              label: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
              selected: selected,
              selectedColor: AppColors.primary,
              backgroundColor: Colors.white,
              side: BorderSide(
                color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
              ),
              onSelected: (_) => setState(() => _moderationFilter = label),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        if (provider.isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          )
        else
          ...items.map((BlueprintModel bp) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: AppSvgIcon(
                          assetName: bp.stackSvg,
                          width: 22,
                          height: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              bp.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${bp.author} • ${bp.price}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: bp.isVerified
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          bp.isVerified ? 'AST Verified' : 'In Audit',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: bp.isVerified
                                ? const Color(0xFF047857)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: <Widget>[
                      TextButton.icon(
                        onPressed: () => _toggleAstVerification(context, bp),
                        icon: Icon(
                          bp.isVerified
                              ? Icons.unpublished_outlined
                              : Icons.verified_outlined,
                          size: 16,
                          color: bp.isVerified
                              ? const Color(0xFFD97706)
                              : const Color(0xFF0D9488),
                        ),
                        label: Text(
                          bp.isVerified ? 'Tandai Audit' : 'Setujui AST',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: bp.isVerified
                                ? const Color(0xFFD97706)
                                : const Color(0xFF0D9488),
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => IPDetailScreen(
                                title: bp.title,
                                author: bp.author,
                                price: bp.price,
                                blueprint: bp,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('Detail', style: TextStyle(fontSize: 12)),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final updated = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute<bool>(
                              builder: (_) => BlueprintFormScreen(blueprint: bp),
                            ),
                          );
                          if (updated == true && context.mounted) {
                            context.read<BlueprintProvider>().loadBlueprints();
                          }
                        },
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit', style: TextStyle(fontSize: 12)),
                      ),
                      TextButton.icon(
                        onPressed: () => _confirmDelete(context, bp),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: Color(0xFFE11D48),
                        ),
                        label: const Text(
                          'Hapus',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFE11D48),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSystemTab(BuildContext context, BlueprintProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildPageHeading(
          title: 'Sistem & Server',
          subtitle: 'Konfigurasi endpoint Docker REST API & Socket.IO',
        ),
        const SizedBox(height: 16),
        _buildDockerStatusCard(context, provider),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Konfigurasi Infrastruktur Backend',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _EndpointRow(label: 'Host Aktif', value: ApiConfig.host),
              _EndpointRow(label: 'CRUD API', value: ApiConfig.baseUrl),
              _EndpointRow(
                label: 'Google Login API',
                value: ApiConfig.googleLoginEndpoint.toString(),
              ),
              _EndpointRow(
                label: 'Socket.IO Server',
                value: ApiConfig.socketServerUrl,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showConfigureIpDialog(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.settings_ethernet_rounded, size: 18),
                  label: const Text('Ubah Host / IP Server'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: _handleSignOut,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFFECACA)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text(
              'Keluar dari Sesi Admin (Sign Out)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminStatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final bool compactValue;

  const _AdminStatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.compactValue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Icon(icon, size: 17, color: accent),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compactValue ? 15 : 22,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AdminActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EndpointRow extends StatelessWidget {
  final String label;
  final String value;

  const _EndpointRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontFamily: 'monospace',
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
