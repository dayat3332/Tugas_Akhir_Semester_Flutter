import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'constants/app_assets.dart';
import 'widgets/category_chips.dart';
import 'widgets/reading_morph_card.dart';
import 'navigation/bottom_nav_bar.dart';
import 'widgets/app_top_bar.dart';
import 'widgets/welcome_banner_widget.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/buyer/wishlist_screen.dart';
import 'screens/buyer/library_screen.dart';
import 'screens/buyer/orders_screen.dart' show OrdersScreen;
import 'screens/seller/sell_screen.dart' show SellScreen;
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/buyer/filter_search_screen.dart';
import 'screens/buyer/request_code_screen.dart';
import 'screens/realtime_announcement_screen.dart';
import 'services/notification_service.dart';
import 'providers/auth_provider.dart';
import 'providers/blueprint_provider.dart';
import 'ip_detail_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  try {
    await NotificationService().init();
    await NotificationService().requestNotificationPermission();
  } catch (_) {}
  runApp(const CodeNecromancerApp());
}

class CodeNecromancerApp extends StatelessWidget {
  final String initialRoute;
  const CodeNecromancerApp({super.key, this.initialRoute = '/'});

  @override
  Widget build(BuildContext context) {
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
        navigatorKey: navigatorKey,
        scaffoldMessengerKey: scaffoldMessengerKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: initialRoute,
        routes: {
          '/': (context) => const SplashScreen(),
          '/splash': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/home': (context) => const MarketplaceDashboard(),
          '/wishlist': (context) => const WishlistScreen(),
          '/library': (context) => const LibraryScreen(),
          '/orders': (context) => const OrdersScreen(),
          '/sell': (context) => const SellScreen(),
          '/admin': (context) => const AdminDashboardScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/filter': (context) => const FilterSearchScreen(),
          '/request-code': (context) => const RequestCodeScreen(),
          '/announcements': (context) => const RealtimeAnnouncementScreen(),
        },
      ),
    );
  }
}

class MarketplaceDashboard extends StatefulWidget {
  const MarketplaceDashboard({super.key});

  @override
  State<MarketplaceDashboard> createState() => _MarketplaceDashboardState();
}

class _MarketplaceDashboardState extends State<MarketplaceDashboard> {
  final TextEditingController _searchController =
      TextEditingController(text: '');

  final List<String> _popularTags = ['Laravel', 'Next.js', 'Flutter', 'FastAPI'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = Provider.of<BlueprintProvider?>(context, listen: false);
      if (provider != null) {
        _searchController.text = provider.searchQuery;
        if (provider.blueprints.isEmpty && !provider.isLoading) {
          provider.loadBlueprints();
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Widget Extraction via fungsi _buildItemCard
  Widget _buildItemCard({
    required String title,
    required String author,
    required String price,
    required String stackLabel,
    required String stackSvg,
    required VoidCallback onTap,
    String description = '',
    bool isVerified = true,
  }) {
    return ItemCardWidget(
      title: title,
      author: author,
      price: price,
      stackLabel: stackLabel,
      stackSvg: stackSvg,
      description: description,
      isVerified: isVerified,
      onTap: onTap,
    );
  }

  void _resetFilter(BuildContext ctx) {
    _searchController.clear();
    ctx.read<BlueprintProvider>().resetFilter();
    ScaffoldMessenger.of(ctx).showSnackBar(
      const SnackBar(
        content: Text('Filter dan pencarian direset ke default'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _selectTag(BuildContext ctx, String tag) {
    _searchController.text = tag;
    ctx.read<BlueprintProvider>().setSearchQuery(tag);
    ScaffoldMessenger.of(ctx).showSnackBar(
      SnackBar(
        content: Text('Mencari blueprint untuk $tag'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _showSortDialog(BuildContext parentContext) {
    final provider = parentContext.read<BlueprintProvider>();
    showModalBottomSheet(
      context: parentContext,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Urutkan Blueprint',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading:
                      const Icon(Icons.trending_up, color: AppColors.primary),
                  title: const Text('Populer'),
                  trailing: provider.selectedSort == 'Populer'
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () {
                    provider.setSelectedSort('Populer');
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.new_releases_outlined,
                      color: AppColors.primary),
                  title: const Text('Terbaru'),
                  trailing: provider.selectedSort == 'Terbaru'
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () {
                    provider.setSelectedSort('Terbaru');
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading:
                      const Icon(Icons.star_outline, color: AppColors.primary),
                  title: const Text('Rating Tertinggi'),
                  trailing: provider.selectedSort == 'Rating Tertinggi'
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () {
                    provider.setSelectedSort('Rating Tertinggi');
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasGlobalProvider =
        Provider.of<BlueprintProvider?>(context, listen: false) != null;
    if (!hasGlobalProvider) {
      return ChangeNotifierProvider<BlueprintProvider>(
        create: (_) => BlueprintProvider()..loadBlueprints(),
        child: Builder(
          builder: (ctx) => _buildDashboardScaffold(ctx),
        ),
      );
    }
    return _buildDashboardScaffold(context);
  }

  Widget _buildDashboardScaffold(BuildContext context) {
    final provider = context.watch<BlueprintProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            AppTopBar(
              onProfileTap: () => Navigator.of(context).pushReplacement(
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const ProfileScreen(),
                  transitionDuration: Duration.zero,
                ),
              ),
            ),

            // Content Area with Pull-To-Refresh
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Greeting Header ("Hi <Name>! / Good Morning")
                          _buildHeroSection(),
                          const SizedBox(height: 18),

                          // Soft Pill Search Bar & Filter Button
                          _buildSearchAndFilter(context),
                          const SizedBox(height: 18),

                          // Outlined Welcome Banner Card (Extracted Widget + const)
                          const WelcomeBannerWidget(),
                          const SizedBox(height: 20),

                          // Horizontal Category Chips
                          CategoryChips(
                            selectedIndex: provider.selectedCategoryIndex,
                            onSelected: (index) {
                              context
                                  .read<BlueprintProvider>()
                                  .setCategoryIndex(index);
                            },
                          ),
                          const SizedBox(height: 24),

                          // Section Title: Featured Blueprints & Sort By
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Featured Blueprints',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _showSortDialog(context),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Sort By',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Dynamic Blueprints List from Global Provider State
                          // Jika ada produk (dari seller/admin/database), card "Tidak Ada Blueprint" tidak ditampilkan.
                          if (provider.isLoading)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(40),
                                child: CircularProgressIndicator(),
                              ),
                            )
                          else if (provider.filteredBlueprints.isEmpty)
                            _buildEmptyStateCard(context)
                          else
                            ...provider.filteredBlueprints.map((bp) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 18),
                                child: _buildItemCard(
                                  title: bp.title,
                                  author: bp.author,
                                  price: bp.price,
                                  stackLabel: bp.stackLabel,
                                  stackSvg: bp.stackSvg,
                                  description: bp.description,
                                  isVerified: bp.isVerified,
                                  onTap: () {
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
                                    ).then((v) {
                                      if (v == true && context.mounted) {
                                        context
                                            .read<BlueprintProvider>()
                                            .loadBlueprints();
                                      }
                                    });
                                  },
                                ),
                              );
                            }),
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Navigation Bar
            BottomNavBar(
              currentIndex: 0,
              onTap: (index) {
                if (index == 0) return;
                Widget target;
                switch (index) {
                  case 1:
                    target = const WishlistScreen();
                    break;
                  case 2:
                    target = const LibraryScreen();
                    break;
                  case 3:
                    target = const ProfileScreen();
                    break;
                  default:
                    target = const MarketplaceDashboard();
                }
                Navigator.of(context).pushReplacement(
                  PageRouteBuilder(
                    pageBuilder: (_, __, ___) => target,
                    transitionDuration: Duration.zero,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _getGreetingName() {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final display = user?.displayName?.trim();
      if (display != null && display.isNotEmpty) {
        return display.split(' ').first;
      }
      final email = user?.email?.trim();
      if (email != null && email.contains('@')) {
        final raw = email.split('@').first;
        if (raw.isNotEmpty) {
          return raw[0].toUpperCase() + raw.substring(1);
        }
      }
    } catch (_) {}
    return 'Developer';
  }

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Widget _buildHeroSection() {
    final name = _getGreetingName();
    final greeting = _getTimeGreeting();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hi $name!',
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E3264),
            letterSpacing: -0.6,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          greeting,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF94A3B8),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilter(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F5F9),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                const SizedBox(width: 18),
                const Icon(
                  Icons.search_rounded,
                  size: 22,
                  color: Color(0xFF475569),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) =>
                        context.read<BlueprintProvider>().setSearchQuery(val),
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: Color(0xFF1E3264),
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Search',
                      hintStyle: TextStyle(
                        fontSize: 14.5,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: Color(0xFFF3F5F9),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const FilterSearchScreen(),
                ),
              );
            },
            icon: const Icon(
              Icons.tune_rounded,
              size: 20,
              color: Color(0xFF1E3264),
            ),
            tooltip: 'Filter',
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyStateCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: Color(0xFFDBEAFE),
                  shape: BoxShape.circle,
                ),
              ),
              const AppSvgIcon(
                assetName: AppAssets.emptyBlueprint,
                width: 38,
                height: 38,
              ),
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.search,
                    size: 14,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Tidak Ada Blueprint yang Cocok',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Kami tidak dapat menemukan blueprint atau repositori yang cocok dengan filter atau kata kunci saat ini. Coba ganti filter stack atau cari kata kunci lain.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => _resetFilter(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.refresh_rounded, size: 18),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Reset Filter & Pencarian',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const RequestCodeScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEFF6FF),
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_circle_outline_rounded,
                      size: 18, color: AppColors.primary),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Ajukan Request Kode',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Color(0xFFF1F5F9)),
          const SizedBox(height: 14),
          const Text(
            'Coba cari stack populer:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _popularTags.map((tag) {
              String? tagSvg;
              if (tag == 'Laravel') tagSvg = AppAssets.laravel;
              if (tag == 'Next.js') tagSvg = AppAssets.nextjs;
              if (tag == 'FastAPI') tagSvg = AppAssets.python;

              return GestureDetector(
                onTap: () => _selectTag(context, tag),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (tagSvg != null) ...[
                        AppSvgIcon(assetName: tagSvg, width: 14, height: 14),
                        const SizedBox(width: 6),
                      ] else if (tag == 'Flutter') ...[
                        const Icon(Icons.flutter_dash,
                            size: 14, color: Color(0xFF02569B)),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        tag,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// Widget Extraction via Class Terpisah (ItemCardWidget dengan Native ReadingMorphCard)
class ItemCardWidget extends StatelessWidget {
  final String title;
  final String author;
  final String price;
  final String stackLabel;
  final String stackSvg;
  final String description;
  final bool isVerified;
  final VoidCallback onTap;

  const ItemCardWidget({
    super.key,
    required this.title,
    required this.author,
    required this.price,
    required this.stackLabel,
    required this.stackSvg,
    required this.onTap,
    this.description = '',
    this.isVerified = true,
  });

  List<ReadingScene> _buildScenesForStack() {
    final lower = stackLabel.toLowerCase();
    if (lower.contains('laravel') || lower.contains('fastapi') || lower.contains('python')) {
      return const [
        ReadingScene(
          imageUrl:
              'https://images.unsplash.com/photo-1555066931-4365d14bab8c?auto=format&fit=crop&w=1080&q=80',
          caption: 'Backend Architecture & API Core',
          fallbackGradient: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF7F1D1D)],
          fallbackIcon: Icons.dns_rounded,
        ),
        ReadingScene(
          imageUrl:
              'https://images.unsplash.com/photo-1629654297299-c8506221ca97?auto=format&fit=crop&w=1080&q=80',
          caption: 'Automated AST Audit & Security Layer',
          fallbackGradient: [Color(0xFF111827), Color(0xFF1E3A8A)],
          fallbackIcon: Icons.terminal_rounded,
        ),
        ReadingScene(
          imageUrl:
              'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?auto=format&fit=crop&w=1080&q=80',
          caption: 'Production Docker & Database Ready',
          fallbackGradient: [Color(0xFF0B1120), Color(0xFF065F46)],
          fallbackIcon: Icons.storage_rounded,
        ),
      ];
    }

    if (lower.contains('flutter') || lower.contains('mobile')) {
      return const [
        ReadingScene(
          imageUrl:
              'https://images.unsplash.com/photo-1551650975-87deedd944c3?auto=format&fit=crop&w=1080&q=80',
          caption: 'Native Mobile UI & State Architecture',
          fallbackGradient: [Color(0xFF0F172A), Color(0xFF1D4ED8)],
          fallbackIcon: Icons.phone_android_rounded,
        ),
        ReadingScene(
          imageUrl:
              'https://images.unsplash.com/photo-1517694712202-14dd9538aa97?auto=format&fit=crop&w=1080&q=80',
          caption: 'Clean Modular Codebase & Widgets',
          fallbackGradient: [Color(0xFF1E1B4B), Color(0xFF312E81)],
          fallbackIcon: Icons.widgets_rounded,
        ),
        ReadingScene(
          imageUrl:
              'https://images.unsplash.com/photo-1526374965328-7f61d4dc18c5?auto=format&fit=crop&w=1080&q=80',
          caption: 'AST Verified & Production Ready',
          fallbackGradient: [Color(0xFF020617), Color(0xFF0F766E)],
          fallbackIcon: Icons.verified_user_rounded,
        ),
      ];
    }

    return const [
      ReadingScene(
        imageUrl:
            'https://images.unsplash.com/photo-1461749280684-dccba630e2f6?auto=format&fit=crop&w=1080&q=80',
        caption: 'Full-Stack Production Blueprint',
        fallbackGradient: [Color(0xFF0F172A), Color(0xFF1E40AF)],
        fallbackIcon: Icons.code_rounded,
      ),
      ReadingScene(
        imageUrl:
            'https://images.unsplash.com/photo-1504639725590-34d0984388bd?auto=format&fit=crop&w=1080&q=80',
        caption: 'Modular Dashboard & Clean Components',
        fallbackGradient: [Color(0xFF111827), Color(0xFF4338CA)],
        fallbackIcon: Icons.dashboard_customize_rounded,
      ),
      ReadingScene(
        imageUrl:
            'https://images.unsplash.com/photo-1550751827-4bd374c3f58b?auto=format&fit=crop&w=1080&q=80',
        caption: 'NecroEngine AST Verified Security',
        fallbackGradient: [Color(0xFF090D16), Color(0xFF047857)],
        fallbackIcon: Icons.shield_rounded,
      ),
    ];
  }

  String _compactPrice(String raw) {
    final cleaned = raw.trim();
    if (cleaned.length <= 13) return cleaned;
    return cleaned.replaceFirst('Rp ', 'Rp');
  }

  @override
  Widget build(BuildContext context) {
    final effectiveSynopsis = description.trim().isNotEmpty
        ? description.trim()
        : 'Source code produksi berbasis $stackLabel oleh $author. Telah diaudit otomatis oleh NecroEngine AST, siap deploy lengkap dengan transfer hak IP penuh.';

    return ReadingMorphCard(
      title: title,
      author: 'by $author',
      synopsis: effectiveSynopsis,
      actionLabel: 'Inspect IP',
      onActionPressed: onTap,
      height: 430,
      scenes: _buildScenesForStack(),
      stats: [
        ReadingStat(value: _compactPrice(price), label: 'Lisensi'),
        ReadingStat(value: stackLabel, label: 'Stack'),
        ReadingStat(
          value: isVerified ? '100%' : 'Audit',
          label: 'AST Score',
        ),
        const ReadingStat(
          value: 'Full IP',
          label: 'Transfer',
          restOnly: true,
        ),
      ],
    );
  }
}
