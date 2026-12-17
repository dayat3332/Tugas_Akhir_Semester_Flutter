import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass_tab_bar.dart';

/// Bottom Navigation Bar khusus mode Seller Studio agar terpisah rapi
/// dari BottomNavBar Buyer (Modul 09_01 Widget Extraction).
class SellerBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const SellerBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<LiquidGlassTabItem> _items = <LiquidGlassTabItem>[
    LiquidGlassTabItem(
      id: 'studio',
      label: 'Studio',
      icon: Icons.storefront_rounded,
    ),
    LiquidGlassTabItem(
      id: 'upload',
      label: 'Upload',
      icon: Icons.add_box_rounded,
    ),
    LiquidGlassTabItem(
      id: 'market',
      label: 'Market',
      icon: Icons.explore_rounded,
    ),
    LiquidGlassTabItem(
      id: 'profile',
      label: 'Profile',
      icon: Icons.person_rounded,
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
