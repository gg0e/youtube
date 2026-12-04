import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Lab {
  static const bg1 = Color(0xFF0B0F1A);
  static const bg2 = Color(0xFF1A1033);
  static const accent = Color(0xFFFF4D5E);
  static const accent2 = Color(0xFF39D0FF);
  static const good = Color(0xFF3DDC97);
  static const warn = Color(0xFFFFC145);
  static const text = Color(0xFFF3F4F8);
  static const muted = Color(0xFF9AA3B8);

  static TextStyle title([double size = 26, Color color = text]) =>
      GoogleFonts.lalezar(fontSize: size, color: color, height: 1.3);

  static TextStyle body([double size = 15, Color color = text, FontWeight w = FontWeight.w500]) =>
      GoogleFonts.tajawal(fontSize: size, color: color, fontWeight: w, height: 1.5);

  static ThemeData theme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: base.colorScheme.copyWith(primary: accent, secondary: accent2),
      textTheme: GoogleFonts.tajawalTextTheme(base.textTheme).apply(bodyColor: text, displayColor: text),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        hintStyle: body(14, muted),
        labelStyle: body(14, muted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }
}

/// Dark gradient page background with soft colour glows.
class LabBackground extends StatelessWidget {
  const LabBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Lab.bg2, Lab.bg1, Lab.bg1],
        ),
      ),
      child: Stack(children: [
        Positioned(top: -80, left: -60, child: _glow(Lab.accent, 260)),
        Positioned(bottom: 120, right: -90, child: _glow(Lab.accent2, 280)),
        child,
      ]),
    );
  }

  Widget _glow(Color c, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [c.withValues(alpha: 0.28), c.withValues(alpha: 0)]),
        ),
      );
}

/// Frosted glass card.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.borderColor});
  final Widget child;
  final EdgeInsets padding;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor ?? Colors.white.withValues(alpha: 0.12)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.color = Lab.accent2});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: Lab.body(12, color, FontWeight.w700)),
      );
}

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, this.subtitle, {super.key});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Lab.title(30)),
          Text(subtitle, style: Lab.body(14, Lab.muted)),
        ]),
      );
}
