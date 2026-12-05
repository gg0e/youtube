import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/brain.dart';
import '../data/launch.dart';
import '../theme.dart';
import 'growth_sections.dart';

/// "قناتك الجديدة": best niche for each audience + the launch plan for the first videos.
class ChannelScreen extends StatefulWidget {
  const ChannelScreen({super.key});
  @override
  State<ChannelScreen> createState() => _ChannelScreenState();
}

class _ChannelScreenState extends State<ChannelScreen> {
  int audience = 0, section = 0;
  final done = <int>{};

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final a = audience == 0 ? arabic : english;
    final top = a.picks.first;
    final tabs = SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child: Segmented(
          options: const {0: 'المجال', 1: '30 يوم', 2: 'الربح', 3: 'أفكار'},
          value: section,
          onChanged: (v) => setState(() => section = v),
        ),
      ),
    );
    if (section != 0) {
      return LargeTitlePage(
        title: 'قناتي',
        slivers: [
          tabs,
          SliverToBoxAdapter(
            child: switch (section) {
              1 => const PlanView(),
              2 => const MoneyView(),
              _ => const IdeasView(),
            },
          ),
        ],
      );
    }
    return LargeTitlePage(
      title: 'قناتي',
      slivers: [
        tabs,
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: Segmented(options: const {0: 'جمهور عربي', 1: 'جمهور إنكليزي'}, value: audience, onChanged: (v) => setState(() => audience = v)),
          ),
        ),
        SliverToBoxAdapter(child: _hero(top)),
        SliverToBoxAdapter(
          child: Section(
            header: 'خيارات ثانية',
            children: [
              for (final n in a.picks.skip(1))
                Tile(
                  leading: _scoreDot(n.score),
                  title: n.name,
                  subtitle: '${n.why}\nمثال: ${n.example}',
                  subtitleLines: 4,
                ),
              Tile(
                leading: const IconBadge(CupertinoIcons.nosign, Brand.red),
                title: 'ابتعد عن',
                subtitle: a.avoid,
                subtitleLines: 3,
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 0, 32, 8),
            child: Row(children: [
              Text('خطة الانفجار', style: font(20, weight: FontWeight.w700, color: p.text)),
              const Spacer(),
              Text('${done.length}/${launchPlan.length}', style: font(14, weight: FontWeight.w600, color: Brand.red)),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: done.length / launchPlan.length,
                minHeight: 6,
                color: Brand.red,
                backgroundColor: p.fill,
              ),
            ),
          ),
        ),
        SliverList.builder(itemCount: launchPlan.length, itemBuilder: (c, i) => _step(p, i, launchPlan[i])),
        SliverToBoxAdapter(child: EmptyNote(a.dataNote)),
        SliverToBoxAdapter(
          child: Section(header: 'المجالات ${audience == 0 ? 'العربية' : 'الإنكليزية'} حسب الانفتاح', children: [
            for (final n in [...niches.where((n) => n.english == (audience == 1))]..sort((x, y) => y.openness.compareTo(x.openness)))
              Tile(
                leading: _scoreDot(n.openness),
                title: n.name,
                subtitle: '${n.smallShare}% فيديوهات صغيرة • أكبر 5 قنوات ${n.top5Share}% • ${n.medianMinutes} دقيقة',
              ),
          ]),
        ),
        SliverToBoxAdapter(child: ChannelIdeasView(audience: audience == 0 ? 'ar' : 'en')),
      ],
    );
  }

  Widget _hero(NichePick n) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: HeroCard(
          eyebrow: 'أفضل مجال تبدي بيه',
          title: n.name,
          trailing: ScoreRing(n.score, size: 74, onDark: true),
          children: [
            Text(n.why, style: font(14.5, color: Colors.white.withValues(alpha: 0.85), height: 1.55)),
            const SizedBox(height: 14),
            _heroRow(CupertinoIcons.film, 'الشكل', n.format),
            const SizedBox(height: 8),
            _heroRow(CupertinoIcons.text_quote, 'أول فيديو مقترح', n.example),
          ],
        ),
      );

  Widget _heroRow(IconData icon, String k, String v) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: Brand.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k, style: font(12, weight: FontWeight.w600, color: Brand.gold)),
              Text(v, style: font(14.5, weight: FontWeight.w500, color: Colors.white)),
            ]),
          ),
        ]),
      );

  Widget _scoreDot(int s) => ScoreRing(s, size: 38);

  Widget _step(Palette p, int i, LaunchStep s) {
    final isDone = done.contains(i);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GestureDetector(
        onTap: () => setState(() => isDone ? done.remove(i) : done.add(i)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDone ? Brand.green.withValues(alpha: 0.6) : p.separator),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [
              IconBadge(s.icon, s.color, size: 36),
              const SizedBox(height: 6),
              Text('${i + 1}', style: font(12, weight: FontWeight.w700, color: p.secondary)),
            ]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.title, style: font(16, weight: FontWeight.w600, color: p.text, height: 1.3)),
                const SizedBox(height: 3),
                Text(s.detail, style: font(14, color: p.text.withValues(alpha: 0.8))),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(CupertinoIcons.info_circle, size: 13, color: p.secondary),
                  const SizedBox(width: 4),
                  Expanded(child: Text(s.basis, style: font(12, color: p.secondary))),
                ]),
              ]),
            ),
            const SizedBox(width: 8),
            Icon(isDone ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle, color: isDone ? Brand.green : p.separator, size: 24),
          ]),
        ),
      ),
    );
  }
}
