import 'package:flutter/material.dart';

import '../data/brain.dart';
import '../theme.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sorted = [...niches]..sort((a, b) => b.openness.compareTo(a.openness));
    return LargeTitlePage(
      title: 'المجالات',
      slivers: [
        const SliverToBoxAdapter(child: EmptyNote('وين يوتيوب يفتح الباب للقنوات الجديدة، حسب اللي شافوه المشاهدين الوهميين.')),
        for (final (i, n) in sorted.indexed) SliverToBoxAdapter(child: _NicheCard(rank: i + 1, n: n)),
        const SliverToBoxAdapter(
          child: EmptyNote('الأرقام من ديسمبر 2026. كل ما يشتغلون المشاهدين الوهميين أكثر، تنضاف مجالات وتصير الأرقام أدق.'),
        ),
      ],
    );
  }
}

class _NicheCard extends StatelessWidget {
  const _NicheCard({required this.rank, required this.n});
  final int rank;
  final Niche n;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final open = n.openness;
    final color = open >= 70 ? Brand.green : open >= 50 ? Brand.orange : Brand.red;
    final label = open >= 70 ? 'مفتوح' : open >= 50 ? 'متوسط' : 'مسكّر';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          SizedBox(
            width: 64,
            height: 64,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(
                child: CircularProgressIndicator(value: open / 100, strokeWidth: 6, color: color, backgroundColor: p.fill, strokeCap: StrokeCap.round),
              ),
              Text('$open', style: font(18, weight: FontWeight.w700, color: p.text)),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('$rank. ${n.name}', style: font(17, weight: FontWeight.w600, color: p.text)),
                const Spacer(),
                Tag(label, color: color),
              ]),
              const SizedBox(height: 6),
              _line(p, 'فيديوهات صغيرة بالاقتراحات', '${n.smallShare}%'),
              _line(p, 'حصة أكبر 5 قنوات', '${n.top5Share}%'),
              _line(p, 'الطول المعتاد', '${n.medianMinutes} د'),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _line(Palette p, String k, String v) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(children: [
          Expanded(child: Text(k, style: font(13, color: p.secondary))),
          Text(v, style: font(13, weight: FontWeight.w600, color: p.text)),
        ]),
      );
}
