import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // --- LIGHT PALETTE (Silk & Sage) ---
  static const Color backgroundLight = Color(0xFFF8FAF9);
  static const Color surfaceLight = Colors.white;
  static const Color textMainLight = Color(0xFF2D3436);
  static const Color textLightLight = Color(0xFF636E72);

  // --- DARK PALETTE (Midnight Premium) ---
  static const Color backgroundDark = Color(0xFF020617); // Deepest Midnight
  static const Color surfaceDark = Color(0xFF0F172A);    // Rich Slate
  static const Color textMainDark = Color(0xFFF8FAFC);   // Slate 50
  static const Color textLightDark = Color(0xFF94A3B8);  // Slate 400

  // --- BRAND ACCENTS ---
  static const Color accentSage = Color(0xFF6B8E76);
  static const Color accentAmber = Color(0xFFD4A373);
  
  // --- TENDANCE ---
  static const Color hausse = Color(0xFF22C55E); // Emerald 500
  static const Color baisse = Color(0xFFEF4444);  // Red 500
  static const Color stable = Color(0xFF94A3B8);

  // --- DYNAMIC HELPERS ---
  static Color background(BuildContext context) => 
      Theme.of(context).brightness == Brightness.dark ? backgroundDark : backgroundLight;
  
  static Color surface(BuildContext context) => 
      Theme.of(context).brightness == Brightness.dark ? surfaceDark : surfaceLight;

  static Color textMain(BuildContext context) => 
      Theme.of(context).brightness == Brightness.dark ? textMainDark : textMainLight;

  static Color textLight(BuildContext context) => 
      Theme.of(context).brightness == Brightness.dark ? textLightDark : textLightLight;
}

class AppStyles {
  static const double borderRadius = 24.0;
  static const double padding = 20.0;

  static TextStyle h1(BuildContext context) => GoogleFonts.outfit(
    fontSize: 34,
    fontWeight: FontWeight.w900,
    color: AppColors.textMain(context),
    letterSpacing: -1.0,
  );

  static TextStyle h2(BuildContext context) => GoogleFonts.outfit(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.textMain(context),
  );

  static TextStyle body(BuildContext context) => GoogleFonts.outfit(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.textLight(context),
  );

  static TextStyle price(BuildContext context) => GoogleFonts.outfit(
    fontSize: 18,
    fontWeight: FontWeight.w900,
    color: AppColors.textMain(context),
  );

  static BoxDecoration glassCard(BuildContext context) => BoxDecoration(
    color: AppColors.surface(context).withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.6 : 0.8),
    borderRadius: BorderRadius.circular(borderRadius),
    border: Border.all(
      color: (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black).withValues(alpha: 0.1), 
      width: 1.5
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.3 : 0.05),
        blurRadius: 20,
        offset: const Offset(0, 10),
      ),
    ],
  );
}
