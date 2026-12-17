import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'constants/app_assets.dart';
import 'models/blueprint_model.dart';
import 'providers/blueprint_provider.dart';
import 'services/blueprint_service.dart';
import 'screens/blueprint_form_screen.dart';
import 'widgets/depot_acquire_button.dart';

class IPDetailScreen extends StatefulWidget {
  final String title;
  final String author;
  final String price;
  final BlueprintModel? blueprint;

  const IPDetailScreen({
    super.key,
    required this.title,
    required this.author,
    required this.price,
    this.blueprint,
  });

  @override
  State<IPDetailScreen> createState() => _IPDetailScreenState();
}

class _IPDetailScreenState extends State<IPDetailScreen> {
  bool _localBookmarked = false;
  bool _localAcquired = false;
  bool _descExpanded = false;
  int _currentImageIndex = 0;
  late BlueprintModel? _blueprint;
  late final PageController _galleryController;

  @override
  void initState() {
    super.initState();
    _blueprint = widget.blueprint;
    _galleryController = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  String get _currentTitle => _blueprint?.title ?? widget.title;

  void _toggleBookmark(BlueprintProvider? provider) {
    if (provider != null) {
      provider.toggleBookmark(_currentTitle);
    } else {
      setState(() {
        _localBookmarked = !_localBookmarked;
      });
    }
  }

  void _toggleAcquireIP(BlueprintProvider? provider) {
    if (provider != null) {
      provider.toggleAcquireIP(_currentTitle);
    } else {
      setState(() {
        _localAcquired = !_localAcquired;
      });
    }
  }

  void _shareBlueprint(String title, String price) {
    Clipboard.setData(
      ClipboardData(text: 'CodeNecromancer Blueprint: $title ($price)'),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Info blueprint disalin ke clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _editBlueprint() async {
    if (_blueprint == null) return;
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BlueprintFormScreen(blueprint: _blueprint),
      ),
    );
    if (updated == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _deleteBlueprint() async {
    if (_blueprint == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Hapus Blueprint',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Yakin ingin menghapus "${_blueprint!.title}" dari Docker database?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      final provider = Provider.of<BlueprintProvider?>(context, listen: false);
      final success = provider != null
          ? await provider.deleteBlueprint(_blueprint!.id)
          : await BlueprintService().deleteBlueprint(_blueprint!.id);
      if (!mounted) return;
      Navigator.pop(context); // tutup dialog loading
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Blueprint berhasil dihapus'),
            backgroundColor: Color(0xFF0D9488),
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menghapus blueprint dari Docker database'),
            backgroundColor: Color(0xFFE11D48),
          ),
        );
      }
    }
  }

  List<_GallerySlideData> _slidesForStack(String stackLabel) {
    final lower = stackLabel.toLowerCase();
    if (lower.contains('laravel') ||
        lower.contains('fastapi') ||
        lower.contains('python')) {
      return const [
        _GallerySlideData(
          url:
              'https://images.unsplash.com/photo-1555066931-4365d14bab8c?auto=format&fit=crop&w=1080&q=80',
          label: 'Core API & Service Architecture',
          gradient: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF7F1D1D)],
          icon: Icons.dns_rounded,
        ),
        _GallerySlideData(
          url:
              'https://images.unsplash.com/photo-1629654297299-c8506221ca97?auto=format&fit=crop&w=1080&q=80',
          label: 'Automated AST Security Audit',
          gradient: [Color(0xFF111827), Color(0xFF1E3A8A)],
          icon: Icons.terminal_rounded,
        ),
        _GallerySlideData(
          url:
              'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?auto=format&fit=crop&w=1080&q=80',
          label: 'Dockerized Production Pipeline',
          gradient: [Color(0xFF0B1120), Color(0xFF065F46)],
          icon: Icons.storage_rounded,
        ),
      ];
    }

    if (lower.contains('flutter') || lower.contains('mobile')) {
      return const [
        _GallerySlideData(
          url:
              'https://images.unsplash.com/photo-1551650975-87deedd944c3?auto=format&fit=crop&w=1080&q=80',
          label: 'Native UI & State Architecture',
          gradient: [Color(0xFF0F172A), Color(0xFF1D4ED8)],
          icon: Icons.phone_android_rounded,
        ),
        _GallerySlideData(
          url:
              'https://images.unsplash.com/photo-1517694712202-14dd9538aa97?auto=format&fit=crop&w=1080&q=80',
          label: 'Modular Widgets & Clean Code',
          gradient: [Color(0xFF1E1B4B), Color(0xFF312E81)],
          icon: Icons.widgets_rounded,
        ),
        _GallerySlideData(
          url:
              'https://images.unsplash.com/photo-1526374965328-7f61d4dc18c5?auto=format&fit=crop&w=1080&q=80',
          label: '100% AST Verified Repository',
          gradient: [Color(0xFF020617), Color(0xFF0F766E)],
          icon: Icons.verified_user_rounded,
        ),
      ];
    }

    return const [
      _GallerySlideData(
        url:
            'https://images.unsplash.com/photo-1461749280684-dccba630e2f6?auto=format&fit=crop&w=1080&q=80',
        label: 'Full-Stack Production Blueprint',
        gradient: [Color(0xFF0F172A), Color(0xFF1E40AF)],
        icon: Icons.code_rounded,
      ),
      _GallerySlideData(
        url:
            'https://images.unsplash.com/photo-1504639725590-34d0984388bd?auto=format&fit=crop&w=1080&q=80',
        label: 'Component System & Dashboard',
        gradient: [Color(0xFF111827), Color(0xFF4338CA)],
        icon: Icons.dashboard_customize_rounded,
      ),
      _GallerySlideData(
        url:
            'https://images.unsplash.com/photo-1550751827-4bd374c3f58b?auto=format&fit=crop&w=1080&q=80',
        label: 'NecroEngine AST Guarantee',
        gradient: [Color(0xFF090D16), Color(0xFF047857)],
        icon: Icons.shield_rounded,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<BlueprintProvider?>(context);
    final title = _currentTitle;
    final author = _blueprint?.author ?? widget.author;
    final price = _blueprint?.price ?? widget.price;
    final stackLabel = _blueprint?.stackLabel ?? 'Full-Stack';
    final isVerified = _blueprint?.isVerified ?? true;
    final isBookmarked =
        provider != null ? provider.isBookmarked(title) : _localBookmarked;
    final isAcquired =
        provider != null ? provider.isAcquired(title) : _localAcquired;
    final description = (_blueprint != null && _blueprint!.description.isNotEmpty)
        ? _blueprint!.description
        : 'Arsitektur source code siap produksi berbasis $stackLabel oleh $author. Dilengkapi struktur modular, dokumentasi deployment Docker, dan lolos audit keamanan statis Abstract Syntax Tree (AST) untuk akuisisi hak komersial penuh.';

    final slides = _slidesForStack(stackLabel);
    final relatedBlueprints = provider != null
        ? provider.blueprints
            .where((b) => b.title != title)
            .take(4)
            .toList()
        : const <BlueprintModel>[];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 18,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(
          'Detail Blueprint & IP',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        actions: [
          if (_blueprint != null && _blueprint!.id > 0) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              tooltip: 'Edit Blueprint',
              onPressed: _editBlueprint,
            ),
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFE11D48),
              ),
              tooltip: 'Hapus Blueprint',
              onPressed: _deleteBlueprint,
            ),
          ],
          IconButton(
            onPressed: () => _toggleBookmark(provider),
            tooltip: 'Bookmark Blueprint',
            icon: Icon(
              isBookmarked
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: isBookmarked
                  ? const Color(0xFFE11D48)
                  : AppColors.textSecondary,
            ),
          ),
          IconButton(
            onPressed: () => _shareBlueprint(title, price),
            tooltip: 'Bagikan',
            icon: const Icon(
              Icons.share_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 4),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Breadcrumbs Navigation (terinspirasi ProductDetailPage)
                  _buildBreadcrumbs(stackLabel, title),
                  const SizedBox(height: 14),

                  // 2. Interactive Blueprint Preview Gallery + Indicators
                  _buildPreviewGallery(
                    slides: slides,
                    stackLabel: stackLabel,
                    isVerified: isVerified,
                  ),
                  const SizedBox(height: 20),

                  // 3. Main Product Card (Title, Valuation, CTA Buttons, Tags, Description, Publisher)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Valuation + Instant IP transfer note (ganti "shipping" jadi kontekstual)
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.end,
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Text(
                              price,
                              style: const TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                                letterSpacing: -0.6,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Full IP • Instant Repo',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF047857),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Action Buttons: Depot Animated CTA (Acquire IP -> IP Acquired) + Bookmark
                        Column(
                          children: [
                            DepotAcquireButton(
                              label: 'Acquire IP',
                              doneLabel: 'IP Acquired',
                              height: 56,
                              isAcquired: isAcquired,
                              onToggleAcquired: () =>
                                  _toggleAcquireIP(provider),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: OutlinedButton.icon(
                                onPressed: () => _toggleBookmark(provider),
                                icon: Icon(
                                  isBookmarked
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  isBookmarked
                                      ? 'Tersimpan di Wishlist'
                                      : 'Simpan ke Wishlist (Bookmark)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: isBookmarked
                                      ? const Color(0xFFFEF3C7)
                                      : Colors.white,
                                  foregroundColor: isBookmarked
                                      ? const Color(0xFFB45309)
                                      : AppColors.textPrimary,
                                  side: BorderSide(
                                    color: isBookmarked
                                        ? const Color(0xFFF59E0B)
                                        : const Color(0xFFCBD5E1),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Tech Spec Tags (adaptasi dari ProductTag badges)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _SpecPillBadge(
                              icon: Icons.layers_rounded,
                              label: stackLabel,
                            ),
                            _SpecPillBadge(
                              icon: Icons.verified_rounded,
                              label: isVerified ? 'AST 100%' : 'In Review',
                            ),
                            const _SpecPillBadge(
                              icon: Icons.gavel_rounded,
                              label: 'Commercial IP',
                            ),
                            const _SpecPillBadge(
                              icon: Icons.rocket_launch_rounded,
                              label: 'Docker Ready',
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Description + Read more toggle
                        const Text(
                          'Ringkasan Arsitektur',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          description,
                          maxLines: _descExpanded ? null : 3,
                          overflow: _descExpanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _descExpanded = !_descExpanded),
                          child: Text(
                            _descExpanded
                                ? 'Sembunyikan'
                                : 'Baca selengkapnya',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // NecroEngine AST Guarantee Strip (aksen kiri biar beda dari template)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(14),
                            border: const Border(
                              left: BorderSide(
                                color: AppColors.primary,
                                width: 3.5,
                              ),
                            ),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppSvgIcon(
                                assetName: AppAssets.helt,
                                width: 19,
                                height: 19,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'NecroEngine AST Guarantee',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Bebas kerentanan kritis, struktur AST terverifikasi, lengkap dengan panduan deploy & transfer hak cipta.',
                                      style: TextStyle(
                                        fontSize: 12.2,
                                        color: AppColors.textSecondary,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Divider + Publisher / Seller Info (terinspirasi ProductDetailPage)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 18),
                          child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                        ),
                        _buildPublisherRow(author),
                      ],
                    ),
                  ),

                  // 4. Related Blueprints ("Blueprint Serupa Lainnya")
                  if (relatedBlueprints.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Blueprint Serupa Lainnya',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: relatedBlueprints.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.18,
                      ),
                      itemBuilder: (context, idx) {
                        final item = relatedBlueprints[idx];
                        return _RelatedBlueprintTile(
                          blueprint: item,
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => IPDetailScreen(
                                  title: item.title,
                                  author: item.author,
                                  price: item.price,
                                  blueprint: item,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBreadcrumbs(String stackLabel, String title) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Text(
            'Market',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: AppColors.textTertiary,
          ),
        ),
        Text(
          stackLabel,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: AppColors.textTertiary,
          ),
        ),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewGallery({
    required List<_GallerySlideData> slides,
    required String stackLabel,
    required bool isVerified,
  }) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _galleryController,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _currentImageIndex = i),
                  itemBuilder: (context, idx) {
                    final s = slides[idx];
                    return _GallerySlideImage(slide: s);
                  },
                ),

                // Top-left frosted AST Verified badge
                Positioned(
                  left: 12,
                  top: 12,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isVerified
                                  ? Icons.verified_rounded
                                  : Icons.hourglass_bottom_rounded,
                              size: 13,
                              color: const Color(0xFF34D399),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isVerified ? 'AST VERIFIED' : 'IN AUDIT',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Top-right slide counter
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_currentImageIndex + 1} / ${slides.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                // Bottom caption bar
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 22, 14, 12),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0xB8090D16)],
                      ),
                    ),
                    child: Text(
                      slides[_currentImageIndex].label,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Dot Indicators + Stack Pill (pengganti "Find Similar")
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: List.generate(slides.length, (i) {
                final active = i == _currentImageIndex;
                return GestureDetector(
                  onTap: () {
                    _galleryController.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 6),
                    width: active ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primary
                          : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              }),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.terminal_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Stack: $stackLabel',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPublisherRow(String author) {
    final initial = author.trim().isNotEmpty ? author.trim()[0].toUpperCase() : 'N';
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
            ),
          ),
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              const Row(
                children: [
                  Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                  Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                  Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                  Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                  Icon(Icons.star_half_rounded,
                      size: 15, color: Color(0xFFF59E0B)),
                  SizedBox(width: 5),
                  Text(
                    '4.9 • Verified Studio',
                    style: TextStyle(
                      fontSize: 11.8,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Menghubungi $author…'),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
          child: const Text(
            'Hubungi →',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _GallerySlideData {
  final String url;
  final String label;
  final List<Color> gradient;
  final IconData icon;

  const _GallerySlideData({
    required this.url,
    required this.label,
    required this.gradient,
    required this.icon,
  });
}

class _GallerySlideImage extends StatelessWidget {
  final _GallerySlideData slide;
  const _GallerySlideImage({required this.slide});

  Widget _fallback() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: slide.gradient,
        ),
      ),
      child: Center(
        child: Icon(
          slide.icon,
          size: 46,
          color: Colors.white.withValues(alpha: 0.7),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Image.network(
      slide.url,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : _fallback(),
      errorBuilder: (context, error, stack) => _fallback(),
    );
  }
}

class _SpecPillBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SpecPillBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RelatedBlueprintTile extends StatelessWidget {
  final BlueprintModel blueprint;
  final VoidCallback onTap;

  const _RelatedBlueprintTile({
    required this.blueprint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                blueprint.stackLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              blueprint.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            ),
            const Spacer(),
            Text(
              blueprint.price,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
