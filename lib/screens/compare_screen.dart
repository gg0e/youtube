import 'package:flutter/material.dart';

import '../services/scoring.dart';
import '../services/youtube_api.dart';
import '../theme.dart';

class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});
  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final a = TextEditingController(), b = TextEditingController();
  VideoInfo? va, vb;
  bool loading = false;
  String? error;

  Future<void> run() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final api = YouTubeApi();
      final r = await Future.wait([api.video(a.text), api.video(b.text)]);
      setState(() {
        va = r[0];
        vb = r[1];
      });
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const ScreenTitle('⚔️ المقارنة', 'فيديو ضرب ضد فيديو فشل: شنو الفرق؟'),
      Glass(
        child: Column(children: [
          TextField(controller: a, decoration: const InputDecoration(labelText: 'رابط الفيديو الأول (اللي ضرب)')),
          const SizedBox(height: 10),
          TextField(controller: b, decoration: const InputDecoration(labelText: 'رابط الفيديو الثاني (اللي فشل)')),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: loading ? null : run,
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(14), backgroundColor: Lab.accent),
              child: Text(loading ? 'كاعد أقارن...' : 'قارن ⚔️', style: Lab.title(18)),
            ),
          ),
        ]),
      ),
      if (error != null) Padding(padding: const EdgeInsets.all(12), child: Text(error!, style: Lab.body(15, Lab.warn))),
      if (va != null && vb != null) ...[
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _head(va!, 'الأول')),
          const SizedBox(width: 10),
          Expanded(child: _head(vb!, 'الثاني')),
        ]),
        const SizedBox(height: 10),
        for (final d in compareVideos(va!, vb!)) _diff(d),
      ],
    ]);
  }

  Widget _head(VideoInfo v, String tag) => Glass(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(aspectRatio: 16 / 9, child: Image.network(v.thumb, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox())),
          ),
          const SizedBox(height: 6),
          Pill(tag),
          Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Lab.body(13, Lab.text, FontWeight.w700)),
          Text('${fmt(v.views)} مشاهدة', style: Lab.body(12, Lab.good)),
        ]),
      );

  Widget _diff(Diff d) {
    Color c(bool isA) => d.winnerA == null ? Lab.text : (d.winnerA == isA ? Lab.good : Lab.muted);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Glass(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(d.label, style: Lab.title(17, Lab.accent2)),
          Row(children: [
            Expanded(child: Text(d.a, style: Lab.body(18, c(true), FontWeight.w800))),
            Expanded(child: Text(d.b, style: Lab.body(18, c(false), FontWeight.w800))),
          ]),
          Text(d.note, style: Lab.body(13, Lab.muted)),
        ]),
      ),
    );
  }
}
