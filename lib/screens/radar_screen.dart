import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/scoring.dart';
import '../services/youtube_api.dart';
import '../theme.dart';

class RadarScreen extends StatefulWidget {
  const RadarScreen({super.key});
  @override
  State<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends State<RadarScreen> {
  final query = TextEditingController(text: 'قصة');
  int count = 10, days = 7, channelAge = 90;
  String region = '';
  bool loading = false;
  String? error;
  List<VideoInfo> results = [];

  Future<void> run() async {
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
        region: region,
      );
      setState(() => results = r);
      if (r.isEmpty) setState(() => error = 'ما لكيت قنوات جديدة بهذا البحث. جرّب كلمة ثانية لو مدة أطول.');
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const ScreenTitle('🚀 رادار القنوات', 'آخر القنوات الجديدة اللي انفجرت، وليش'),
      Glass(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: query, decoration: const InputDecoration(labelText: 'الموضوع (مثلاً: قصة، جسم الانسان، الحرب)')),
          const SizedBox(height: 12),
          _row('العدد', [10, 25, 50], count, (v) => count = v, (v) => '$v'),
          _row('الفيديو نزل خلال', [1, 7, 30], days, (v) => days = v, (v) => v == 1 ? 'يوم' : v == 7 ? 'أسبوع' : 'شهر'),
          _row('عمر القناة أقل من', [30, 90, 365], channelAge, (v) => channelAge = v,
              (v) => v == 30 ? 'شهر' : v == 90 ? '3 أشهر' : 'سنة'),
          _row('الدولة', ['', 'IQ', 'SA', 'EG'], region, (v) => region = v,
              (v) => {'': 'الكل', 'IQ': 'العراق', 'SA': 'السعودية', 'EG': 'مصر'}[v]!),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: loading ? null : run,
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(14), backgroundColor: Lab.accent),
              child: Text(loading ? 'كاعد أدوّر...' : 'دوّر 🔍', style: Lab.title(18)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('كل بحث ياخذ تقريباً 2% من حصة اليوم المجانية.', style: Lab.body(12, Lab.muted)),
          ),
        ]),
      ),
      if (loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
      if (error != null) Padding(padding: const EdgeInsets.all(12), child: Text(error!, style: Lab.body(15, Lab.warn))),
      for (final (i, v) in results.indexed) _card(i + 1, v),
    ]);
  }

  Widget _row<T>(String label, List<T> opts, T value, void Function(T) set, String Function(T) name) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          SizedBox(width: 110, child: Text(label, style: Lab.body(13, Lab.muted))),
          Expanded(
            child: Wrap(spacing: 6, children: [
              for (final o in opts)
                ChoiceChip(
                  label: Text(name(o), style: Lab.body(13)),
                  selected: value == o,
                  onSelected: (_) => setState(() => set(o)),
                ),
            ]),
          ),
        ]),
      );

  Widget _card(int rank, VideoInfo v) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Glass(
          padding: EdgeInsets.zero,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              onTap: () => launchUrl(Uri.parse(v.url), mode: LaunchMode.externalApplication),
              child: Stack(children: [
                AspectRatio(aspectRatio: 16 / 9, child: Image.network(v.thumb, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox())),
                Positioned(top: 10, right: 10, child: Pill('#$rank', color: Lab.accent)),
                Positioned(bottom: 10, left: 10, child: Pill(fmtDuration(v.durationSec), color: Colors.white)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(v.title, style: Lab.body(16, Lab.text, FontWeight.w800)),
                Text(v.channelTitle, style: Lab.body(13, Lab.muted)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Pill('${fmt(v.views)} مشاهدة', color: Lab.good),
                  if (v.channel != null) Pill('${fmt(v.channel!.subs)} مشترك'),
                  if (v.channel != null) Pill('القناة عمرها ${v.channel!.ageDays} يوم', color: Lab.warn),
                ]),
                const SizedBox(height: 10),
                Text('ليش انفجر؟', style: Lab.title(17, Lab.accent2)),
                for (final w in whyItBlewUp(v)) Text('• $w', style: Lab.body(14)),
              ]),
            ),
          ]),
        ),
      );
}
