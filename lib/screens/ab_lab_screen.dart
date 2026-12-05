import 'package:flutter/cupertino.dart';

import '../services/personal_lab.dart';
import '../services/scoring.dart';
import '../services/youtube_api.dart';
import '../theme.dart';

/// "مختبر قناتي": log your own videos + traits, learn YOUR channel's own weights.
class AbLabScreen extends StatefulWidget {
  const AbLabScreen({super.key});
  @override
  State<AbLabScreen> createState() => _AbLabScreenState();
}

class _AbLabScreenState extends State<AbLabScreen> {
  final url = TextEditingController();
  bool fetching = false;
  String? error;
  VideoInfo? pending;
  String hook = hookOptions.first, thumb = thumbOptions.first;
  List<LabEntry> entries = [];
  List<LabInsight> insights = [];

  @override
  void initState() {
    super.initState();
    PersonalLab.load().then((e) => setState(() {
          entries = e;
          insights = PersonalLab.analyze(e);
        }));
  }

  Future<void> _fetch() async {
    FocusScope.of(context).unfocus();
    setState(() {
      fetching = true;
      error = null;
      pending = null;
    });
    try {
      final v = await YouTubeApi().video(url.text);
      setState(() => pending = v);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('ApiError: ', ''));
    } finally {
      if (mounted) setState(() => fetching = false);
    }
  }

  Future<void> _save() async {
    final v = pending!;
    final e = LabEntry(
      id: v.id,
      title: v.title,
      hook: hook,
      thumb: thumb,
      lengthMin: (v.durationSec / 60).round(),
      postHour: v.publishedAt.toLocal().hour,
      viewsPerHour: v.viewsPerHour,
      likeRate: v.likeRate,
      views: v.views,
    );
    final es = await PersonalLab.add(e);
    setState(() {
      entries = es;
      insights = PersonalLab.analyze(es);
      pending = null;
      url.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'مختبر قناتي',
      showSettings: false,
      slivers: [
        SliverToBoxAdapter(
          child: Section(
            footer: 'سجّل فيديوهاتك المنشورة بخصائصها، والتطبيق يتعلّم شنو يشتغل على قناتك إنت بالذات — مو قنوات عامة. كل شي ينحفظ بتلفونك.',
            children: [
              InputRow(controller: url, placeholder: 'رابط فيديو من قناتك', icon: CupertinoIcons.link),
            ],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton('اجلب الفيديو', onPressed: _fetch, loading: fetching)),
        if (fetching) const SliverToBoxAdapter(child: AnalyzingBar('جاري جلب الفيديو', estimateSeconds: 20)),
        if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
        if (pending != null) SliverToBoxAdapter(child: _tagger(p)),
        if (insights.isNotEmpty)
          SliverToBoxAdapter(
            child: Section(header: 'أوزان قناتك (من ${entries.length} فيديو)', children: [
              for (final i in insights) _insight(p, i),
            ]),
          ),
        if (entries.isNotEmpty && insights.isEmpty)
          SliverToBoxAdapter(child: EmptyNote('سجّل ${4 - entries.length} فيديو إضافي على الأقل حتى أطلّع لك أوزان قناتك.')),
        if (entries.isNotEmpty)
          SliverToBoxAdapter(
            child: Section(header: 'فيديوهاتك المسجّلة (${entries.length})', children: [
              for (final e in entries.reversed)
                Tile(
                  leading: IconBadge(CupertinoIcons.play_rectangle_fill, Brand.red, size: 30),
                  title: e.title,
                  subtitle: '${e.hook} • ${e.thumb} • ${e.lengthMin}د • ${fmt(e.viewsPerHour)}/ساعة',
                  subtitleLines: 2,
                  trailing: GestureDetector(
                    onTap: () async {
                      final es = await PersonalLab.remove(e.id);
                      setState(() {
                        entries = es;
                        insights = PersonalLab.analyze(es);
                      });
                    },
                    child: const Icon(CupertinoIcons.delete, size: 18, color: Brand.gray),
                  ),
                ),
            ]),
          ),
        if (entries.isEmpty && pending == null)
          const SliverToBoxAdapter(child: EmptyNote('ابدأ بجلب أول فيديو من قناتك وتصنيفه. يحتاج مفتاح YouTube API.')),
      ],
    );
  }

  Widget _tagger(Palette p) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(pending!.title, style: font(15, weight: FontWeight.w700, color: p.text)),
            const SizedBox(height: 4),
            Text('${fmt(pending!.views)} مشاهدة • ${fmt(pending!.viewsPerHour)}/ساعة • ${(pending!.durationSec / 60).round()} دقيقة', style: font(12.5, color: p.secondary)),
            const SizedBox(height: 12),
            Text('نوع الخطّاف', style: font(13, weight: FontWeight.w600, color: p.secondary)),
            const SizedBox(height: 6),
            _chips(p, hookOptions, hook, (v) => setState(() => hook = v)),
            const SizedBox(height: 12),
            Text('نوع الصورة المصغّرة', style: font(13, weight: FontWeight.w600, color: p.secondary)),
            const SizedBox(height: 6),
            _chips(p, thumbOptions, thumb, (v) => setState(() => thumb = v)),
            const SizedBox(height: 14),
            PrimaryButton('احفظ التجربة', onPressed: _save),
          ]),
        ),
      );

  Widget _chips(Palette p, List<String> options, String sel, ValueChanged<String> onPick) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in options)
            GestureDetector(
              onTap: () => onPick(o),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: o == sel ? Brand.red : p.fill,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(o, style: font(13.5, weight: FontWeight.w600, color: o == sel ? CupertinoColors.white : p.text)),
              ),
            ),
        ],
      );

  Widget _insight(Palette p, LabInsight i) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(i.factor, style: font(13, color: p.secondary)),
              Text(i.best, style: font(16, weight: FontWeight.w700, color: p.text)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: (i.liftPct >= 0 ? Brand.green : Brand.red).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text('${i.liftPct >= 0 ? '+' : ''}${i.liftPct}%', style: font(15, weight: FontWeight.w700, color: i.liftPct >= 0 ? Brand.green : Brand.red)),
          ),
        ]),
      );
}
