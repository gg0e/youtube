import 'package:flutter/cupertino.dart';

import '../services/drift.dart';
import '../services/scoring.dart';
import '../theme.dart';

/// "رصد الانجراف": snapshot a fixed benchmark search over time and watch the
/// algorithm's behaviour shift (freshness bias, room for small channels, length...).
class DriftScreen extends StatefulWidget {
  const DriftScreen({super.key});
  @override
  State<DriftScreen> createState() => _DriftScreenState();
}

class _DriftScreenState extends State<DriftScreen> {
  final query = TextEditingController(text: 'قصة');
  bool ar = true, loading = false;
  String? error;
  List<DriftSnap> snaps = [];

  @override
  void initState() {
    super.initState();
    DriftMonitor.load().then((s) => setState(() => snaps = s));
  }

  Future<void> _snap() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final s = await DriftMonitor().snapshot(query: query.text.trim(), ar: ar);
      setState(() => snaps = s);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('ApiError: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'رصد الانجراف',
      showSettings: false,
      slivers: [
        SliverToBoxAdapter(
          child: Section(
            footer: 'خذ لقطة لنفس البحث كل فترة (أسبوعياً مثلاً). التطبيق يقارن اللقطات ويكشف متى تتغيّر الخوارزمية: تزيد حب الجديد، تضيّق على الصغار، تطوّل الفيديوهات…',
            children: [
              InputRow(controller: query, placeholder: 'كلمة بحث ثابتة (معيار)', icon: CupertinoIcons.search),
              FieldRow(label: 'اللغة', child: Segmented(options: const {true: 'عربي', false: 'إنكليزي'}, value: ar, onChanged: (v) => setState(() => ar = v))),
            ],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton('خذ لقطة الآن', onPressed: _snap, loading: loading)),
        if (loading) const SliverToBoxAdapter(child: AnalyzingBar('جاري أخذ اللقطة', estimateSeconds: 25)),
        if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
        if (snaps.length >= 2) SliverToBoxAdapter(child: _deltaCard(p, snaps[0], snaps[1])),
        if (snaps.isNotEmpty)
          SliverToBoxAdapter(
            child: Section(header: 'اللقطات (${snaps.length})', children: [
              for (final s in snaps) _snapTile(p, s),
            ]),
          ),
        if (snaps.isEmpty && error == null)
          const SliverToBoxAdapter(child: EmptyNote('خذ أول لقطة اليوم، وارجع خذ وحدة بعد أسبوع حتى نكشف التغيّر. يحتاج مفتاح YouTube API.')),
      ],
    );
  }

  Widget _deltaCard(Palette p, DriftSnap now, DriftSnap prev) {
    Widget row(String label, int a, int b, String unit, {bool moreIsOpen = true}) {
      final d = a - b;
      final c = d == 0 ? p.secondary : (d > 0 == moreIsOpen ? Brand.green : Brand.orange);
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          Expanded(child: Text(label, style: font(13.5, color: p.text))),
          Text('$a$unit', style: font(14, weight: FontWeight.w700, color: p.text)),
          const SizedBox(width: 8),
          Icon(d == 0 ? CupertinoIcons.minus : d > 0 ? CupertinoIcons.arrow_up : CupertinoIcons.arrow_down, size: 14, color: c),
          Text(d == 0 ? '' : ' ${d.abs()}$unit', style: font(12.5, weight: FontWeight.w600, color: c)),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: Brand.purple.withValues(alpha: 0.3))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('التغيّر من آخر لقطة', style: font(15, weight: FontWeight.w700, color: Brand.purple)),
          row('نسبة الفيديوهات الجديدة (<شهر)', now.freshPct, prev.freshPct, '%'),
          row('نسبة القنوات الصغيرة', now.smallPct, prev.smallPct, '%'),
          row('وسيط الطول', now.medianMin, prev.medianMin, 'د', moreIsOpen: false),
        ]),
      ),
    );
  }

  Widget _snapTile(Palette p, DriftSnap s) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s.date.year}/${s.date.month}/${s.date.day} • "${s.query}"', style: font(13.5, weight: FontWeight.w600, color: p.text)),
              Text('جديد ${s.freshPct}% • صغار ${s.smallPct}% • طول ${s.medianMin}د • وسيط ${fmt(s.medianViews)} مشاهدة', style: font(12.5, color: p.secondary)),
            ]),
          ),
        ]),
      );
}
