import 'package:flutter/material.dart';
import 'smart_purchase_screen.dart';
import '../theme/app_theme.dart';

class HomeDashboard extends StatelessWidget {
  final VoidCallback onNavigateToWardrobe;
  final VoidCallback onNavigateToStyle;

  const HomeDashboard({
    super.key,
    required this.onNavigateToWardrobe,
    required this.onNavigateToStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,

      appBar: AppBar(
        backgroundColor: AppTheme.primaryDark,
        elevation: 0,
        title: const Text(
          'WARDROBEWISE',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR PERSONAL STYLE SPACE',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Hello, Beautiful.',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.burgundy,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                "Let's create something lovely today.",
                style: TextStyle(fontSize: 13, color: AppTheme.grey),
              ),

              const SizedBox(height: 28),

              // WARDROBE SUMMARY CARD
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.gold, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryDark.withValues(alpha: 0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.checkroom_outlined,
                      size: 32,
                      color: Colors.white,
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Your Wardrobe',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 7),

                    const Text(
                      'Every piece tells a story. '
                      'Explore the clothes you already own.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.6,
                        color: Color(0xFFF5F1E8),
                      ),
                    ),

                    const SizedBox(height: 18),

                    OutlinedButton(
                      onPressed: onNavigateToWardrobe,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryDark,
                        backgroundColor: AppTheme.background,
                        side: const BorderSide(color: AppTheme.gold),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Explore My Wardrobe',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              const Text(
                'Explore Your Style',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryDark,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Everything you need to style smarter.',
                style: TextStyle(fontSize: 12, color: AppTheme.grey),
              ),

              const SizedBox(height: 18),

              // SMART PURCHASE COMPARISON
              _FeatureCard(
                icon: Icons.shopping_bag_outlined,
                title: 'Smart Purchase Comparison',
                description:
                    'Compare new fashion items with clothes '
                    'you already own before making a purchase.',
                background: AppTheme.burgundy,
                iconBackground: AppTheme.burgundyDark,
                foreground: Colors.white,
                iconColor: AppTheme.gold,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SmartPurchaseScreen(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 13),

              // OUTFIT INSPIRATION
              _FeatureCard(
                icon: Icons.auto_awesome_outlined,
                title: 'Outfit Inspiration',
                description:
                    'Discover outfit ideas based on your '
                    'personal fashion style.',
                background: AppTheme.beige,
                iconBackground: AppTheme.primary,
                foreground: AppTheme.primaryDark,
                iconColor: Colors.white,
                onTap: onNavigateToStyle,
              ),

              const SizedBox(height: 13),

              // OUTFIT PLANNER
              _FeatureCard(
                icon: Icons.calendar_month_outlined,
                title: 'Outfit Planner',
                description:
                    'Plan and organise your outfits for '
                    'upcoming days and special occasions.',
                background: Colors.white,
                iconBackground: AppTheme.burgundy,
                foreground: AppTheme.primaryDark,
                iconColor: Colors.white,
                onTap: () {},
              ),

              const SizedBox(height: 28),

              // BOTTOM INSPIRATION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.burgundyDark,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.gold, width: 1),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'A LITTLE STYLE REMINDER',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 2,
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    SizedBox(height: 12),

                    Text(
                      'Style what you own.\nShop with intention.',
                      style: TextStyle(
                        fontSize: 22,
                        height: 1.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    SizedBox(height: 12),

                    Align(
                      alignment: Alignment.centerRight,
                      child: Icon(
                        Icons.favorite_rounded,
                        color: AppTheme.gold,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// REUSABLE FEATURE CARD
// ==========================================

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color background;
  final Color iconBackground;
  final Color foreground;
  final Color iconColor;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.background,
    required this.iconBackground,
    required this.foreground,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.gold.withValues(alpha: 0.65)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryDark.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: iconColor, size: 23),
            ),

            const SizedBox(width: 15),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: foreground.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: iconColor),
          ],
        ),
      ),
    );
  }
}
