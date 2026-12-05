import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/scoring.dart';
import '../services/watchlist.dart';
import '../services/youtube_api.dart';
import '../theme.dart';
import 'deconstruct_screen.dart';
import 'playbook_screen.dart';

class RadarScreen extends StatefulWidget {
  const RadarScreen({super.key});
  @override
  State<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends State<RadarScreen> {
  final query = TextEditingController(text: 'قصة');
  int count = 10, days = 7, channelAge = 90;
  String region = 'ALL';
  bool loading = false;
  String? error;
  List<VideoInfo> results = [];
  int mode = 0;
  List<Watched> watched = [];
  bool refreshing = false;

  @override
  void initState() {
    super.initState();
    Watchlist.load().then((w) => setState(() => watched = w));
  }

  Future<void> refreshWatch() async {
    setState(() {
      refreshing = true;
      error = null;
    });
    try {
      final w = await Watchlist.refresh();
      setState(() => watched = w);
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => refreshing = false);
    }
  }

  Future<void> run() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await YouTubeApi().radar(
        query: query.text.trim(),
        days: days,
        channelMaxAgeDays: channelAge,
        limit: count,
        region: region == 'ALL' ? '' : region,
      );
      setState(() {
        results = r;
        if (r.isEmpty) error = 'ما لكيت قنوات جديدة بهذا البحث. جرّب كلمة ثانية لو مدة أطول.';
      });
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final modeBar = SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child: Segmented(
          options: {0: 'بحث', 1: 'متابَعة (${watched.length})'},
          value: mode,
          onChanged: (v) {
            setState(() => mode = v);
            if (v == 1) Watchlist.load().then((w) => setState(() => watched = w));
          },
        ),
      ),
    );
    if (mode == 1) return LargeTitlePage(title: 'الرادار', slivers: [modeBar, ..._watchSlivers(context)]);
    return LargeTitlePage(
      title: 'الرادار',
      slivers: [
        modeBar,
        SliverToBoxAdapter(
          child: Section(
            header: 'شنو تدوّر؟',
            children: [InputRow(controller: query, placeholder: 'الموضوع: قصة، جسم الانسان، الحرب…', icon: CupertinoIcons.search)],
          ),
        ),
        SliverToBoxAdapter(
          child: Section(
            header: 'الفلاتر',
            footer: 'كل بحث ياخذ تقريباً 2% من حصة يوتيوب المجانية لليوم.',
            children: [
              FieldRow(label: 'عدد القنوات', child: Segmented(options: const {10: '10', 25: '25', 50: '50'}, value: count, onChanged: (v) => setState(() => count = v))),
              FieldRow(label: 'الفيديو نزل خلال', child: Segmented(options: const {1: 'يوم', 7: 'أسبوع', 30: 'شهر'}, value: days, onChanged: (v) => setState(() => days = v))),
              FieldRow(label: 'عمر القناة أقل من', child: Segmented(options: const {30: 'شهر', 90: '3 أشهر', 365: 'سنة'}, value: channelAge, onChanged: (v) => setState(() => channelAge = v))),
              FieldRow(
                label: 'الدولة',
                child: Segmented(options: const {'ALL': 'الكل', 'IQ': 'العراق', 'SA': 'السعودية', 'EG': 'مصر'}, value: region, onChanged: (v) => setState(() => region = v)),
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton('ابحث عن القنوات', onPressed: run, loading: loading)),
        if (loading) const SliverToBoxAdapter(child: AnalyzingBar('جاري البحث عن القنوات', estimateSeconds: 30)),
        if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
        if (results.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(32, 0, 16, 8),
              child: Text('النتائج (${results.length})', style: font(13, weight: FontWeight.w500, color: Palette.of(context).secondary)),
            ),
          ),
        SliverList.builder(itemCount: results.length, itemBuilder: (c, i) => _VideoCard(rank: i + 1, v: results[i])),
      ],
    );
  }

  List<Widget> _watchSlivers(BuildContext context) {
    final p = Palette.of(context);
    final sorted = [...watched]..sort((a, b) => b.viewsPerDay.compareTo(a.viewsPerDay));
    return [
      SliverToBoxAdapter(child: PrimaryButton('حدّث الأرقام الآن', onPressed: watched.isEmpty ? null : refreshWatch, loading: refreshing)),
      if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
      if (watched.isEmpty)
        const SliverToBoxAdapter(
          child: EmptyNote('اضغط "تابع" على أي قناة بنتائج البحث. كل ما تحدّث، ننحفظ أرقامها ونشوف سرعة نموها يوم بيوم، فنلقط القنوات الصاعدة قبل ما تشتهر.'),
        ),
      if (watched.isNotEmpty)
        SliverToBoxAdapter(
          child: Section(
            header: 'مرتبة حسب سرعة النمو',
            footer: 'الأرقام تتحسب من أول مرة تابعت بيها القناة. حدّث كل يوم حتى تصير أدق.',
            children: [
              for (final w in sorted)
                Dismissible(
                  key: ValueKey(w.id),
                  direction: DismissDirection.endToStart,
                  background: Container(color: Brand.red, alignment: AlignmentDirectional.centerEnd, padding: const EdgeInsets.symmetric(horizontal: 20), child: const Icon(CupertinoIcons.delete, color: Colors.white)),
                  onDismissed: (_) async {
                    await Watchlist.remove(w.id);
                    setState(() => watched.removeWhere((x) => x.id == w.id));
                  },
                  child: Tile(
                    leading: CircleAvatar(
                      radius: 19,
                      backgroundColor: Brand.red.withValues(alpha: 0.12),
                      child: Text(w.title.isEmpty ? '؟' : w.title.characters.first, style: font(15, weight: FontWeight.w700, color: Brand.red)),
                    ),
                    title: w.title,
                    subtitle: w.snaps.length < 2
                        ? '${fmt(w.last.subs)} مشترك • عمرها ${w.ageDays} يوم • حدّث باچر حتى نحسب السرعة'
                        : '+${fmt(w.subsPerDay)} مشترك و+${fmt(w.viewsPerDay)} مشاهدة باليوم • ${w.newVideos} فيديو جديد • عمرها ${w.ageDays} يوم',
                    subtitleLines: 3,
                    trailing: w.snaps.length < 2 ? null : Icon(w.viewsPerDay > 0 ? CupertinoIcons.arrow_up_right : CupertinoIcons.minus, color: w.viewsPerDay > 0 ? Brand.green : p.secondary),
                  ),
                ),
            ],
          ),
        ),
    ];
  }
}

class _VideoCard extends StatefulWidget {
  const _VideoCard({required this.rank, required this.v});
  final int rank;
  final VideoInfo v;
  @override
  State<_VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<_VideoCard> {
  bool open = false, following = false;

  @override
  void initState() {
    super.initState();
    Watchlist.contains(widget.v.channelId).then((f) {
      if (mounted) setState(() => following = f);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final v = widget.v;
    final c = v.channel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ColoredBox(
          color: p.surface,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              onTap: () => launchUrl(Uri.parse(v.url), mode: LaunchMode.externalApplication),
              child: Stack(children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(v.thumb, fit: BoxFit.cover, errorBuilder: (_, _, _) => ColoredBox(color: p.fill)),
                ),
                Positioned(top: 10, right: 10, child: _badge('${widget.rank}', Brand.red)),
                Positioned(bottom: 8, left: 8, child: _badge(fmtDuration(v.durationSec), Colors.black.withValues(alpha: 0.8))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Brand.red.withValues(alpha: 0.12),
                  child: Text(v.channelTitle.isEmpty ? '؟' : v.channelTitle.characters.first, style: font(15, weight: FontWeight.w700, color: Brand.red)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: font(15.5, weight: FontWeight.w600, color: p.text)),
                    const SizedBox(height: 2),
                    Text(
                      '${v.channelTitle} • ${fmt(v.views)} مشاهدة${c == null ? '' : ' • ${fmt(c.subs)} مشترك'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: font(12.5, color: p.secondary),
                    ),
                  ]),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                Tag('${fmt(v.viewsPerHour)} بالساعة', color: Brand.green),
                if (c != null) Tag('عمر القناة ${c.ageDays} يوم', color: Brand.orange),
                if (c != null) Tag('${c.videoCount} فيديو', color: Brand.blue),
              ]),
            ),
            if (c != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    onPressed: following
                        ? null
                        : () async {
                            await Watchlist.add(c);
                            setState(() => following = true);
                          },
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(following ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.plus_circle, size: 18, color: following ? Brand.green : Brand.blue),
                      const SizedBox(width: 6),
                      Text(following ? 'متابَعة' : 'تابع القناة', style: font(14, weight: FontWeight.w600, color: following ? Brand.green : Brand.blue)),
                    ]),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                Expanded(child: _miniBtn(CupertinoIcons.wand_stars, Brand.teal, 'فكّك الفيديو', () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => Scaffold(body: DeconstructScreen(url: v.url, autoRun: true)))))),
                const SizedBox(width: 8),
                Expanded(child: _miniBtn(CupertinoIcons.book_fill, Brand.purple, 'دليل تقلّده', () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => Scaffold(body: PlaybookScreen(channelInput: v.channelId)))))),
              ]),
            ),
            InkWell(
              onTap: () => setState(() => open = !open),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Text('ليش انفجر؟', style: font(14.5, weight: FontWeight.w600, color: Brand.red)),
                  const Spacer(),
                  Icon(open ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down, size: 16, color: Brand.red),
                ]),
              ),
            ),
            if (open)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final w in whyItBlewUp(v))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Padding(padding: const EdgeInsets.only(top: 7), child: Container(width: 5, height: 5, decoration: const BoxDecoration(color: Brand.red, shape: BoxShape.circle))),
                        const SizedBox(width: 8),
                        Expanded(child: Text(w, style: font(14, color: p.text))),
                      ]),
                    ),
                ]),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _badge(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)),
        child: Text(t, style: font(12, weight: FontWeight.w600, color: Colors.white)),
      );

  Widget _miniBtn(IconData icon, Color c, String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 15, color: c),
            const SizedBox(width: 6),
            Text(label, style: font(13, weight: FontWeight.w700, color: c)),
          ]),
        ),
      );
}
