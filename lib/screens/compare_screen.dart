import 'package:flutter/cupertino.dart';

import '../services/scoring.dart';
import '../services/youtube_api.dart';
import '../theme.dart';

class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key, this.pushed = false});
  final bool pushed;
  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final a = TextEditingController(), b = TextEditingController();
  VideoInfo? va, vb;
  bool loading = false;
  String? error;

  Future<void> run() async {
    FocusScope.of(context).unfocus();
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
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'المقارنة',
      showSettings: !widget.pushed,
      slivers: [
        SliverToBoxAdapter(
          child: Section(
            header: 'الصق رابطين بنفس الموضوع',
            children: [
              InputRow(controller: a, placeholder: 'الفيديو اللي ضرب', icon: CupertinoIcons.arrow_up_right_circle_fill),
              InputRow(controller: b, placeholder: 'الفيديو اللي فشل', icon: CupertinoIcons.arrow_down_right_circle_fill),
            ],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton('قارن', onPressed: run, loading: loading)),
        if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
        if (va == null && error == null)
          const SliverToBoxAdapter(child: EmptyNote('حط فيديو انتشر وفيديو ما انتشر، ويطلع لك الفرق بيناتهم نقطة نقطة.')),
        if (va != null && vb != null) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Row(children: [
                Expanded(child: _head(context, va!, 'الأول', Brand.green)),
                const SizedBox(width: 10),
                Expanded(child: _head(context, vb!, 'الثاني', Brand.gray)),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Section(
              header: 'الفرق',
              children: [for (final d in compareVideos(va!, vb!)) _row(p, d)],
            ),
          ),
        ],
      ],
    );
  }

  Widget _head(BuildContext context, VideoInfo v, String tag, Color c) {
    final p = Palette.of(context);
    return Container(
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(aspectRatio: 16 / 9, child: Image.network(v.thumb, fit: BoxFit.cover, errorBuilder: (_, _, _) => ColoredBox(color: p.fill))),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tag(tag, color: c),
            const SizedBox(height: 4),
            Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: font(13, weight: FontWeight.w600, color: p.text)),
            Text('${fmt(v.views)} مشاهدة', style: font(12, color: p.secondary)),
          ]),
        ),
      ]),
    );
  }

  Widget _row(Palette p, Diff d) {
    Color c(bool isA) => d.winnerA == null ? p.text : (d.winnerA == isA ? Brand.green : p.secondary);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(d.label, style: font(13, weight: FontWeight.w500, color: p.secondary)),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: Text(d.a, style: font(17, weight: FontWeight.w700, color: c(true)))),
          Expanded(child: Text(d.b, style: font(17, weight: FontWeight.w700, color: c(false)))),
        ]),
        const SizedBox(height: 2),
        Text(d.note, style: font(12.5, color: p.secondary)),
      ]),
    );
  }
}
