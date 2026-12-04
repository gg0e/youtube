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
  Niche niche = niches.first;
  bool hook5s = false, payoff30 = false, thumbOne = false, match = false;
  CheckResult? result;

  void run() => setState(() => result = checkVideo(CheckInput(
        title: title.text,
        minutes: minutes,
        niche: niche,
        hook5s: hook5s,
        payoffIn30s: payoff30,
        thumbOneIdea: thumbOne,
        titleMatchesThumb: match,
        perWeek: perWeek,
      )));

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const ScreenTitle('🎬 الفحص قبل النشر', 'علامة من 100 حسب قواعد العقل'),
      Glass(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان الفيديو')),
          const SizedBox(height: 12),
          Text('المجال', style: Lab.body(13, Lab.muted)),
          Wrap(spacing: 6, children: [
            for (final n in niches)
              ChoiceChip(label: Text(n.name, style: Lab.body(13)), selected: niche == n, onSelected: (_) => setState(() => niche = n)),
          ]),
          const SizedBox(height: 8),
          Text('الطول: ${minutes.round()} دقيقة', style: Lab.body(13, Lab.muted)),
          Slider(value: minutes, min: 1, max: 60, divisions: 59, onChanged: (v) => setState(() => minutes = v)),
          Text('كم فيديو بالأسبوع: ${perWeek.toStringAsFixed(1)}', style: Lab.body(13, Lab.muted)),
          Slider(value: perWeek, min: 0.5, max: 7, divisions: 13, onChanged: (v) => setState(() => perWeek = v)),
          _sw('أول 5 ثواني بيها خطاف يمسك المشاهد؟', hook5s, (v) => hook5s = v),
          _sw('قبل الثانية 30 أكو وعد واضح يخليه يكمل؟', payoff30, (v) => payoff30 = v),
          _sw('الصورة المصغرة فكرة وحدة تنفهم بثانية؟', thumbOne, (v) => thumbOne = v),
          _sw('العنوان والصورة يكمّلون بعض بدون خداع؟', match, (v) => match = v),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: run,
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(14), backgroundColor: Lab.accent),
              child: Text('افحص 🎬', style: Lab.title(18)),
            ),
          ),
        ]),
      ),
      if (result != null) ...[
        const SizedBox(height: 14),
        Glass(
          child: Column(children: [
            Text('${result!.score}', style: Lab.title(64, _color(result!.score))),
            Text('من 100', style: Lab.body(14, Lab.muted)),
            const SizedBox(height: 10),
            for (final (ok, t) in result!.notes)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(ok ? '✅' : '⚠️'),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t, style: Lab.body(14))),
                ]),
              ),
            const SizedBox(height: 6),
            Text('هذا تقدير مبني على القواعد، مو نموذج مدرّب بعد. يصير أدق كل ما نجمع بيانات أكثر.',
                style: Lab.body(12, Lab.muted)),
          ]),
        ),
      ],
    ]);
  }

  Color _color(int s) => s >= 70 ? Lab.good : s >= 45 ? Lab.warn : Lab.accent;

  Widget _sw(String label, bool v, void Function(bool) set) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label, style: Lab.body(14)),
        value: v,
        onChanged: (x) => setState(() => set(x)),
      );
}
