import 'package:flutter/material.dart';
import '../constants/app_assets.dart';
import '../screens/realtime_announcement_screen.dart';
import '../theme/app_theme.dart';

/// Top App Bar khusus halaman Seller Studio agar navigasi Seller terpisah rapi
/// dari Top Bar Buyer (Modul 09_01 Widget Extraction).
class SellerTopBar extends StatelessWidget {
  final VoidCallback? onBackToMarket;
  final VoidCallback? onConfigureIp;

  const SellerTopBar({
    super.key,
    this.onBackToMarket,
    this.onConfigureIp,
  });

  @override
  Widget build(BuildContext context) {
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
          if (onBackToMarket != null) ...<Widget>[
            IconButton(
              tooltip: 'Kembali ke Marketplace',
              onPressed: onBackToMarket,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFF1F5F9),
                fixedSize: const Size(36, 36),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 10),
          ],

          // App Logo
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
                child: const Center(
                  child: Icon(
                    Icons.storefront_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Title & Seller Badge
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Seller Studio',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'CodeNecromancer Publisher',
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

          if (onConfigureIp != null)
            IconButton(
              tooltip: 'Konfigurasi IP Docker',
              onPressed: onConfigureIp,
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
        ],
      ),
    );
  }
}
