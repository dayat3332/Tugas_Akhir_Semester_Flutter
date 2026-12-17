import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../constants/app_assets.dart';
import '../widgets/liquid_glass_tab_bar.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<LiquidGlassTabItem> _items = [
    LiquidGlassTabItem(
      id: 'home',
      label: 'Home',
      icon: Icons.home_rounded,
      svgAsset: AppAssets.navHome,
    ),
    LiquidGlassTabItem(
      id: 'wishlist',
      label: 'Wishlist',
      icon: Icons.bookmark_rounded,
      svgAsset: AppAssets.wislit,
    ),
    LiquidGlassTabItem(
      id: 'library',
      label: 'Library',
      icon: Icons.menu_book_rounded,
      svgAsset: AppAssets.pustaka,
    ),
    LiquidGlassTabItem(
      id: 'profile',
      label: 'Profile',
      icon: Icons.person_rounded,
      svgAsset: AppAssets.navProfile,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: LiquidGlassTabBar(
          items: _items,
          currentIndex: currentIndex.clamp(0, _items.length - 1),
          onTap: onTap,
          activeColor: AppColors.primary,
          inactiveColor: const Color(0xFF18181B),
        ),
      ),
    );
  }
}
