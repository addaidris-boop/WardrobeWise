import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'main_navigation.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(flex: 3),

              const Text(
                'WARDROBEWISE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 3,
                  color: AppTheme.primary,
                ),
              ),

              const SizedBox(height: 16),

              Container(width: 45, height: 1, color: AppTheme.rose),

              const SizedBox(height: 16),

              const Text(
                'STYLE YOUR WARDROBE.\nSHOP WITH INTENTION.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  height: 1.8,
                  color: AppTheme.grey,
                ),
              ),

              const Spacer(flex: 2),

              Container(
                width: 115,
                height: 115,
                decoration: BoxDecoration(
                  color: AppTheme.blush,
                  borderRadius: BorderRadius.circular(60),
                ),
                child: const Icon(
                  Icons.checkroom_outlined,
                  size: 52,
                  color: AppTheme.primary,
                ),
              ),

              const SizedBox(height: 35),

              const Text(
                'Your Style, Your Story.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Organise your wardrobe, discover new outfits\nand shop smarter with WardrobeWise.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.7,
                  color: AppTheme.grey,
                ),
              ),

              const Spacer(flex: 2),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MainNavigation(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.text,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'GET STARTED',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'STYLE WHAT YOU OWN.',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  color: AppTheme.grey,
                ),
              ),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
