import 'package:flutter/material.dart';

import '../data/brain.dart';
import '../theme.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sorted = [...niches]..sort((a, b) => b.openness.compareTo(a.openness));
    return ListView(padding: const EdgeInsets.all(16), children: [
      const ScreenTitle('🗺️ خريطة المجالات', 'وين يوتيوب يفتح الباب للقنوات الجديدة'),
      for (final n in sorted) _niche(n),
      const SizedBox(height: 8),
      Glass(
        child: Text(
          'الأرقام من المشاهدين الوهميين (ديسمبر 2026). كل ما يشتغلون أكثر، تنضاف مجالات جديدة وتصير الأرقام أدق.',
          style: Lab.body(13, Lab.muted),
        ),
      ),
    ]);
  }

  Widget _niche(Niche n) {
    final open = n.openness;
    final color = open >= 60 ? Lab.good : open >= 40 ? Lab.warn : Lab.accent;
    final label = open >= 60 ? 'مفتوح' : open >= 40 ? 'متوسط' : 'مسكّر';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Glass(
        borderColor: color.withValues(alpha: 0.5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(n.name, style: Lab.title(22))),
            Pill(label, color: color),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: open / 100, minHeight: 12, color: color, backgroundColor: Colors.white12),
          ),
          const SizedBox(height: 6),
          Text('درجة الانفتاح $open/100', style: Lab.body(14, color, FontWeight.w800)),
          const SizedBox(height: 6),
          Text('• ${n.smallShare}% من الاقتراحات فيديوهات صغيرة (تحت 10 آلاف مشاهدة).', style: Lab.body(14)),
          Text('• أكبر 5 قنوات ماخذة ${n.top5Share}% من الاقتراحات.', style: Lab.body(14)),
          Text('• الطول المعتاد ${n.medianMinutes} دقيقة.', style: Lab.body(14)),
        ]),
      ),
    );
  }
}
