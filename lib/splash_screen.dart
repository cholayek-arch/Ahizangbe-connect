import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'notification_service.dart';
import 'styles.dart';
import 'app_constants.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onInitializationComplete;

  const SplashScreen({super.key, required this.onInitializationComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _startInit();
  }

  Future<void> _startInit() async {
    // Perform moved initializations while the splash screen is visible
    try {
      await Future.wait([
        dotenv.load(fileName: ".env"),
        NotificationService.initialize(),
        // Ensure a minimum brand visibility time (2.5 seconds)
        Future.delayed(2.5.seconds),
      ]);
    } catch (e) {
      debugPrint("Initialization error: $e");
      // Still proceed to allow the app to function even if some non-critical init fails
    }

    if (mounted) {
      widget.onInitializationComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final w = size.width;
    final h = size.height;

    // Responsive scaling
    final logoSize = (w * 0.3).clamp(100.0, 150.0);
    final titleSize = (w * 0.07).clamp(24.0, 32.0);
    final subSize = (w * 0.03).clamp(10.0, 14.0);
    final loadingPadding = (w * 0.12).clamp(30.0, 60.0);

    return Scaffold(
      backgroundColor: AppColors.background(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background ambient light
          Positioned(
            top: -h * 0.1,
            right: -w * 0.2,
            child: Container(
              width: w * 0.7,
              height: w * 0.7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentSage.withValues(alpha: 0.15),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true))
             .scale(begin: const Offset(1, 1), end: const Offset(1.3, 1.3), duration: 4.seconds),
          ),

          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // App Icon
                ClipRRect(
                  borderRadius: BorderRadius.circular(logoSize * 0.28),
                  child: SizedBox(
                    width: logoSize,
                    height: logoSize,
                    child: OverflowBox(
                      maxWidth: logoSize * 1.28,
                      maxHeight: logoSize * 1.28,
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        width: logoSize * 1.28,
                        height: logoSize * 1.28,
                        fit: BoxFit.cover,
                      ).animate(onPlay: (c) => c.repeat(reverse: true))
                       .shimmer(duration: 2.seconds, color: Colors.white.withValues(alpha: 0.2)),
                    ),
                  ),
                ).animate()
                 .fadeIn(duration: 800.ms)
                 .scale(begin: const Offset(0.8, 0.8), curve: Curves.elasticOut),

                SizedBox(height: h * 0.05),

                // App Name
                Text(
                  AppConstants.appName,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4,
                    color: AppColors.accentSage,
                  ),
                ).animate()
                 .fadeIn(delay: 500.ms, duration: 800.ms)
                 .slideY(begin: 0.2, end: 0),

                const SizedBox(height: 12),

                // Tagline
                Text(
                  "LES MARCHÉS A PORTÉE DE MAIN",
                  style: GoogleFonts.outfit(
                    fontSize: subSize,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                    color: AppColors.textLight(context).withValues(alpha: 0.6),
                  ),
                ).animate()
                 .fadeIn(delay: 1.seconds, duration: 800.ms),
              ],
            ),
          ),

          // Bottom Loading Bar
          Positioned(
            bottom: h * 0.08,
            left: loadingPadding,
            right: loadingPadding,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    backgroundColor: AppColors.accentSage.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.accentSage),
                    minHeight: 4,
                  ),
                ).animate().fadeIn(delay: 1.5.seconds),
                const SizedBox(height: 16),
                Text(
                  "Initialisation des marchés...",
                  style: AppStyles.body(context).copyWith(
                    fontSize: subSize * 0.85,
                    color: AppColors.textLight(context).withValues(alpha: 0.4),
                  ),
                ).animate().fadeIn(delay: 1.6.seconds),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
