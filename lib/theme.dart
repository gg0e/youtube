import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Visual identity of "مختبر" — one brand colour, neutral iOS-style greys, light + dark.
class Brand {
  static const red = Color(0xFFE8364F);
  static const redDark = Color(0xFFC71F3A);
  static const blue = Color(0xFF0A84FF);
  static const green = Color(0xFF30B868);
  static const orange = Color(0xFFFF9F0A);
  static const purple = Color(0xFF8E5CF7);
  static const teal = Color(0xFF14B8C4);
  static const gray = Color(0xFF8E8E93);
}

/// Colours that change between light and dark mode.
class Palette {
  const Palette({
    required this.background,
    required this.surface,
    required this.text,
    required this.secondary,
    required this.separator,
    required this.fill,
  });
  final Color background, surface, text, secondary, separator, fill;

  static const light = Palette(
    background: Color(0xFFF2F2F7),
    surface: Colors.white,
    text: Color(0xFF111114),
    secondary: Color(0xFF8A8A8F),
    separator: Color(0xFFE3E3E8),
    fill: Color(0xFFEDEDF2),
  );
  static const dark = Palette(
    background: Colors.black,
    surface: Color(0xFF1C1C1E),
    text: Color(0xFFF5F5F7),
    secondary: Color(0xFF8E8E93),
    separator: Color(0xFF2E2E31),
    fill: Color(0xFF2C2C2E),
  );

  static Palette of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? dark : light;
}

TextStyle font(double size, {FontWeight weight = FontWeight.w400, Color? color, double height = 1.35}) =>
    GoogleFonts.ibmPlexSansArabic(fontSize: size, fontWeight: weight, color: color, height: height);

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  final base = ThemeData(brightness: b, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: p.background,
    colorScheme: ColorScheme.fromSeed(seedColor: Brand.red, brightness: b, primary: Brand.red, surface: p.surface),
    textTheme: GoogleFonts.ibmPlexSansArabicTextTheme(base.textTheme).apply(bodyColor: p.text, displayColor: p.text),
    dividerColor: p.separator,
    splashFactory: NoSplash.splashFactory,
    highlightColor: p.fill,
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: b,
      primaryColor: Brand.red,
      textTheme: CupertinoTextThemeData(
        textStyle: font(16, color: p.text),
        navLargeTitleTextStyle: font(32, weight: FontWeight.w700, color: p.text, height: 1.2),
        navTitleTextStyle: font(17, weight: FontWeight.w600, color: p.text),
      ),
    ),
  );
}

/// The app logo: a red rounded square with a play mark and a small "signal" dot.
class LabLogo extends StatelessWidget {
  const LabLogo({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size, child: CustomPaint(painter: _LogoPainter()));
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(w * 0.27));
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Brand.red, Brand.redDark],
        ).createShader(Offset.zero & s),
    );
    final white = Paint()..color = Colors.white;
    final play = Path()
      ..moveTo(w * 0.30, w * 0.30)
      ..lineTo(w * 0.30, w * 0.74)
      ..lineTo(w * 0.66, w * 0.52)
      ..close();
    canvas.drawPath(play, white);
    canvas.drawPath(
      play,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.07
        ..strokeJoin = StrokeJoin.round,
    );
    final c = Offset(w * 0.70, w * 0.30);
    canvas.drawCircle(c, w * 0.05, white);
    final arc = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035;
    for (final r in [w * 0.12, w * 0.20]) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -1.40, 1.57, false, arc);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

/// iOS-style grouped section with an optional header and footer.
class Section extends StatelessWidget {
  const Section({super.key, this.header, this.footer, required this.children});
  final String? header, footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i < children.length - 1) {
        rows.add(Padding(padding: const EdgeInsetsDirectional.only(start: 58), child: Divider(height: 0.5, thickness: 0.5, color: p.separator)));
      }
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (header != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, bottom: 6),
            child: Text(header!, style: font(13, color: p.secondary, weight: FontWeight.w500)),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ColoredBox(color: p.surface, child: Column(children: rows)),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, top: 6, end: 16),
            child: Text(footer!, style: font(12.5, color: p.secondary)),
          ),
      ]),
    );
  }
}

/// Small coloured rounded square with a white icon, like iOS / Telegram settings rows.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, this.color, {super.key, this.size = 30});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.26)),
        child: Icon(icon, color: Colors.white, size: size * 0.6),
      );
}

class Tile extends StatelessWidget {
  const Tile({super.key, this.leading, required this.title, this.subtitle, this.trailing, this.onTap, this.subtitleLines = 2});
  final Widget? leading, trailing;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final int subtitleLines;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(children: [
          if (leading != null) ...[leading!, const SizedBox(width: 14)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: font(16, weight: FontWeight.w500, color: p.text)),
              if (subtitle != null)
                Text(subtitle!, maxLines: subtitleLines, overflow: TextOverflow.ellipsis, style: font(13.5, color: p.secondary)),
            ]),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          if (onTap != null && trailing == null) Icon(CupertinoIcons.chevron_left, size: 16, color: p.secondary.withValues(alpha: 0.6)),
        ]),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, this.onPressed, this.loading = false});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            onPressed: loading ? null : onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: Brand.red,
              disabledBackgroundColor: Brand.red.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: loading
                ? const CupertinoActivityIndicator(color: Colors.white)
                : Text(label, style: font(16.5, weight: FontWeight.w600, color: Colors.white)),
          ),
        ),
      );
}

class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.color = Brand.gray});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: font(12, weight: FontWeight.w600, color: color)),
      );
}

/// iOS segmented control for a small set of options.
class Segmented<T extends Object> extends StatelessWidget {
  const Segmented({super.key, required this.options, required this.value, required this.onChanged});
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<T>(
        groupValue: value,
        backgroundColor: p.fill,
        thumbColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF636366) : Colors.white,
        children: {for (final e in options.entries) e.key: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(e.value, style: font(13.5, weight: FontWeight.w500, color: p.text)))},
        onValueChanged: (v) => v == null ? null : onChanged(v),
      ),
    );
  }
}

/// A labelled row holding a control (segmented, field…), inside a Section.
class FieldRow extends StatelessWidget {
  const FieldRow({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: font(13, color: Palette.of(context).secondary, weight: FontWeight.w500)),
          const SizedBox(height: 8),
          child,
        ]),
      );
}

/// Plain text field styled to sit inside a Section row.
class InputRow extends StatelessWidget {
  const InputRow({super.key, required this.controller, required this.placeholder, this.icon, this.obscure = false});
  final TextEditingController controller;
  final String placeholder;
  final IconData? icon;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(children: [
        if (icon != null) ...[Icon(icon, color: p.secondary, size: 20), const SizedBox(width: 10)],
        Expanded(
          child: CupertinoTextField.borderless(
            controller: controller,
            placeholder: placeholder,
            obscureText: obscure,
            padding: const EdgeInsets.symmetric(vertical: 12),
            style: font(16, color: p.text),
            placeholderStyle: font(16, color: p.secondary),
            clearButtonMode: OverlayVisibilityMode.editing,
          ),
        ),
      ]),
    );
  }
}

/// Page scaffold with an iOS large title that collapses on scroll.
class LargeTitlePage extends StatelessWidget {
  const LargeTitlePage({super.key, required this.title, required this.slivers, this.trailing});
  final String title;
  final List<Widget> slivers;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return CustomScrollView(slivers: [
      CupertinoSliverNavigationBar(
        largeTitle: Text(title),
        backgroundColor: p.background.withValues(alpha: 0.92),
        border: Border(bottom: BorderSide(color: p.separator, width: 0.5)),
        trailing: trailing,
        automaticallyImplyLeading: false,
        transitionBetweenRoutes: false,
      ),
      const SliverToBoxAdapter(child: SizedBox(height: 12)),
      ...slivers,
      const SliverToBoxAdapter(child: SizedBox(height: 30)),
    ]);
  }
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
        child: Text(text, textAlign: TextAlign.center, style: font(14, color: color ?? Palette.of(context).secondary)),
      );
}
