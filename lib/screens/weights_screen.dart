import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/experiments.dart';
import '../theme.dart';

/// "الأوزان الثقيلة": weights read from our own models that imitate YouTube's behaviour.
class WeightsScreen extends StatelessWidget {
  const WeightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'الأوزان الثقيلة',
      showSettings: false,
      slivers: [
        const SliverToBoxAdapter(
          child: EmptyNote('درّبنا نماذج ذكاء اصطناعي تقلّد تصرف يوتيوب من بياناتنا، واختبرناها 20 مرة (تحقق متقاطع) حتى الأوزان تثبت. هاي أوزان نموذجنا اللي يحاكي يوتيوب، مو أرقام يوتيوب الداخلية. "الدقة" من 1: كل ما قربت لـ 1 النموذج أصدق.'),
        ),
        for (final m in imitationModels)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(m.title, style: font(20, weight: FontWeight.w700, color: p.text)),
                        Text(m.question, style: font(13.5, color: p.secondary)),
                      ]),
                    ),
                    Column(children: [
                      ScoreRing((m.auc * 100).round(), size: 56),
                      const SizedBox(height: 2),
                      Text('دقة', style: font(11, color: p.secondary)),
                    ]),
                  ]),
                  const SizedBox(height: 14),
                  for (final w in m.weights) _row(p, w),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Brand.gold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                    child: Text(m.takeaway, style: font(14, weight: FontWeight.w500, color: p.text)),
                  ),
                  const SizedBox(height: 6),
                  Text('${m.n} مثال • الدقة ${m.auc >= 0.8 ? 'عالية' : m.auc >= 0.65 ? 'متوسطة' : 'واطية'} (${m.auc.toStringAsFixed(2)} من 1)',
                      style: font(11.5, color: p.secondary)),
                ]),
              ),
            ),
          ),
      ],
    );
  }

  Widget _row(Palette p, Weight w) {
    final color = w.direction > 0 ? Brand.green : w.direction < 0 ? Brand.red : Brand.gray;
    final icon = w.direction > 0 ? CupertinoIcons.arrow_up : w.direction < 0 ? CupertinoIcons.arrow_down : CupertinoIcons.minus;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(w.name, style: font(13.5, color: p.text))),
          Text('${w.weight.toStringAsFixed(1)}%', style: font(13.5, weight: FontWeight.w700, color: p.text)),
        ]),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: (w.weight / 60).clamp(0, 1).toDouble(), minHeight: 8, backgroundColor: p.fill, color: color),
        ),
      ]),
    );
  }
}
