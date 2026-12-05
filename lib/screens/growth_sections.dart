import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/brain.dart';
import '../data/plan30.dart';
import '../services/ideas.dart';
import '../services/scoring.dart';
import '../services/studio.dart';
import '../services/winners.dart';
import '../services/youtube_api.dart';
import '../theme.dart';
import 'deconstruct_screen.dart';

// ───────────────────────── 30-day plan ─────────────────────────

class PlanView extends StatefulWidget {
  const PlanView({super.key});
  @override
  State<PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends State<PlanView> {
  static const _donePref = 'plan_done', _startPref = 'plan_start';
  Set<int> done = {};
  DateTime? start;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() {
          done = (p.getStringList(_donePref) ?? []).map(int.parse).toSet();
          final s = p.getString(_startPref);
          start = s == null ? null : DateTime.tryParse(s);
        }));
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_donePref, done.map((e) => '$e').toList());
    if (start != null) await p.setString(_startPref, start!.toIso8601String());
  }

  int get today => start == null ? 0 : DateTime.now().difference(start!).inDays + 1;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final weeks = <int, List<(int, PlanTask)>>{};
    for (final (i, t) in plan30.indexed) {
      weeks.putIfAbsent(((t.day - 1) ~/ 7).clamp(0, 3), () => []).add((i, t));
    }
    final names = ['الأسبوع 1: التجهيز وأول فيديو', 'الأسبوع 2: التعلم من الأرقام', 'الأسبوع 3: التجربة', 'الأسبوع 4: القرار والمضاعفة'];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: HeroCard(
          eyebrow: start == null ? 'خطة 30 يوم' : 'اليوم $today من 30',
          title: start == null ? 'ابدي الخطة اليوم' : '${done.length} من ${plan30.length} مهمة',
          trailing: ScoreRing((100 * done.length / plan30.length).round(), size: 70, onDark: true),
          children: [
            Text(
              'مبنية على اللي سوته القنوات الصاروخية: 6 فيديوهات بأول 6 أسابيع، وقرار بالأسبوع 4، ضغطناها بشهر. ووياها خطوات تحمي الربح.',
              style: font(14, color: Colors.white.withValues(alpha: 0.85), height: 1.55),
            ),
            if (start == null) ...[
              const SizedBox(height: 14),
              PrimaryButton('ابدي من اليوم', onPressed: () {
                setState(() => start = DateTime.now());
                _save();
              }),
            ],
          ],
        ),
      ),
      for (final w in weeks.entries)
        Section(
          header: names[w.key],
          children: [
            for (final (i, t) in w.value)
              Tile(
                leading: IconBadge(
                  done.contains(i) ? CupertinoIcons.checkmark_alt : (t.policy ? CupertinoIcons.shield_fill : CupertinoIcons.circle),
                  done.contains(i) ? Brand.green : (t.policy ? Brand.blue : (start != null && t.day <= today ? Brand.red : Brand.gray)),
                  size: 30,
                ),
                title: 'يوم ${t.day} • ${t.title}',
                subtitle: t.detail,
                subtitleLines: 4,
                trailing: const SizedBox(),
                onTap: () {
                  setState(() => done.contains(i) ? done.remove(i) : done.add(i));
                  _save();
                },
              ),
          ],
        ),
      EmptyNote('المهام اللي وياها درع 🛡 هي سياسات يوتيوب. إذا تخالفها، يرفضون الربح حتى لو حققت الشروط.', color: p.secondary),
    ]);
  }
}

// ───────────────────────── Monetisation path ─────────────────────────

class MoneyView extends StatefulWidget {
  const MoneyView({super.key});
  @override
  State<MoneyView> createState() => _MoneyViewState();
}

class _MoneyViewState extends State<MoneyView> {
  bool loading = false;
  String? error;
  int? subs, uploads90;
  double? hours;
  num? shorts;
  String? channelName;

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final saved = (await SharedPreferences.getInstance()).getString('my_channel');
      if (saved == null) throw Exception('حط رابط قناتك بصفحة الإحصائيات أول.');
      final r = await YouTubeApi().channelReport(saved, max: 50);
      final since = DateTime.now().subtract(const Duration(days: 90));
      setState(() {
        subs = r.channel.subs;
        channelName = r.channel.title;
        uploads90 = r.videos.where((v) => v.publishedAt.isAfter(since)).length;
      });
      if (Studio.signedIn) {
        final m = await Studio().monetization();
        setState(() {
          hours = m.watchHours;
          shorts = m.shortsViews;
        });
      }
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: HeroCard(
          eyebrow: 'مسار الربح',
          title: channelName ?? 'شكد باقي على الشروط؟',
          trailing: const Icon(CupertinoIcons.money_dollar_circle_fill, color: Brand.gold, size: 44),
          children: [
            if (DateTime.now().isBefore(newRulesStart))
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Brand.gold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                child: Text(
                  'باقي ${newRulesStart.difference(DateTime.now()).inDays} يوم على مضاعفة الشروط (8000 ساعة). إذا توصل 1000 مشترك و4000 ساعة وتقدّم قبلها، تدخل بالشروط القديمة.',
                  style: font(13.5, weight: FontWeight.w600, color: Brand.gold),
                ),
              ),
            Text(
              subs == null
                  ? 'نسحب أرقام قناتك ونقارنها بشروط برنامج شركاء يوتيوب، ونحسب شكد لازم تجيب يومياً حتى توصل خلال 30 يوم.'
                  : hours == null
                      ? 'المشتركين من الأرقام العلنية. ساعات المشاهدة ومشاهدات الشورتس تحتاج تسجيل دخول بصفحة الإحصائيات.'
                      : 'كل الأرقام من قناتك. الشروط ممكن تختلف حسب الدولة، تأكد من ستوديو ← تحقيق الربح.',
              style: font(14, color: Colors.white.withValues(alpha: 0.85), height: 1.55),
            ),
          ],
        ),
      ),
      PrimaryButton(subs == null ? 'احسب' : 'حدّث', onPressed: load, loading: loading),
      if (loading) const AnalyzingBar('جاري حساب أرقام قناتك', estimateSeconds: 30),
      if (error != null) EmptyNote(error!, color: Brand.orange),
      for (final t in tiers) _tier(p, t),
      Section(header: 'شلون توصل أسرع', children: const [
        Tile(
          leading: IconBadge(CupertinoIcons.clock_fill, Brand.red),
          title: 'الساعات تجي من الفيديو الطويل',
          subtitle: 'فيديو 12 دقيقة يكمّلون نصه = 6 دقايق لكل مشاهد. 4000 ساعة تحتاج تقريباً 40 ألف مشاهدة بهذا المستوى.',
          subtitleLines: 3,
        ),
        Tile(
          leading: IconBadge(CupertinoIcons.person_2_fill, Brand.gold),
          title: 'المشتركين يجون من الفيديو اللي ينفجر',
          subtitle: 'القنوات الصاروخية وصلت 10 آلاف بالأسبوع 6. ركّز على قوة كل فيديو، مو العدد.',
          subtitleLines: 3,
        ),
        Tile(
          leading: IconBadge(CupertinoIcons.bolt_fill, Brand.purple),
          title: 'الشورتس للانتشار، الطويل للساعات',
          subtitle: 'مشاهدات الشورتس ما تنحسب بالساعات. استخدمها توصّل الناس للفيديو الطويل.',
          subtitleLines: 3,
        ),
      ]),
    ]);
  }

  Widget _tier(Palette p, Tier t) {
    final s = subs ?? 0;
    final h = hours ?? 0;
    final sh = shorts ?? 0;
    final viaHours = h / t.watchHours, viaShorts = sh / t.shortsViews;
    final views = (viaHours >= viaShorts) ? (h, t.watchHours, 'ساعة مشاهدة (12 شهر)') : (sh, t.shortsViews, 'مشاهدة شورتس (90 يوم)');
    final reached = s >= t.subs && views.$1 >= views.$2 && (t.subs > 500 || (uploads90 ?? 0) >= 3);
    Widget bar(String label, num have, num need, {String? perDay}) => Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(label, style: font(14, color: p.text))),
              Text('${fmt(have)} / ${fmt(need)}', style: font(14, weight: FontWeight.w700, color: have >= need ? Brand.green : p.text)),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: (have / need).clamp(0, 1).toDouble(), minHeight: 7, backgroundColor: p.fill, color: have >= need ? Brand.green : Brand.red),
            ),
            if (perDay != null && have < need) Padding(padding: const EdgeInsets.only(top: 4), child: Text(perDay, style: font(12, color: p.secondary))),
          ]),
        );
    return Section(
      header: '${t.name}${reached ? ' ✓' : ''}',
      footer: t.unlocks,
      children: [
        bar('مشتركين', s, t.subs, perDay: subs == null ? null : 'لازم ${((t.subs - s) / 30).ceil()} مشترك يومياً حتى توصل خلال شهر.'),
        if (hours != null)
          bar(views.$3, views.$1, views.$2,
              perDay: views.$2 == t.watchHours
                  ? 'لازم ${((t.watchHours - h) / 30).ceil()} ساعة يومياً خلال شهر.'
                  : 'لازم ${fmt(((t.shortsViews - sh) / 30).ceil())} مشاهدة شورتس يومياً خلال شهر.')
        else
          const Tile(
            leading: IconBadge(CupertinoIcons.lock_fill, Brand.gray, size: 28),
            title: 'ساعات المشاهدة ومشاهدات الشورتس',
            subtitle: 'سجل دخول بقناتك بصفحة الإحصائيات حتى تطلع هنا.',
          ),
        if (t.subs == 500 && uploads90 != null) bar('فيديوهات علنية بآخر 90 يوم', uploads90!, 3),
      ],
    );
  }
}

// ───────────────────────── Idea generator ─────────────────────────

class IdeasView extends StatefulWidget {
  const IdeasView({super.key});
  @override
  State<IdeasView> createState() => _IdeasViewState();
}

class _IdeasViewState extends State<IdeasView> {
  final niche = TextEditingController(text: niches.first.name), extra = TextEditingController();
  String audience = 'ar';
  bool loading = false;
  String? error;
  List<Idea> ideas = [];

  Future<void> run() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await IdeaGenerator().generate(niche: niche.text, audience: audience, extra: extra.text);
      setState(() => ideas = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(children: [
      Section(header: 'شنو تريد؟', children: [
        InputRow(controller: niche, placeholder: 'المجال', icon: CupertinoIcons.square_grid_2x2),
        InputRow(controller: extra, placeholder: 'شي إضافي (اختياري)', icon: CupertinoIcons.pencil),
        FieldRow(label: 'الجمهور', child: Segmented(options: const {'ar': 'عربي', 'en': 'إنكليزي'}, value: audience, onChanged: (v) => setState(() => audience = v))),
      ]),
      PrimaryButton('ولّد 10 أفكار', onPressed: run, loading: loading),
      if (loading) const AnalyzingBar('جاري توليد الأفكار', estimateSeconds: 40),
      if (error != null) EmptyNote(error!, color: Brand.orange),
      if (ideas.isEmpty && error == null && !loading)
        const EmptyNote('كل فكرة تطلع وياها: العنوان، وأول 5 ثواني، والوعد قبل الثانية 30، والصورة المصغرة، وليش ممكن تنتشر.'),
      for (final (i, x) in ideas.indexed)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(gradient: brandGradient, shape: BoxShape.circle),
                  child: Text('${i + 1}', style: font(13, weight: FontWeight.w700, color: Colors.white)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(x.title, style: font(16, weight: FontWeight.w700, color: p.text))),
                Tag('${x.title.length} حرف', color: x.title.length <= 55 && x.title.length >= 20 ? Brand.green : Brand.orange),
              ]),
              const SizedBox(height: 10),
              _line(p, CupertinoIcons.timer, Brand.red, 'أول 5 ثواني', x.hook),
              _line(p, CupertinoIcons.scope, Brand.gold, 'قبل الثانية 30', x.promise),
              _line(p, CupertinoIcons.photo, Brand.blue, 'الصورة', x.thumbnail),
              _line(p, CupertinoIcons.flame, Brand.purple, 'ليش ينتشر', x.why),
            ]),
          ),
        ),
    ]);
  }

  Widget _line(Palette p, IconData i, Color c, String k, String v) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 16, color: c),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '$k: ', style: font(13.5, weight: FontWeight.w700, color: c)),
              TextSpan(text: v, style: font(13.5, color: p.text)),
            ])),
          ),
        ]),
      );
}

// ───────────────────────── Channel idea generator ─────────────────────────

class ChannelIdeasView extends StatefulWidget {
  const ChannelIdeasView({super.key, required this.audience});
  final String audience; // 'ar' or 'en'
  @override
  State<ChannelIdeasView> createState() => _ChannelIdeasViewState();
}

class _ChannelIdeasViewState extends State<ChannelIdeasView> {
  final interests = TextEditingController();
  bool loading = false;
  String? error;
  List<ChannelIdea> ideas = [];

  Future<void> run() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await ChannelIdeaGenerator().generate(audience: widget.audience, interests: interests.text);
      setState(() => ideas = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(children: [
      Section(
        header: 'ولّد لي قناة بالذكاء',
        footer: 'يختار مجال مفتوح من خريطة الانفتاح المقاسة، ويبنيه على أسرار الوصول.',
        children: [
          InputRow(controller: interests, placeholder: 'اهتماماتك أو قوتك (اختياري)', icon: CupertinoIcons.heart),
        ],
      ),
      PrimaryButton('ولّد 6 أفكار قنوات', onPressed: run, loading: loading),
      if (loading) const AnalyzingBar('جاري توليد أفكار القنوات', estimateSeconds: 45),
      if (error != null) EmptyNote(error!, color: Brand.orange),
      for (final (i, x) in ideas.indexed)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(gradient: brandGradient, shape: BoxShape.circle),
                  child: Text('${i + 1}', style: font(13, weight: FontWeight.w700, color: Colors.white)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(x.name, style: font(16, weight: FontWeight.w700, color: p.text))),
              ]),
              const SizedBox(height: 10),
              _cline(p, CupertinoIcons.scope, Brand.red, 'الزاوية', x.angle),
              _cline(p, CupertinoIcons.chart_pie_fill, Brand.green, 'ليش مفتوح', x.whyOpen),
              _cline(p, CupertinoIcons.arrow_turn_up_right, Brand.gold, 'تلتصق بـ', x.attach),
              _cline(p, CupertinoIcons.film, Brand.blue, 'الشكل', x.format),
              _cline(p, CupertinoIcons.text_quote, Brand.purple, 'أول فيديو', x.firstVideo),
            ]),
          ),
        ),
    ]);
  }

  Widget _cline(Palette p, IconData i, Color c, String k, String v) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 16, color: c),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '$k: ', style: font(13.5, weight: FontWeight.w700, color: c)),
              TextSpan(text: v, style: font(13.5, color: p.text)),
            ])),
          ),
        ]),
      );
}

// ───────────────────────── Ideas hub (winners miner + idea generator) ─────────────────────────

class IdeasHub extends StatefulWidget {
  const IdeasHub({super.key});
  @override
  State<IdeasHub> createState() => _IdeasHubState();
}

class _IdeasHubState extends State<IdeasHub> {
  int mode = 0;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Segmented(options: const {0: 'منجم الناجح', 1: 'اقتراحات'}, value: mode, onChanged: (v) => setState(() => mode = v)),
      ),
      if (mode == 0) const WinnersView() else const IdeasView(),
    ]);
  }
}

// ───────────────────────── Winning-content miner ─────────────────────────

class WinnersView extends StatefulWidget {
  const WinnersView({super.key});
  @override
  State<WinnersView> createState() => _WinnersViewState();
}

class _WinnersViewState extends State<WinnersView> {
  final _svc = WinnerMiner();
  final niche = TextEditingController(text: niches.first.name);
  String audience = 'ar';
  int period = 7;
  bool finding = false, planning = false;
  String? error;
  List<Winner> winners = [];
  List<ContentPlan> plans = [];

  Future<void> _find() async {
    FocusScope.of(context).unfocus();
    setState(() {
      finding = true;
      error = null;
      winners = [];
      plans = [];
    });
    try {
      final r = await _svc.find(niche: niche.text, days: period, ar: audience == 'ar');
      setState(() => winners = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', '').replaceFirst('ApiError: ', ''));
    } finally {
      if (mounted) setState(() => finding = false);
    }
  }

  Future<void> _plan() async {
    setState(() {
      planning = true;
      error = null;
    });
    try {
      final r = await _svc.plan(niche: niche.text, audience: audience, winners: winners);
      setState(() => plans = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', '').replaceFirst('ApiError: ', ''));
    } finally {
      if (mounted) setState(() => planning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(children: [
      Section(
        header: 'منجم المحتوى الناجح',
        footer: 'يبحث بيوتيوب عن المحتوى المنفجر هالفترة، يفحصه بعقل التطبيق، وبعدها يولّد اقتراحات + خطة مبنية عليه.',
        children: [
          InputRow(controller: niche, placeholder: 'مجال قناتك', icon: CupertinoIcons.square_grid_2x2),
          FieldRow(label: 'اللغة', child: Segmented(options: const {'ar': 'عربي', 'en': 'إنكليزي'}, value: audience, onChanged: (v) => setState(() => audience = v))),
          FieldRow(label: 'المدة', child: Segmented(options: const {7: 'أسبوع', 30: 'شهر'}, value: period, onChanged: (v) => setState(() => period = v))),
        ],
      ),
      PrimaryButton('ابحث عن المحتوى الناجح', onPressed: _find, loading: finding),
      if (finding) const AnalyzingBar('جاري البحث عن المحتوى الناجح', estimateSeconds: 30),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: GestureDetector(
          onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => const Scaffold(body: DeconstructScreen()))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(CupertinoIcons.wand_stars, size: 15, color: Brand.teal),
            const SizedBox(width: 6),
            Text('فكّك أي فيديو برابطه', style: font(14, weight: FontWeight.w600, color: Brand.teal)),
          ]),
        ),
      ),
      if (error != null) EmptyNote(error!, color: Brand.orange),
      if (winners.isEmpty && !finding && error == null)
        const EmptyNote('يجيب الفيديوهات اللي تفوّقت على قنواتها هالفترة (يوتيوب دفعها لغرباء)، ويفحص ليش نجحت. يحتاج مفتاح YouTube API.'),
      for (final w in winners) _winnerCard(p, w),
      if (winners.isNotEmpty) ...[
        const SizedBox(height: 4),
        PrimaryButton('ولّد اقتراحات + خطة من الفائزين', onPressed: _plan, loading: planning),
        if (planning) const AnalyzingBar('جاري توليد الاقتراحات والخطة', estimateSeconds: 60),
        for (final (i, x) in plans.indexed) _planCard(p, i, x),
      ],
    ]);
  }

  Widget _winnerCard(Palette p, Winner w) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(w.v.title, style: font(15, weight: FontWeight.w700, color: p.text))),
              if (w.outlierX >= 2) Tag('×${w.outlierX.toStringAsFixed(1)} قناته', color: Brand.green),
            ]),
            const SizedBox(height: 4),
            Text('${w.v.channelTitle} • ${fmt(w.v.views)} مشاهدة • ${fmtDuration(w.v.durationSec)}', style: font(12.5, color: p.secondary)),
            const SizedBox(height: 8),
            for (final r in w.why.take(4))
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 6), child: Icon(CupertinoIcons.circle_fill, size: 5, color: Brand.red)),
                  const SizedBox(width: 7),
                  Expanded(child: Text(r, style: font(13, color: p.text))),
                ]),
              ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => Navigator.of(context).push(CupertinoPageRoute(
                  builder: (_) => Scaffold(body: DeconstructScreen(url: w.v.url, autoRun: true)))),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Brand.teal.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(CupertinoIcons.wand_stars, size: 15, color: Brand.teal),
                  const SizedBox(width: 6),
                  Text('فكّك هذا الفيديو', style: font(13.5, weight: FontWeight.w700, color: Brand.teal)),
                ]),
              ),
            ),
          ]),
        ),
      );

  Widget _planCard(Palette p, int i, ContentPlan x) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Brand.green.withValues(alpha: 0.35)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(gradient: brandGradient, shape: BoxShape.circle),
                child: Text('${i + 1}', style: font(12.5, weight: FontWeight.w700, color: Colors.white)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(x.title, style: font(15.5, weight: FontWeight.w700, color: p.text))),
            ]),
            const SizedBox(height: 8),
            _pl(p, CupertinoIcons.doc_on_doc, Brand.gold, 'مبني على', x.modeledOn),
            _pl(p, CupertinoIcons.timer, Brand.red, 'أول 5 ثواني', x.hook),
            _pl(p, CupertinoIcons.film, Brand.blue, 'الطول', x.length),
            _pl(p, CupertinoIcons.calendar, Brand.purple, 'الوتيرة', x.cadence),
            _pl(p, CupertinoIcons.arrow_turn_up_right, Brand.teal, 'تلتصق بـ', x.attach),
            _pl(p, CupertinoIcons.flame, Brand.orange, 'ليش يفوز', x.why),
          ]),
        ),
      );

  Widget _pl(Palette p, IconData i, Color c, String k, String v) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 16, color: c),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '$k: ', style: font(13.5, weight: FontWeight.w700, color: c)),
              TextSpan(text: v, style: font(13.5, color: p.text)),
            ])),
          ),
        ]),
      );
}
