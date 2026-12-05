import 'package:flutter/cupertino.dart';

import '../data/brain.dart';
import '../services/keywords.dart';
import '../services/scoring.dart';
import '../theme.dart';

/// "الكلمات": discover what people actually search in your niche, see what's
/// trending now, and read how crowded each keyword is before you commit.
class KeywordsScreen extends StatefulWidget {
  const KeywordsScreen({super.key});
  @override
  State<KeywordsScreen> createState() => _KeywordsScreenState();
}

class _KeywordsScreenState extends State<KeywordsScreen> {
  final _svc = KeywordService();
  final niche = TextEditingController(text: niches.first.name);
  int tab = 0; // 0 discover, 1 trending
  int period = 7; // days for trending
  bool ar = true;
  bool loading = false;
  String? status, error;
  List<Keyword> results = [];

  Future<void> _wrap(Future<List<Keyword>> Function() job, String busy) async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
      status = busy;
      results = [];
    });
    try {
      final r = await job();
      setState(() => results = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', '').replaceFirst('ApiError: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _check(Keyword k) async {
    setState(() => k.checked = false);
    await _svc.check(k, ar: ar);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'الكلمات',
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Segmented(options: const {0: 'اكتشاف', 1: 'رائج الآن'}, value: tab, onChanged: (v) => setState(() => tab = v)),
          ),
        ),
        SliverToBoxAdapter(child: _controls(p)),
        if (loading) SliverToBoxAdapter(child: AnalyzingBar(status ?? 'جاري المعالجة…', estimateSeconds: 30)),
        if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
        if (results.isEmpty && !loading && error == null)
          SliverToBoxAdapter(
            child: EmptyNote(tab == 0
                ? 'اكتب مجالك وكبس اكتشف — أجيبلك شنو الناس تكتبه فعلاً ببحث يوتيوب. بعدها كبس "افحص" على أي كلمة حتى تشوف مزدحمة لو مفتوحة.'
                : 'شوف شنو رائج بمجالك اليوم/الأسبوع/الشهر، من أكثر الفيديوهات مشاهدة مؤخراً.'),
          ),
        SliverList.builder(itemCount: results.length, itemBuilder: (c, i) => _kw(p, results[i])),
        if (results.isNotEmpty)
          const SliverToBoxAdapter(
            child: EmptyNote('الاكتشاف مجاني. "افحص" يستهلك من حصة YouTube API، فافحص اللي يهمك بس.'),
          ),
      ],
    );
  }

  Widget _controls(Palette p) {
    return Column(children: [
      Section(children: [
        InputRow(controller: niche, placeholder: 'مجال قناتك', icon: CupertinoIcons.square_grid_2x2),
        FieldRow(
          label: 'اللغة',
          child: Segmented(options: const {true: 'عربي', false: 'إنكليزي'}, value: ar, onChanged: (v) => setState(() => ar = v)),
        ),
        if (tab == 1)
          FieldRow(
            label: 'المدة',
            child: Segmented(options: const {1: 'اليوم', 7: 'الأسبوع', 30: 'الشهر'}, value: period, onChanged: (v) => setState(() => period = v)),
          ),
      ]),
      if (tab == 0) ...[
        PrimaryButton('اكتشف الكلمات', onPressed: () => _wrap(() => _svc.discover([niche.text], ar: ar), 'كاعد أجيب اقتراحات البحث…'), loading: loading),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: GestureDetector(
            onTap: loading
                ? null
                : () => _wrap(() async {
                      final seeds = await _svc.aiSeeds(niche: niche.text, ar: ar);
                      return _svc.discover([niche.text, ...seeds], ar: ar);
                    }, 'Gemini كاعد يولّد كلمات لقناتك…'),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(CupertinoIcons.sparkles, size: 16, color: Brand.gold),
              const SizedBox(width: 6),
              Text('ولّد كلمات لقناتي بالذكاء', style: font(14, weight: FontWeight.w600, color: Brand.gold)),
            ]),
          ),
        ),
      ] else
        PrimaryButton('اعرض الرائج', onPressed: () => _wrap(() => _svc.trending(niche: niche.text, days: period, ar: ar), 'كاعد أدوّر الرائج…'), loading: loading),
    ]);
  }

  Widget _kw(Palette p, Keyword k) {
    final c = k.score == null
        ? Brand.gray
        : k.score! >= 60
            ? Brand.green
            : k.score! >= 40
                ? Brand.gold
                : Brand.red;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(CupertinoIcons.search, size: 16, color: Brand.blue),
            const SizedBox(width: 8),
            Expanded(child: Text(k.phrase, style: font(15.5, weight: FontWeight.w600, color: p.text))),
            if (k.checked && k.score != null)
              Tag(k.label, color: c)
            else if (!k.checked)
              GestureDetector(
                onTap: () => _check(k),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Brand.blue.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
                  child: Text('افحص', style: font(13, weight: FontWeight.w700, color: Brand.blue)),
                ),
              )
            else
              const CupertinoActivityIndicator(radius: 9),
          ]),
          if (k.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(k.error!, style: font(12.5, color: Brand.orange)),
            ),
          if (k.checked && k.score != null) ...[
            const SizedBox(height: 10),
            Row(children: [
              _stat(p, 'الفرصة', '${k.score}/100', c),
              _stat(p, 'وسيط المشاهدات', fmt((k.medianViews ?? 0).toDouble()), p.text),
              _stat(p, 'قنوات صغيرة', '${k.smallShare}%', p.text),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _stat(Palette p, String k, String v, Color c) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v, style: font(15, weight: FontWeight.w700, color: c)),
          Text(k, style: font(11.5, color: p.secondary)),
        ]),
      );
}
