import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/experiments.dart';
import '../services/scoring.dart';
import '../theme.dart';

/// "أرقامك المستهدفة": the concrete month-1 numbers that separate rocket channels.
class TargetsScreen extends StatelessWidget {
  const TargetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'أرقامك المستهدفة',
      showSettings: false,
      slivers: [
        const SliverToBoxAdapter(
          child: EmptyNote('أرقام الشهر الأول اللي تفصل القناة الصاروخية عن غيرها، من تحليل 12 ألف قناة. صوّبها كهدف.'),
        ),
        for (final t in targets)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(t.name, style: font(16, weight: FontWeight.w700, color: p.text))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (t.lift >= 2 ? Brand.green : Brand.gray).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('×${t.lift} فرصة', style: font(13, weight: FontWeight.w700, color: t.lift >= 2 ? Brand.green : Brand.gray)),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _barRow(p, 'القناة الصاروخية', t.rocketValue, t.rocketValue, Brand.green, t.unit),
                  const SizedBox(height: 8),
                  _barRow(p, 'باقي القنوات', t.restValue, t.rocketValue, Brand.gray, t.unit),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Brand.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                    child: Text.rich(TextSpan(children: [
                      const TextSpan(text: '🎯 '),
                      TextSpan(text: 'صوّب على ${fmt(t.line)} ${t.unit} ', style: font(14.5, weight: FontWeight.w700, color: Brand.red)),
                      TextSpan(
                        text: t.lift >= 2
                            ? 'لكل فيديو بأول شهر. فوق هالخط فرصتك تقفز 7 أضعاف.'
                            : 'لكل ألف مشاهدة. بس انتبه: هذا الرقم ما يفرق هواي — المشاهدات هي الأهم.',
                        style: font(14.5, color: p.text),
                      ),
                    ])),
                  ),
                ]),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Section(
            header: 'مشتركين لكل 1000 مشاهدة (هدف الصاروخية حسب الفئة)',
            footer: 'كل ما العنوان والنهاية يطلبون الاشتراك بذكاء، يرتفع الرقم. بس تذكّر: المشاهدات أهم من التحويل.',
            children: [
              for (final (c, v) in conversionByCategory)
                Tile(
                  leading: IconBadge(CupertinoIcons.person_add_solid, v >= 40 ? Brand.green : v >= 20 ? Brand.gold : Brand.gray, size: 28),
                  title: c,
                  trailing: Text('$v', style: font(16, weight: FontWeight.w700, color: p.text)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _barRow(Palette p, String label, double val, double max, Color color, String unit) => Row(children: [
        SizedBox(width: 96, child: Text(label, style: font(13, color: p.text))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: (val / max).clamp(0.02, 1).toDouble(), minHeight: 16, backgroundColor: p.fill, color: color),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 62, child: Text(fmt(val), textAlign: TextAlign.end, style: font(13, weight: FontWeight.w700, color: p.text))),
      ]);
}
