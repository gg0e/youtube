import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/analytics.dart';
import '../services/scoring.dart';
import '../services/youtube_api.dart';
import '../theme.dart';
import 'compare_screen.dart';
import 'studio_section.dart';

/// Channel statistics: every published video, judged against the channel itself, with reasons.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

enum _Filter { all, hits, weak, shorts }

class _StatsScreenState extends State<StatsScreen> {
  static const _pref = 'my_channel';
  final input = TextEditingController();
  bool loading = false;
  String? error;
  ChannelReport? report;
  ChannelAnalysis? analysis;
  _Filter filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final saved = p.getString(_pref);
      if (saved != null && mounted) {
        input.text = saved;
        load();
      }
    });
  }

  Future<void> load() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await YouTubeApi().channelReport(input.text);
      (await SharedPreferences.getInstance()).setString(_pref, input.text.trim());
      setState(() {
        report = r;
        analysis = analyseChannel(r);
      });
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final r = report, a = analysis;
    return LargeTitlePage(
      title: 'الإحصائيات',
      slivers: [
        SliverToBoxAdapter(
          child: Section(
            header: 'قناتك',
            children: [
              InputRow(controller: input, placeholder: 'رابط القناة لو @اسمها', icon: CupertinoIcons.person_crop_circle),
              Tile(
                leading: const IconBadge(CupertinoIcons.arrow_right_arrow_left, Brand.purple),
                title: 'قارن فيديوين',
                onTap: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const Scaffold(body: CompareScreen(pushed: true)))),
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton(r == null ? 'حلل القناة' : 'حدّث التحليل', onPressed: load, loading: loading)),
        if (loading) const SliverToBoxAdapter(child: AnalyzingBar('جاري تحليل القناة', estimateSeconds: 45)),
        if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
        SliverToBoxAdapter(child: StudioSection(publicVideos: r?.videos ?? const [])),
        if (r == null && error == null && !loading)
          const SliverToBoxAdapter(
            child: EmptyNote('حط رابط قناتك، ويطلع لك كل فيديو منشور: ضرب لو لا، وليش. كل فيديو ينقارن بمعدل قناتك نفسها.'),
          ),
        if (r != null && a != null) ...[
          SliverToBoxAdapter(child: _hero(r, a)),
          SliverToBoxAdapter(child: _insights(p, a)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Segmented(
                options: const {_Filter.all: 'الكل', _Filter.hits: 'ضربت', _Filter.weak: 'ضعيفة', _Filter.shorts: 'شورتس'},
                value: filter,
                onChanged: (v) => setState(() => filter = v),
              ),
            ),
          ),
          SliverList.builder(
            itemCount: _filtered(a).length,
            itemBuilder: (c, i) => _videoRow(p, _filtered(a)[i], a),
          ),
          const SliverToBoxAdapter(
            child: EmptyNote('هاي القائمة من الأرقام العلنية. للأرقام الداخلية (وين يطلع المشاهد، ومن وين إجت المشاهدات) سجل دخول بقناتك فوك.'),
          ),
        ],
      ],
    );
  }

  List<VideoAnalysis> _filtered(ChannelAnalysis a) => switch (filter) {
        _Filter.all => a.videos,
        _Filter.hits => a.videos.where((x) => x.verdict == Verdict.hit).toList(),
        _Filter.weak => a.videos.where((x) => x.verdict == Verdict.weak).toList(),
        _Filter.shorts => a.videos.where((x) => isShort(x.v)).toList(),
      };

  Widget _hero(ChannelReport r, ChannelAnalysis a) {
    final c = r.channel;
    Widget stat(String v, String k) => Expanded(
          child: Column(children: [
            Text(v, style: font(20, weight: FontWeight.w700, color: Colors.white)),
            Text(k, style: font(12, color: Colors.white.withValues(alpha: 0.65))),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: HeroCard(
        eyebrow: 'عمر القناة ${c.ageDays} يوم',
        title: c.title,
        trailing: CircleAvatar(
          radius: 30,
          backgroundColor: Colors.white12,
          backgroundImage: r.avatar.isEmpty ? null : NetworkImage(r.avatar),
        ),
        children: [
          const SizedBox(height: 6),
          Row(children: [
            stat(fmt(c.subs), 'مشترك'),
            stat(fmt(c.totalViews), 'مشاهدة'),
            stat('${c.videoCount}', 'فيديو'),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(CupertinoIcons.chart_bar_alt_fill, color: Brand.gold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'المعتاد: ${fmt(a.medianLong)} مشاهدة للفيديو الطويل${a.medianShort > 0 ? '، و${fmt(a.medianShort)} للشورتس' : ''}. كل فيديو ينقاس على هذا.',
                  style: font(13.5, color: Colors.white),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _insights(Palette p, ChannelAnalysis a) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: a.insights.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (c, i) {
              final s = a.insights[i];
              final color = s.positive == null ? Brand.blue : (s.positive! ? Brand.green : Brand.red);
              return Container(
                width: 168,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.title, style: font(12.5, weight: FontWeight.w600, color: p.secondary)),
                  const SizedBox(height: 2),
                  Text(s.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: font(20, weight: FontWeight.w700, color: color)),
                  const Spacer(),
                  Text(s.detail, maxLines: 3, overflow: TextOverflow.ellipsis, style: font(11.5, color: p.secondary, height: 1.3)),
                ]),
              );
            },
          ),
        ),
      );

  (String, Color) _badge(VideoAnalysis x) => switch (x.verdict) {
        Verdict.hit => ('ضرب ×${x.ratio.toStringAsFixed(1)}', Brand.green),
        Verdict.normal => ('عادي ×${x.ratio.toStringAsFixed(1)}', Brand.blue),
        Verdict.weak => ('ضعيف ×${x.ratio.toStringAsFixed(1)}', Brand.red),
        Verdict.tooNew => ('جديد', Brand.gold),
      };

  Widget _videoRow(Palette p, VideoAnalysis x, ChannelAnalysis a) {
    final v = x.v;
    final (label, color) = _badge(x);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GestureDetector(
        onTap: () => _detail(p, x),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 120,
                height: 68,
                child: Stack(fit: StackFit.expand, children: [
                  Image.network(v.thumb, fit: BoxFit.cover, errorBuilder: (_, _, _) => ColoredBox(color: p.fill)),
                  Positioned(
                    bottom: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(4)),
                      child: Text(fmtDuration(v.durationSec), style: font(10.5, weight: FontWeight.w600, color: Colors.white)),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: font(14, weight: FontWeight.w600, color: p.text, height: 1.3)),
                const SizedBox(height: 4),
                Row(children: [
                  Tag(label, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('${fmt(v.views)} • ${_ago(v)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: font(12, color: p.secondary)),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  String _ago(VideoInfo v) {
    final h = v.hoursSince;
    if (h < 24) return 'قبل ${h.round()} ساعة';
    if (h < 24 * 30) return 'قبل ${(h / 24).round()} يوم';
    if (h < 24 * 365) return 'قبل ${(h / 720).round()} شهر';
    return 'قبل ${(h / 8760).round()} سنة';
  }

  void _detail(Palette p, VideoAnalysis x) {
    final v = x.v;
    final (label, color) = _badge(x);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.background,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.95,
          builder: (c, scroll) => ListView(controller: scroll, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: GestureDetector(
                onTap: () => launchUrl(Uri.parse(v.url), mode: LaunchMode.externalApplication),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(aspectRatio: 16 / 9, child: Image.network(v.thumb, fit: BoxFit.cover, errorBuilder: (_, _, _) => ColoredBox(color: p.fill))),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(v.title, style: font(18, weight: FontWeight.w700, color: p.text)),
                const SizedBox(height: 8),
                Tag(label, color: color),
              ]),
            ),
            Section(header: 'الأرقام', children: [
              _kv(p, CupertinoIcons.eye, Brand.blue, 'المشاهدات', fmt(v.views)),
              _kv(p, CupertinoIcons.speedometer, Brand.green, 'بالنسبة لمعتاد قناتك', '×${x.ratio.toStringAsFixed(2)}'),
              _kv(p, CupertinoIcons.hand_thumbsup, Brand.red, 'نسبة اللايك', '${(v.likeRate * 100).toStringAsFixed(1)}%'),
              _kv(p, CupertinoIcons.chat_bubble, Brand.purple, 'التعليقات', fmt(v.comments)),
              _kv(p, CupertinoIcons.time, Brand.gold, 'الطول', fmtDuration(v.durationSec)),
              _kv(p, CupertinoIcons.calendar, Brand.teal, 'نزل', _ago(v)),
            ]),
            Section(
              header: x.verdict == Verdict.hit ? 'ليش ضرب؟' : x.verdict == Verdict.weak ? 'ليش ما ضرب؟' : 'الأسباب',
              footer: 'الأسباب مستنتجة من مقارنة الفيديو بباقي فيديوهات قناتك وقواعد الأسرار. هي مؤشرات، مو أكيدة 100%.',
              children: [
                for (final rs in x.reasons)
                  Tile(
                    leading: IconBadge(rs.positive ? CupertinoIcons.arrow_up : CupertinoIcons.arrow_down, rs.positive ? Brand.green : Brand.red, size: 26),
                    title: rs.text,
                  ),
                if (x.reasons.isEmpty) const Tile(title: 'ما لكيت فرق واضح عن باقي فيديوهاتك.'),
              ],
            ),
          ]),
        ),
      ),
    );
  }

  Widget _kv(Palette p, IconData i, Color c, String k, String v) => Tile(
        leading: IconBadge(i, c, size: 28),
        title: k,
        trailing: Text(v, style: font(15, weight: FontWeight.w600, color: p.text)),
      );
}
