import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Visual identity of "مختبر" — one brand colour, neutral iOS-style greys, light + dark.
class Brand {
  static const red = Color(0xFFE8461A);
  static const gold = Color(0xFFE8962E);
  static const cream = Color(0xFFF3DBB7);
  static const navy = Color(0xFF070A18);
  static const redDark = Color(0xFFC2330C);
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
    background: Color(0xFF05070F),
    surface: Color(0xFF121626),
    text: Color(0xFFF5F2EC),
    secondary: Color(0xFF8C91A6),
    separator: Color(0xFF232840),
    fill: Color(0xFF1E2337),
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

/// The app logo (the designed icon).
class LabLogo extends StatelessWidget {
  const LabLogo({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.23),
        child: Image.asset('assets/logo.png', width: size, height: size, filterQuality: FilterQuality.high),
      );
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
        child: Opacity(
          opacity: loading ? 0.6 : 1,
          child: Container(
            height: 54,
            decoration: BoxDecoration(
              gradient: brandGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Brand.red.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: loading ? null : onPressed,
                child: Center(
                  child: loading
                      ? const CupertinoActivityIndicator(color: Colors.white)
                      : Text(label, style: font(17, weight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Orange → gold, taken from the icon.
const brandGradient = LinearGradient(
  begin: AlignmentDirectional.centerEnd,
  end: AlignmentDirectional.centerStart,
  colors: [Brand.red, Color(0xFFF07A22), Brand.gold],
);

/// Premium navy card with metallic glow, used for the most important content on a page.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.eyebrow, required this.title, this.trailing, this.children = const []});
  final String eyebrow, title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF1A1F3A), Brand.navy],
        ),
        border: Border.all(color: Brand.gold.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(
          top: -60,
          left: -40,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Brand.red.withValues(alpha: 0.35), Brand.red.withValues(alpha: 0)]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ShaderMask(
                    shaderCallback: (r) => brandGradient.createShader(r),
                    child: Text(eyebrow, style: font(13, weight: FontWeight.w700, color: Colors.white)),
                  ),
                  const SizedBox(height: 4),
                  Text(title, style: font(26, weight: FontWeight.w700, color: Colors.white, height: 1.25)),
                ]),
              ),
              ?trailing,
            ]),
            if (children.isNotEmpty) const SizedBox(height: 12),
            ...children,
          ]),
        ),
      ]),
    );
  }
}

/// Circular score 0..100 with the brand gradient.
class ScoreRing extends StatelessWidget {
  const ScoreRing(this.score, {super.key, this.size = 64, this.onDark = false});
  final int score;
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(score / 100, onDark ? Colors.white.withValues(alpha: 0.12) : p.fill, size * 0.1),
        child: Center(
          child: Text('$score', style: font(size * 0.32, weight: FontWeight.w700, color: onDark ? Colors.white : p.text, height: 1)),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.track, this.stroke);
  final double value, stroke;
  final Color track;

  @override
  void paint(Canvas canvas, Size s) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, s.width - stroke, s.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 6.2832, false, base..color = track);
    canvas.drawArc(
      rect,
      -1.5708,
      6.2832 * value,
      false,
      base
        ..color = Brand.red
        ..shader = const SweepGradient(colors: [Brand.gold, Brand.red, Brand.gold]).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.value != value || o.track != track;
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
  const InputRow({super.key, required this.controller, required this.placeholder, this.icon, this.obscure = false, this.number = false});
  final TextEditingController controller;
  final String placeholder;
  final IconData? icon;
  final bool obscure;
  final bool number;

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
            keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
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
/// Set by the app shell; pages show a settings button when it is set.
VoidCallback? openSettings;

class LargeTitlePage extends StatelessWidget {
  const LargeTitlePage({super.key, required this.title, required this.slivers, this.trailing, this.showSettings = true});
  final String title;
  final List<Widget> slivers;
  final Widget? trailing;
  final bool showSettings;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final settings = showSettings && openSettings != null
        ? CupertinoButton(padding: EdgeInsets.zero, onPressed: openSettings, child: Icon(CupertinoIcons.gear, color: p.text, size: 24))
        : null;
    return CustomScrollView(slivers: [
      CupertinoSliverNavigationBar(
        largeTitle: Text(title),
        backgroundColor: p.background.withValues(alpha: 0.92),
        border: Border(bottom: BorderSide(color: p.separator, width: 0.5)),
        trailing: trailing ?? settings,
        automaticallyImplyLeading: !showSettings,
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

/// An estimated progress bar with a 0–100% counter, for long AI calls that give
/// no real progress. It climbs toward ~95% over [estimateSeconds] so the user
/// sees how much is left; it is removed by the parent when the result arrives.
class AnalyzingBar extends StatefulWidget {
  const AnalyzingBar(this.label, {super.key, this.estimateSeconds = 75});
  final String label;
  final int estimateSeconds;
  @override
  State<AnalyzingBar> createState() => _AnalyzingBarState();
}

class _AnalyzingBarState extends State<AnalyzingBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(seconds: widget.estimateSeconds))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            final v = (_c.value * 0.95).clamp(0.0, 0.95);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(widget.label, style: font(14.5, weight: FontWeight.w600, color: p.text))),
                Text('${(v * 100).round()}%', style: font(16, weight: FontWeight.w800, color: Brand.red)),
              ]),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: v, minHeight: 8, backgroundColor: p.fill, color: Brand.red),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
