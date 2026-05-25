import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SystemTheme {
  // Primary Shadow Monarch Palette
  static const Color primaryGlow = Color(0xFF00F0FF);      // Neon Cyan
  static const Color primaryDark = Color(0xFF07090E);      // Abyssal Dark
  static const Color panelBg = Color(0xCC0D0F14);         // Semi-transparent dark
  static const Color accentPurple = Color(0xFF8A2BE2);     // Shadow monarch purple
  static const Color textMain = Color(0xFFFFFFFF);         // Standard text
  static const Color textDim = Color(0xB3FFFFFF);          // Dimmed text
  
  // Rarity & Status Palettes
  static const Color goldGlow = Color(0xFFFFD700);        // Imperial Gold
  static const Color goldPanel = Color(0xCC1E180A);       // Gold tinted charcoal
  static const Color dangerGlow = Color(0xFFFF003C);      // Warning Crimson
  static const Color dangerPanel = Color(0xCC1C0508);     // Warning red panel
  static const Color successGlow = Color(0xFF00FF66);     // Safe completion green

  // Google Fonts Typography
  static TextStyle techStyle({
    double fontSize = 14,
    Color color = textMain,
    FontWeight fontWeight = FontWeight.normal,
    double letterSpacing = 1.0,
    bool glow = false,
    Color glowColor = primaryGlow,
  }) {
    return GoogleFonts.orbitron(
      textStyle: TextStyle(
        fontSize: fontSize,
        color: color,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        shadows: glow
            ? [
                Shadow(
                  blurRadius: 10.0,
                  color: glowColor.withOpacity(0.8),
                  offset: const Offset(0, 0),
                ),
                Shadow(
                  blurRadius: 2.0,
                  color: glowColor.withOpacity(0.6),
                  offset: const Offset(0, 0),
                ),
              ]
            : null,
      ),
    );
  }

  static TextStyle bodyStyle({
    double fontSize = 14,
    Color color = textDim,
    FontWeight fontWeight = FontWeight.normal,
    double? height,
    FontStyle? fontStyle,
  }) {
    return GoogleFonts.inter(
      textStyle: TextStyle(
        fontSize: fontSize,
        color: color,
        fontWeight: fontWeight,
        height: height,
        fontStyle: fontStyle,
      ),
    );
  }

  // Neon Glassmorphism Panel Decorator
  static BoxDecoration glassPanel({
    Color borderColor = const Color(0x2600F0FF),
    Color bgColor = panelBg,
    double borderRadius = 8.0,
    bool activeGlow = false,
  }) {
    return BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: borderColor,
        width: 1.0,
      ),
      boxShadow: [
        BoxShadow(
          color: (activeGlow ? primaryGlow : Colors.black).withOpacity(0.15),
          blurRadius: 16.0,
          spreadRadius: 0.0,
          offset: const Offset(0, 8),
        ),
        if (activeGlow)
          BoxShadow(
            color: primaryGlow.withOpacity(0.08),
            blurRadius: 8.0,
            spreadRadius: 1.0,
          ),
      ],
    );
  }
}
