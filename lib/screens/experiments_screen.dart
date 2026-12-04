import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/experiments.dart';
import '../theme.dart';

/// "تجاربنا": controlled experiments we ran on YouTube ourselves, with the measured numbers.
class ExperimentsScreen extends StatelessWidget {
  const ExperimentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'تجاربنا',
      showSettings: false,
      slivers: [
        const SliverToBoxAdapter(
          child: EmptyNote('تجارب سويناها بإيدنا على يوتيوب: متصفحات جديدة بدون حساب، نتحكم بشي واحد ونقيس شنو يتغير. مراقبة بس، بدون أي تلاعب.'),
        ),
        SliverToBoxAdapter(child: _decisionWindow(context)),
        for (final (i, e) in experiments.indexed)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(gradient: brandGradient, shape: BoxShape.circle),
                      child: Text('${i + 1}', style: font(14, weight: FontWeight.w700, color: Colors.white)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(e.question, style: font(17, weight: FontWeight.w700, color: p.text))),
                  ]),
                  const SizedBox(height: 8),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(CupertinoIcons.lab_flask, size: 15, color: p.secondary),
                    const SizedBox(width: 6),
                    Expanded(child: Text(e.method, style: font(13, color: p.secondary))),
                  ]),
                  const SizedBox(height: 14),
                  for (final b in e.bars) _bar(p, b, e.unit, e.maxValue),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Brand.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: 'السر: ', style: font(14.5, weight: FontWeight.w700, color: Brand.red)),
                      TextSpan(text: e.finding, style: font(14.5, weight: FontWeight.w500, color: p.text)),
                    ])),
                  ),
                  const SizedBox(height: 6),
                  Text(e.note, style: font(11.5, color: p.secondary)),
                ]),
              ),
            ),
          ),
      ],
    );
  }

  Widget _decisionWindow(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('شوكت يقرر يوتيوب مصير القناة؟', style: font(17, weight: FontWeight.w700, color: p.text)),
          const SizedBox(height: 4),
          Text('درّبنا نموذج يتنبأ بالقناة الصاروخية من بيانات لحد كل أسبوع. كل ما العمود أعلى، يعني المصير صار أوضح.', style: font(12.5, color: p.secondary)),
          const SizedBox(height: 16),
          SizedBox(
            height: 130,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final (label, auc) in decisionWindow)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text('${(auc * 100).round()}', style: font(10, weight: FontWeight.w700, color: p.text)),
                      const SizedBox(height: 2),
                      FractionallySizedBox(
                        widthFactor: 1,
                        child: Container(
                          height: 90 * ((auc - 0.5) / 0.5).clamp(0.05, 1),
                          decoration: BoxDecoration(
                            gradient: auc >= 0.85 ? null : brandGradient,
                            color: auc >= 0.85 ? Brand.green : null,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(label.replaceAll('أسبوع ', ''), style: font(10, color: p.secondary)),
                    ]),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Brand.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: 'السر: ', style: font(14.5, weight: FontWeight.w700, color: Brand.red)),
              TextSpan(
                text: 'بأول أسبوع التنبؤ شبه حظ (56%)، وما يصير قوي إلا بالأسبوع 8–12. يعني مصير قناتك ينحسم على مدى شهرين–ثلاثة، مو من فيديو واحد. استمر ولا تيأس بدري.',
                style: font(14.5, weight: FontWeight.w500, color: p.text),
              ),
            ])),
          ),
          const SizedBox(height: 6),
          Text('الأرقام دقة التنبؤ من 50 (حظ) لـ 100 (مؤكد). من تحليل 12 ألف قناة.', style: font(11.5, color: p.secondary)),
        ]),
      ),
    );
  }

  Widget _bar(Palette p, (String, double) b, String unit, double max) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          SizedBox(width: 92, child: Text(b.$1, style: font(12.5, color: p.text))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(value: (b.$2 / max).clamp(0, 1).toDouble(), minHeight: 12, backgroundColor: p.fill, color: Brand.red),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text('${b.$2 % 1 == 0 ? b.$2.round() : b.$2.toStringAsFixed(2)}$unit',
                textAlign: TextAlign.end, style: font(13, weight: FontWeight.w700, color: p.text)),
          ),
        ]),
      );
}
