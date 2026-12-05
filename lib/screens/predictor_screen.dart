import 'package:flutter/cupertino.dart';

import '../services/personal_lab.dart';
import '../services/predictor.dart';
import '../theme.dart';

/// "متنبّئ قناتي": a model trained on YOUR logged videos predicts a planned one.
class PredictorScreen extends StatefulWidget {
  const PredictorScreen({super.key});
  @override
  State<PredictorScreen> createState() => _PredictorScreenState();
}

class _PredictorScreenState extends State<PredictorScreen> {
  TrainedModel? model;
  bool ready = false;
  String hook = hookOptions.first, thumb = thumbOptions.first;
  final length = TextEditingController(text: '12');
  int hour = 20;
  Prediction? result;

  @override
  void initState() {
    super.initState();
    PersonalLab.load().then((es) => setState(() {
          model = Predictor.train(es);
          ready = true;
        }));
  }

  void _run() {
    FocusScope.of(context).unfocus();
    final m = model;
    if (m == null) return;
    setState(() => result = Predictor.predict(m, hook: hook, thumb: thumb, lengthMin: int.tryParse(length.text) ?? 12, postHour: hour));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final m = model;
    if (ready && (m == null || !m.usable)) {
      return LargeTitlePage(
        title: 'متنبّئ قناتي',
        showSettings: false,
        slivers: [
          SliverToBoxAdapter(
            child: EmptyNote('هذا المتنبّئ يتدرّب على فيديوهات قناتك. سجّل 6 فيديوهات على الأقل بـ "مختبر قناتي (A/B)" وبعدها يشتغل. (عندك ${m?.n ?? 0} لحد الآن)'),
          ),
        ],
      );
    }
    return LargeTitlePage(
      title: 'متنبّئ قناتي',
      showSettings: false,
      slivers: [
        SliverToBoxAdapter(
          child: Section(
            footer: m == null ? null : 'نموذج مُدرَّب على ${m.n} فيديو من قناتك، دقته التقريبية ${(m.auc * 100).round()}%. كل ما تسجّل أكثر، يصير أدق.',
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text('نوع الخطّاف', style: font(13, weight: FontWeight.w600, color: p.secondary)),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: _chips(p, hookOptions, hook, (v) => setState(() => hook = v))),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Text('نوع الصورة', style: font(13, weight: FontWeight.w600, color: p.secondary)),
              ),
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: _chips(p, thumbOptions, thumb, (v) => setState(() => thumb = v))),
              InputRow(controller: length, placeholder: 'الطول بالدقائق', icon: CupertinoIcons.time, number: true),
              FieldRow(label: 'وقت النشر', child: Segmented(options: const {3: 'ليل', 9: 'صباح', 14: 'ظهر', 20: 'مساء'}, value: hour, onChanged: (v) => setState(() => hour = v))),
            ],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton('تنبّأ', onPressed: _run)),
        if (result != null) SliverToBoxAdapter(child: _resultCard(p, result!)),
      ],
    );
  }

  Widget _resultCard(Palette p, Prediction r) {
    final pct = (r.probability * 100).round();
    final c = pct >= 60 ? Brand.green : pct >= 40 ? Brand.gold : Brand.red;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Text('$pct%', style: font(40, weight: FontWeight.w800, color: c)),
            Text('احتمال يتفوّق على معدل قناتك', style: font(14, color: p.text)),
          ]),
        ),
        const SizedBox(height: 14),
        if (r.drivers.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('شنو يأثر بالقرار (حسب قناتك)', style: font(14, weight: FontWeight.w700, color: p.text)),
              const SizedBox(height: 8),
              for (final (name, eff) in r.drivers)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    Icon(eff >= 0 ? CupertinoIcons.arrow_up_circle_fill : CupertinoIcons.arrow_down_circle_fill, size: 16, color: eff >= 0 ? Brand.green : Brand.red),
                    const SizedBox(width: 8),
                    Expanded(child: Text(name, style: font(13.5, color: p.text))),
                    Text(eff >= 0 ? 'يرفع' : 'ينزّل', style: font(12.5, weight: FontWeight.w600, color: eff >= 0 ? Brand.green : Brand.red)),
                  ]),
                ),
            ]),
          ),
      ]),
    );
  }

  Widget _chips(Palette p, List<String> options, String sel, ValueChanged<String> onPick) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in options)
            GestureDetector(
              onTap: () => onPick(o),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: o == sel ? Brand.red : p.fill, borderRadius: BorderRadius.circular(20)),
                child: Text(o, style: font(13.5, weight: FontWeight.w600, color: o == sel ? CupertinoColors.white : p.text)),
              ),
            ),
        ],
      );
}
