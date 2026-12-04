import 'package:flutter/material.dart';

import '../data/brain.dart';
import '../theme.dart';

class BrainScreen extends StatelessWidget {
  const BrainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'الأسرار',
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Row(children: [
              for (final s in Source.values)
                Expanded(
                  child: Container(
                    margin: const EdgeInsetsDirectional.only(end: 8),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
                    child: Column(children: [
                      Text('${rules.where((r) => r.source == s).length}', style: font(22, weight: FontWeight.w700, color: s.color)),
                      Text(s.label, textAlign: TextAlign.center, maxLines: 2, style: font(11, color: p.secondary, height: 1.2)),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
        for (final s in Source.values)
          SliverToBoxAdapter(
            child: Section(
              header: s.label,
              children: [
                for (final r in rules.where((r) => r.source == s))
                  Tile(
                    leading: IconBadge(r.icon, s.color),
                    title: r.title,
                    subtitle: r.detail,
                    onTap: () => _open(context, r),
                  ),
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
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            IconBadge(r.icon, r.source.color, size: 52),
            const SizedBox(height: 14),
            Text(r.title, style: font(22, weight: FontWeight.w700, color: p.text)),
            const SizedBox(height: 8),
            Text(r.detail, style: font(16, color: p.text, height: 1.6)),
            const SizedBox(height: 18),
            Row(children: [
              Icon(r.source.icon, size: 16, color: r.source.color),
              const SizedBox(width: 6),
              Text(r.source.label, style: font(13.5, weight: FontWeight.w600, color: r.source.color)),
            ]),
            const SizedBox(height: 4),
            Text(r.ref, textDirection: TextDirection.ltr, style: font(12.5, color: p.secondary)),
          ]),
        ),
      ),
    );
  }
}
