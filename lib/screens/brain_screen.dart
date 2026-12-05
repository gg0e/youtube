import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/brain.dart';
import '../theme.dart';
import 'ab_lab_screen.dart';
import 'predictor_screen.dart';
import 'signals_screen.dart';
import 'drift_screen.dart';
import 'experiments_screen.dart';
import 'inside_screen.dart';
import 'weights_screen.dart';
import 'simulator_screen.dart';
import 'targets_screen.dart';

class BrainScreen extends StatefulWidget {
  const BrainScreen({super.key});
  @override
  State<BrainScreen> createState() => _BrainScreenState();
}

class _BrainScreenState extends State<BrainScreen> {
  String query = '';

  List<Rule> get shown {
    final q = query.trim();
    if (q.isEmpty) return rules;
    return rules.where((r) => r.title.contains(q) || r.detail.contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'الأسرار',
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: GestureDetector(
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: SimulatorScreen()))),
              child: HeroCard(
                eyebrow: 'مختبر تفاعلي',
                title: 'جرّب الخوارزمية بإيدك',
                trailing: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(gradient: brandGradient, shape: BoxShape.circle),
                  child: const Icon(CupertinoIcons.slider_horizontal_3, color: Colors.white, size: 26),
                ),
                children: [
                  Text(
                    'حرّك نسبة النقر والاحتفاظ والطول، وشوف شلون يوتيوب يكبّر جمهور الفيديو موجة بعد موجة، أو يوقفه.',
                    style: font(14, color: Colors.white.withValues(alpha: 0.85), height: 1.55),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Section(children: [
            Tile(
              leading: const IconBadge(CupertinoIcons.flowchart_fill, Brand.purple),
              title: 'داخل الخوارزمية',
              subtitle: 'رحلة الفيديو خطوة بخطوة، وشنو بإيدك بكل خطوة',
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: InsideScreen()))),
            ),
            Tile(
              leading: const IconBadge(CupertinoIcons.scope, Brand.green),
              title: 'أرقامك المستهدفة',
              subtitle: 'الأرقام اللي لازم توصلها بأول شهر حتى تنفجر',
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: TargetsScreen()))),
            ),
            Tile(
              leading: const IconBadge(CupertinoIcons.chart_bar_square_fill, Brand.gold),
              title: 'الأوزان الثقيلة',
              subtitle: 'نماذج تقلّد يوتيوب وتكشف شنو أكثر شي يأثر',
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: WeightsScreen()))),
            ),
            Tile(
              leading: const IconBadge(CupertinoIcons.lab_flask_solid, Brand.teal),
              title: 'تجاربنا المباشرة',
              subtitle: 'تجارب سويناها على يوتيوب نفسه، بالأرقام',
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: ExperimentsScreen()))),
            ),
            Tile(
              leading: const IconBadge(CupertinoIcons.gauge, Brand.red),
              title: 'مختبر قناتي (A/B)',
              subtitle: 'سجّل فيديوهاتك وتعلّم أوزان قناتك إنت بالذات',
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: AbLabScreen()))),
            ),
            Tile(
              leading: const IconBadge(CupertinoIcons.wand_stars, Brand.blue),
              title: 'متنبّئ قناتي',
              subtitle: 'نموذج مُدرَّب على فيديوهاتك يتنبّأ بالفيديو الجاي',
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: PredictorScreen()))),
            ),
            Tile(
              leading: const IconBadge(CupertinoIcons.waveform_path_ecg, Brand.teal),
              title: 'فاحص الإشارات',
              subtitle: 'شوف شنو يراقب يوتيوب بأي فيديو نقطة نقطة',
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: SignalsScreen()))),
            ),
            Tile(
              leading: const IconBadge(CupertinoIcons.radiowaves_left, Brand.orange),
              title: 'رصد انجراف الخوارزمية',
              subtitle: 'لقطات دورية تكشف متى يتغيّر سلوك يوتيوب',
              onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: DriftScreen()))),
            ),
          ]),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: CupertinoSearchTextField(
              placeholder: 'دوّر بالأسرار: شورتس، صورة، ربح…',
              style: font(16, color: p.text),
              placeholderStyle: font(16, color: p.secondary),
              backgroundColor: p.fill,
              onChanged: (v) => setState(() => query = v),
            ),
          ),
        ),
        if (query.trim().isNotEmpty && shown.isEmpty) const SliverToBoxAdapter(child: EmptyNote('ما لكيت سر بهاي الكلمة.')),
        if (query.trim().isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Row(
                children: [
                  for (final s in Source.values)
                    Expanded(
                      child: Container(
                        margin: const EdgeInsetsDirectional.only(end: 8),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
                        child: Column(
                          children: [
                            Text(
                              '${rules.where((r) => r.source == s).length}',
                              style: font(22, weight: FontWeight.w700, color: s.color),
                            ),
                            Text(
                              s.label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              style: font(11, color: p.secondary, height: 1.2),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        for (final s in Source.values)
          if (shown.any((r) => r.source == s))
            SliverToBoxAdapter(
              child: Section(
                header: s.label,
                children: [
                  for (final r in shown.where((r) => r.source == s))
                    Tile(leading: IconBadge(r.icon, s.color), title: r.title, subtitle: r.detail, onTap: () => _open(context, r)),
                ],
              ),
            ),
      ],
    );
  }

  void _open(BuildContext context, Rule r) {
    final p = Palette.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: p.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(r.icon, r.source.color, size: 52),
              const SizedBox(height: 14),
              Text(
                r.title,
                style: font(22, weight: FontWeight.w700, color: p.text),
              ),
              const SizedBox(height: 8),
              Text(r.detail, style: font(16, color: p.text, height: 1.6)),
              const SizedBox(height: 18),
              Row(
                children: [
                  Icon(r.source.icon, size: 16, color: r.source.color),
                  const SizedBox(width: 6),
                  Text(
                    r.source.label,
                    style: font(13.5, weight: FontWeight.w600, color: r.source.color),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                r.ref,
                textDirection: TextDirection.ltr,
                style: font(12.5, color: p.secondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
