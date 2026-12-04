import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/brain.dart';
import '../services/scoring.dart';
import '../theme.dart';

class CheckScreen extends StatefulWidget {
  const CheckScreen({super.key});
  @override
  State<CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends State<CheckScreen> {
  final title = TextEditingController();
  double minutes = 10, perWeek = 1.5;
  int nicheIndex = 0;
  bool hook5s = false, payoff30 = false, thumbOne = false, match = false;
  CheckResult? result;

  void run() {
    FocusScope.of(context).unfocus();
    setState(() => result = checkVideo(CheckInput(
          title: title.text,
          minutes: minutes,
          niche: niches[nicheIndex],
          hook5s: hook5s,
          payoffIn30s: payoff30,
          thumbOneIdea: thumbOne,
          titleMatchesThumb: match,
          perWeek: perWeek,
        )));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'فحص قبل النشر',
      slivers: [
        SliverToBoxAdapter(
          child: Section(header: 'الفيديو', children: [
            InputRow(controller: title, placeholder: 'عنوان الفيديو', icon: CupertinoIcons.textformat),
            FieldRow(
              label: 'المجال',
              child: Segmented(
                options: {for (final (i, n) in niches.indexed) i: n.name},
                value: nicheIndex,
                onChanged: (v) => setState(() => nicheIndex = v),
              ),
            ),
            _slider(p, 'الطول', '${minutes.round()} دقيقة', minutes, 1, 60, (v) => minutes = v),
            _slider(p, 'كم فيديو بالأسبوع', perWeek.toStringAsFixed(1), perWeek, 0.5, 7, (v) => perWeek = v),
          ]),
        ),
        SliverToBoxAdapter(
          child: Section(header: 'البداية والتغليف', children: [
            _switch(CupertinoIcons.timer, Brand.red, 'أول 5 ثواني بيها خطاف؟', hook5s, (v) => hook5s = v),
            _switch(CupertinoIcons.scope, Brand.orange, 'وعد واضح قبل الثانية 30؟', payoff30, (v) => payoff30 = v),
            _switch(CupertinoIcons.photo, Brand.blue, 'الصورة فكرة وحدة واضحة؟', thumbOne, (v) => thumbOne = v),
            _switch(CupertinoIcons.link, Brand.purple, 'العنوان والصورة متفقين بدون خداع؟', match, (v) => match = v),
          ]),
        ),
        SliverToBoxAdapter(child: PrimaryButton('افحص الفيديو', onPressed: run)),
        if (result != null) ...[
          SliverToBoxAdapter(child: _score(p, result!.score)),
          SliverToBoxAdapter(
            child: Section(
              header: 'التفاصيل',
              footer: 'تقدير مبني على قواعد الأسرار، مو نموذج مدرّب بعد. يصير أدق كل ما نجمع بيانات أكثر.',
              children: [
                for (final (ok, t) in result!.notes)
                  Tile(
                    leading: IconBadge(ok ? CupertinoIcons.checkmark : CupertinoIcons.exclamationmark, ok ? Brand.green : Brand.orange, size: 26),
                    title: t,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _score(Palette p, int s) {
    final c = s >= 70 ? Brand.green : s >= 45 ? Brand.orange : Brand.red;
    final label = s >= 70 ? 'جاهز للنشر' : s >= 45 ? 'يحتاج تحسين' : 'ضعيف';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(child: CircularProgressIndicator(value: s / 100, strokeWidth: 10, color: c, backgroundColor: p.fill, strokeCap: StrokeCap.round)),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$s', style: font(38, weight: FontWeight.w700, color: p.text, height: 1)),
                Text('من 100', style: font(12, color: p.secondary)),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          Tag(label, color: c),
        ]),
      ),
    );
  }

  Widget _slider(Palette p, String label, String value, double v, double min, double max, void Function(double) set) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
        child: Column(children: [
          Row(children: [
            Text(label, style: font(15, color: p.text)),
            const Spacer(),
            Text(value, style: font(15, weight: FontWeight.w600, color: Brand.red)),
          ]),
          CupertinoSlider(value: v, min: min, max: max, activeColor: Brand.red, onChanged: (x) => setState(() => set(x))),
        ]),
      );

  Widget _switch(IconData icon, Color color, String label, bool v, void Function(bool) set) => Tile(
        leading: IconBadge(icon, color),
        title: label,
        trailing: CupertinoSwitch(value: v, activeTrackColor: Brand.green, onChanged: (x) => setState(() => set(x))),
      );
}
