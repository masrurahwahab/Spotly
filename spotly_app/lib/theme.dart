import 'package:flutter/material.dart';

class SpotlyTheme {
  static const Color backgroundNavy = Color(0xFF0F172A);
  static const Color backgroundSlate = Color(0xFF1E293B);
  static const Color backgroundColor = backgroundNavy;
  static const Color surfaceVariant = backgroundSlate;
  static const Color brandLavender = Color(0xFFC7C3F5);
  static const Color accentTeal = Color(0xFF4FD1C5);
  static const Color accentMagenta = Color(0xFFE85D9E);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textIndigo = Color(0xFF2E2A7A);

  static const TextStyle sectionLabel = TextStyle(
    color: textMuted,
    fontSize: 11,
    fontWeight: FontWeight.bold,
    letterSpacing: 1.5,
  );

  static const TextStyle fieldLabel = TextStyle(
    color: textMuted,
    fontSize: 10,
    fontWeight: FontWeight.bold,
    letterSpacing: 1.2,
  );
  static const Color inputFill = Color(0x14FFFFFF); // ~rgba(255,255,255,0.08)
  static const Color cardFill = Color(0x80141428); // ~rgba(20,20,40,0.5)

  static BoxDecoration get mainGradient => const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [backgroundNavy, backgroundSlate],
    ),
  );

  static BoxDecoration get cardDecoration => BoxDecoration(
    color: cardFill,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
  );

  static InputDecoration inputDecoration({required String hint, IconData? icon, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
      prefixIcon: icon != null ? Icon(icon, color: Colors.white.withOpacity(0.7)) : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: inputFill,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: brandLavender, width: 1.5),
      ),
      errorStyle: const TextStyle(color: Colors.redAccent),
    );
  }

  static ButtonStyle get primaryButton => ElevatedButton.styleFrom(
    backgroundColor: brandLavender,
    foregroundColor: textIndigo,
    elevation: 8,
    shadowColor: brandLavender.withOpacity(0.5),
    padding: const EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
  );

  static ButtonStyle get socialButton => OutlinedButton.styleFrom(
    backgroundColor: Colors.white.withOpacity(0.05),
    foregroundColor: Colors.white,
    side: BorderSide(color: Colors.white.withOpacity(0.2)),
    padding: const EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
}
