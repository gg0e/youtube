import 'package:flutter/cupertino.dart';

import '../services/deconstruct.dart';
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
  bool deepLoading = false;
  String? deepError;
  Comparison? deep;

  Future<void> runDeep() async {
    FocusScope.of(context).unfocus();
    setState(() {
      deepLoading = true;
      deepError = null;
    });
    try {
      final r = await Deconstructor().compare(a.text.trim(), b.text.trim());
      setState(() => deep = r);
    } catch (e) {
      setState(() => deepError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => deepLoading = false);
    }
  }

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
        if (loading) const SliverToBoxAdapter(child: AnalyzingBar('جاري جلب الفيديوين', estimateSeconds: 20)),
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
          SliverToBoxAdapter(child: PrimaryButton('ليش هذا نجح وهذا لا؟ (تحليل عميق)', onPressed: runDeep, loading: deepLoading)),
          if (deepLoading) const SliverToBoxAdapter(child: AnalyzingBar('جاري مقارنة الفيديوين', estimateSeconds: 90)),
          if (deepError != null) SliverToBoxAdapter(child: EmptyNote(deepError!, color: Brand.orange)),
          if (deep != null) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Brand.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                  child: Text.rich(TextSpan(children: [
                    const TextSpan(text: '🏆 '),
                    TextSpan(text: deep!.summary, style: font(14.5, weight: FontWeight.w600, color: p.text, height: 1.45)),
                  ])),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Section(header: 'ليش الأول فاز — زاوية بزاوية', children: [
                for (final (aspect, detail) in deep!.reasons)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(aspect, style: font(14, weight: FontWeight.w700, color: Brand.gold)),
                      const SizedBox(height: 2),
                      Text(detail, style: font(14, color: p.text, height: 1.4)),
                    ]),
                  ),
              ]),
            ),
            if (deep!.loserFixes.isNotEmpty)
              SliverToBoxAdapter(
                child: Section(header: 'شنو يصلّح الثاني', children: [
                  for (final f in deep!.loserFixes)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(CupertinoIcons.wrench_fill, size: 15, color: Brand.orange),
                        const SizedBox(width: 8),
                        Expanded(child: Text(f, style: font(14, color: p.text, height: 1.4))),
                      ]),
                    ),
                ]),
              ),
            if (deep!.copy.isNotEmpty)
              SliverToBoxAdapter(
                child: Section(header: 'قلّد هذا بقناتك', children: [
                  for (final c in deep!.copy)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(CupertinoIcons.checkmark_circle_fill, size: 16, color: Brand.green),
                        const SizedBox(width: 8),
                        Expanded(child: Text(c, style: font(14, color: p.text, height: 1.4))),
                      ]),
                    ),
                ]),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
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
