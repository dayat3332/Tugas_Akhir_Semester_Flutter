import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../constants/app_assets.dart';
import '../../ip_detail_screen.dart';
import '../../models/blueprint_model.dart';
import '../../navigation/bottom_nav_bar.dart';
import '../../providers/blueprint_provider.dart';
import '../../utils/currency_formatter.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/prestige_expandable_card.dart';
import '../profile_screen.dart';
import 'home_screen.dart';
import 'wishlist_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  void _navigateToTab(int index) {
    if (index == 2) return; // already on Library
    Widget target;
    switch (index) {
      case 0:
        target = const HomeScreen();
        break;
      case 1:
        target = const WishlistScreen();
        break;
      case 3:
        target = const ProfileScreen();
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

  @override
  Widget build(BuildContext context) {
    final hasProvider =
        Provider.of<BlueprintProvider?>(context, listen: false) != null;

    Widget buildContent(List<BlueprintModel> acquired) {
      final totalValuation = acquired.fold<int>(
        0,
        (sum, bp) => sum + CurrencyFormatter.parseAmount(bp.price),
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildHeader(),
          const SizedBox(height: 18),

          // 3 Stat Boxes Row (menggunakan Selector bila Provider tersedia)
          _buildStatBoxesRow(
            repoCount: acquired.length,
            totalValuation: totalValuation,
            hasProvider: hasProvider,
          ),
          const SizedBox(height: 18),

          // Daftar Repositori Dimiliki atau Empty Brankas Grimoire Card
          if (acquired.isEmpty)
            _buildEmptyGrimoireCard()
          else
            _buildAcquiredList(acquired),
          const SizedBox(height: 18),

          // Cara Kerja Grimoire Guide Card
          _buildGrimoireGuideCard(),
          const SizedBox(height: 16),

          // Guarantee Notice
          _buildGuaranteeNotice(),
          const SizedBox(height: 24),
        ],
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            AppTopBar(
              onProfileTap: () => _navigateToTab(3),
            ),

            // Content Area
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: hasProvider
                        ? Consumer<BlueprintProvider>(
                            builder: (context, provider, _) =>
                                buildContent(provider.acquiredBlueprints),
                          )
                        : buildContent(const []),
                  ),
                ),
              ),
            ),

            // Bottom Navigation Bar (Tab 2: Library is active)
            BottomNavBar(
              currentIndex: 2,
              onTap: _navigateToTab,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAcquiredList(List<BlueprintModel> acquired) {
    return Column(
      children: acquired.map((bp) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PrestigeExpandableCard(
            heroTag: 'library-bp-${bp.id}-${bp.title}',
            eyebrow: 'LISENSI AKTIF • ${bp.stackLabel.toUpperCase()}',
            title: bp.title,
            meta: <String>[bp.author, bp.price],
            summary: bp.description.isNotEmpty
                ? bp.description
                : 'Akses repositori produksi penuh & unduhan bundle .zip siap digunakan.',
            leading: Container(
              width: 42,
              height: 42,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: AppSvgIcon(assetName: bp.stackSvg, width: 24, height: 24),
            ),
            trailingBadge: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Verified',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF047857),
                ),
              ),
            ),
            cue: 'Buka brankas kode',
            footnote: 'Hak IP Komersial Penuh',
            sections: <ExpandableCardSection>[
              ExpandableCardSection(
                title: 'Ringkasan Lisensi',
                body: bp.getLicenseSummary(),
              ),
              const ExpandableCardSection(
                title: 'Akses yang Tersedia',
                items: <String>[
                  'Unduh bundle source code .zip siap deploy',
                  'Undangan kolaborator repositori private GitHub',
                  'Pembaruan patch keamanan & upgrade seumur hidup',
                ],
              ),
            ],
            action: ExpandableCardAction(
              label: 'Buka Detail Blueprint',
              backgroundColor: const Color(0xFF047857),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => IPDetailScreen(
                      title: bp.title,
                      author: bp.author,
                      price: bp.price,
                      blueprint: bp,
                    ),
                  ),
                );
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const AppSvgIcon(
              assetName: AppAssets.pustaka,
              width: 22,
              height: 20,
              color: Color(0xFF0052CC),
            ),
            const Text(
              'Pustaka Repositori',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Brankas kode produksi yang lunas dibeli. Akses download .zip dan repositori GitHub resmi akan otomatis terbuka di sini setelah transaksi selesai.',
          style: TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildStatBoxesRow({
    required int repoCount,
    required int totalValuation,
    required bool hasProvider,
  }) {
    return Row(
      children: [
        // Box 1: Repositori (Selector<BlueprintProvider, int> sesuai Modul 13)
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Repositori',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(width: 4),
                    AppSvgIcon(
                      assetName: AppAssets.repo,
                      width: 13,
                      height: 13,
                      color: Color(0xFF64748B),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (hasProvider)
                  Selector<BlueprintProvider, int>(
                    selector: (_, p) => p.acquiredBlueprints.length,
                    builder: (_, count, __) => Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                  )
                else
                  Text(
                    '$repoCount',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                const SizedBox(height: 2),
                const Text(
                  'Dimiliki',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Box 2: Aset Kode
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Aset Kode',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SizedBox(width: 4),
                    AppSvgIcon(
                      assetName: AppAssets.asetKode,
                      width: 13,
                      height: 13,
                      color: Color(0xFF64748B),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.formatAmount(totalValuation),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Valuasi',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Box 3: GitHub
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                    const Expanded(
                      child: Text(
                        'GitHub',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const AppSvgIcon(
                      assetName: AppAssets.gitBelumAda,
                      width: 13,
                      height: 13,
                      color: Color(0xFF00687A),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Offline',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Sync Belum Aktif',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyGrimoireCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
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
        children: [
          // Illustration Stack: circle with open book and lock badge
          SizedBox(
            width: 88,
            height: 88,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: AppSvgIcon(
                      assetName: AppAssets.book,
                      width: 32,
                      height: 24,
                      color: Color(0xFF004AC6),
                    ),
                  ),
                ),
                // Lock badge at bottom right of book
                Positioned(
                  bottom: 10,
                  right: 12,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: Color(0xFF004AC6),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: AppSvgIcon(
                        assetName: AppAssets.look,
                        width: 9,
                        height: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Title
          const Text(
            'Brankas Grimoire Anda Masih\nKosong',
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // Description
          const Text(
            'Anda belum membeli blueprint atau source code arsitektur apapun. Semua repositori yang Anda beli akan mendapatkan akses download .zip instan, undangan kolaborator GitHub seumur hidup, dan audit kode AST terverifikasi.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Button 1: Jelajahi Blueprint di Marketplace
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () {
                _navigateToTab(0);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF004AC6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              icon: const AppSvgIcon(
                assetName: AppAssets.jelajah,
                width: 17,
                height: 17,
                color: Colors.white,
              ),
              label: const Text(
                'Jelajahi Blueprint di Marketplace',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Button 2: Cek Wishlist Proyek Tersimpan
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () {
                _navigateToTab(1);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF1F5FD),
                foregroundColor: const Color(0xFF1E293B),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              icon: const AppSvgIcon(
                assetName: AppAssets.simpan,
                width: 12,
                height: 15,
                color: Color(0xFF004AC6),
              ),
              label: const Text(
                'Cek Wishlist Proyek Tersimpan',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrimoireGuideCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8FE),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              const AppSvgIcon(
                assetName: AppAssets.tandaTanya,
                width: 16,
                height: 16,
                color: Color(0xFF00687A),
              ),
              const Expanded(
                child: Text(
                  'Bagaimana Cara Kerja Grimoire?',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Step 1: Beli Blueprint
          _buildStepRow(
            number: '1',
            title: 'Beli Blueprint',
            subtitle:
                'Pilih arsitektur teruji, lakukan pembayaran instan dalam Rupiah via QRIS atau Virtual Account.',
          ),
          const SizedBox(height: 14),

          // Step 2: Akses Otomatis
          _buildStepRow(
            number: '2',
            title: 'Akses Otomatis',
            subtitle:
                'Tombol unduh bundle .zip dan undangan hak akses repositori private GitHub langsung aktif tanpa verifikasi manual.',
          ),
          const SizedBox(height: 14),

          // Step 3: Update Seumur Hidup
          _buildStepRow(
            number: '3',
            title: 'Update Seumur Hidup',
            subtitle:
                'Terima sync perbaikan bug, patch keamanan, dan upgrade framework versi terbaru dari author secara gratis selamanya.',
          ),
        ],
      ),
    );
  }

  Widget _buildStepRow({
    required String number,
    required String title,
    required String subtitle,
  }) {
    return PrestigeExpandableCard(
      heroTag: 'library-guide-step-$number',
      eyebrow: 'LANGKAH $number',
      title: title,
      summary: subtitle,
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFEFF6FF),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFDBEAFE)),
        ),
        child: Center(
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0052CC),
            ),
          ),
        ),
      ),
      cue: 'Lihat detail langkah',
      footnote: 'Grimoire Vault Flow',
      sections: <ExpandableCardSection>[
        ExpandableCardSection(
          title: 'Tahap $number — $title',
          body: subtitle,
        ),
        const ExpandableCardSection(
          title: 'Jaminan CodeNecromancer',
          items: <String>[
            'Audit statis AST otomatis bebas kerentanan kritis.',
            'Lisensi komersial & dokumentasi deploy lengkap.',
          ],
        ),
      ],
      action: ExpandableCardAction(
        label: 'Jelajahi Marketplace',
        backgroundColor: AppColors.primary,
        onPressed: () => _navigateToTab(0),
      ),
    );
  }

  Widget _buildGuaranteeNotice() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.shield_outlined,
          size: 16,
          color: Color(0xFF0052CC),
        ),
        const SizedBox(width: 6),
        const Expanded(
          child: Text(
            'Transaksi bergaransi & source code diaudit otomatis oleh CodeNecromancer.',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF475569),
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
