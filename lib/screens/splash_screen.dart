import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/terra_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Navigate to onboarding after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/onboarding');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TerraTheme.backgroundCream,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo/Icon
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: TerraTheme.primaryGreen,
                borderRadius: BorderRadius.circular(30),
                boxShadow: TerraTheme.organicGreenGlow,
              ),
              child: const Icon(
                Icons.cloud_download_outlined,
                size: 60,
                color: Colors.white,
              ),
            ).animate().scale(
              duration: 800.ms,
              curve: Curves.elasticOut,
            ),
            
            const SizedBox(height: 32),
            
            // App Name
            Text(
              'MediaNest',
              style: GoogleFonts.literata(
                fontSize: 42,
                fontWeight: FontWeight.bold,
                color: TerraTheme.primaryGreen,
              ),
            ).animate().fadeIn(
              duration: 600.ms,
              delay: 300.ms,
            ),
            
            const SizedBox(height: 8),
            
            // Tagline
            Text(
              'AI-Powered Media Manager',
              style: GoogleFonts.nunitoSans(
                fontSize: 16,
                color: TerraTheme.onSurfaceVariant,
              ),
            ).animate().fadeIn(
              duration: 600.ms,
              delay: 500.ms,
            ),
            
            const SizedBox(height: 64),
            
            // Loading indicator
            const CircularProgressIndicator(
              color: TerraTheme.primaryGreen,
            ).animate().fadeIn(
              duration: 600.ms,
              delay: 700.ms,
            ),
          ],
        ),
      ),
    );
  }
}
