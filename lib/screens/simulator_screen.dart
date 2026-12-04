import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/scoring.dart';
import '../services/simulator.dart';
import '../theme.dart';

/// "جرّب الخوارزمية": move the levers and watch how the reach waves grow or die.
class SimulatorScreen extends StatefulWidget {
  const SimulatorScreen({super.key});
  @override
  State<SimulatorScreen> createState() => _SimulatorScreenState();
}

class _SimulatorScreenState extends State<SimulatorScreen> {
  double ctr = 4.5, avp = 40, minutes = 12, likes = 4;
  static const baseCtr = 4.5, baseAvp = 40.0, baseMin = 12.0;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final r = simulate(SimInput(
      ctr: ctr,
      avgViewPct: avp,
      minutes: minutes,
      likeRate: likes,
      baseCtr: baseCtr,
      baseAvgViewPct: baseAvp,
      baseMinutes: baseMin,
    ));
    final good = r.score >= 1;
    return LargeTitlePage(
      title: 'جرّب الخوارزمية',
      showSettings: false,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: HeroCard(
              eyebrow: 'بعد ${r.waves.length} موجات عرض',
              title: '${fmt(r.totalViews)} مشاهدة',
              trailing: ScoreRing((r.score * 50).clamp(0, 100).round(), size: 74, onDark: true),
              children: [
                Text(
                  good
                      ? 'فيديوك يعطي وقت مشاهدة لكل ظهور أكثر من المعتاد بـ ${((r.score - 1) * 100).round()}%، فيوتيوب يكبّر الجمهور كل موجة.'
                      : 'فيديوك يعطي وقت مشاهدة لكل ظهور أقل من المعتاد بـ ${((1 - r.score) * 100).round()}%، فيوتيوب يصغّر الجمهور ويوقف.',
                  style: font(14, color: Colors.white.withValues(alpha: 0.85), height: 1.55),
                ),
                const SizedBox(height: 14),
                SizedBox(height: 120, child: _Bars(r.waves)),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Section(
            header: 'حرّك الأرقام',
            footer: 'المعتاد بالمجال: نقر $baseCtr%، يكمّلون $baseAvp%، طول $baseMin دقيقة.',
            children: [
              _slider(p, 'نسبة النقر (الصورة والعنوان)', '${ctr.toStringAsFixed(1)}%', ctr, 1, 15, (v) => ctr = v),
              _slider(p, 'شكد يكمّلون من الفيديو', '${avp.round()}%', avp, 10, 90, (v) => avp = v),
              _slider(p, 'طول الفيديو', '${minutes.round()} دقيقة', minutes, 1, 40, (v) => minutes = v),
              _slider(p, 'نسبة اللايك', '${likes.toStringAsFixed(1)}%', likes, 0.5, 10, (v) => likes = v),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: Section(header: 'شنو تتعلم من هنا', children: [
            Tile(
              leading: const IconBadge(CupertinoIcons.multiply, Brand.red),
              title: 'الأرقام تنضرب ببعض',
              subtitle: 'النقر × شكد يكمّلون × الطول. إذا وحدة ضعيفة تسحب الكل. صورة قوية وفيديو ممل = خسارة.',
              subtitleLines: 3,
            ),
            const Tile(
              leading: IconBadge(CupertinoIcons.chart_bar_alt_fill, Brand.gold),
              title: 'الفرق الصغير يصير ضخم',
              subtitle: 'جرّب ترفع النقر من 4.5% لـ 6%: الموجات تتضاعف لأن كل موجة تبني على اللي قبلها.',
              subtitleLines: 3,
            ),
            const Tile(
              leading: IconBadge(CupertinoIcons.arrow_down_right, Brand.blue),
              title: 'تحت المعتاد = توقف سريع',
              subtitle: 'هذا ليش قنوات تاخذ 100 مشاهدة بس: الفيديو ما عبر أول اختبار، فيوتيوب وقف العرض بعد موجتين.',
              subtitleLines: 3,
            ),
          ]),
        ),
        const SliverToBoxAdapter(
          child: EmptyNote('نموذج تعليمي مبني على أبحاث مهندسي يوتيوب، مو كود يوتيوب الحقيقي. يورّيك اتجاه كل رقم وشكد يأثر.'),
        ),
      ],
    );
  }

  Widget _slider(Palette p, String label, String value, double v, double min, double max, void Function(double) set) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
        child: Column(children: [
          Row(children: [
            Expanded(child: Text(label, style: font(15, color: p.text))),
            Text(value, style: font(15, weight: FontWeight.w700, color: Brand.red)),
          ]),
          CupertinoSlider(value: v, min: min, max: max, activeColor: Brand.red, onChanged: (x) => setState(() => set(x))),
        ]),
      );
}

class _Bars extends StatelessWidget {
  const _Bars(this.waves);
  final List<Wave> waves;

  @override
  Widget build(BuildContext context) {
    final maxV = waves.map((w) => w.impressions).fold<double>(1, (a, b) => b > a ? b : a);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final w in waves)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Flexible(
                child: FractionallySizedBox(
                  heightFactor: (w.impressions / maxV).clamp(0.03, 1),
                  child: Container(decoration: BoxDecoration(gradient: brandGradient, borderRadius: BorderRadius.circular(5))),
                ),
              ),
              const SizedBox(height: 4),
              Text('${w.index}', style: font(10, color: Colors.white.withValues(alpha: 0.6))),
            ]),
          ),
        ),
    ]);
  }
}
