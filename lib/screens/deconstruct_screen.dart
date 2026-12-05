import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors;

import '../services/deconstruct.dart';
import '../theme.dart';

/// "فكّك فيديو": paste or pass a successful YouTube URL; Gemini watches it and
/// breaks it down part by part (story, editing, shots, audio, script...).
class DeconstructScreen extends StatefulWidget {
  const DeconstructScreen({super.key, this.url = '', this.autoRun = false});
  final String url;
  final bool autoRun;
  @override
  State<DeconstructScreen> createState() => _DeconstructScreenState();
}

class _DeconstructScreenState extends State<DeconstructScreen> {
  late final link = TextEditingController(text: widget.url);
  bool ar = true, loading = false;
  String? error;
  Deconstruction? result;

  @override
  void initState() {
    super.initState();
    if (widget.autoRun && widget.url.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  Future<void> _run() async {
    FocusScope.of(context).unfocus();
    if (link.text.trim().isEmpty) return;
    setState(() {
      loading = true;
      error = null;
      result = null;
    });
    try {
      final r = await Deconstructor().analyze(link.text.trim(), ar: ar);
      setState(() => result = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final r = result;
    return LargeTitlePage(
      title: 'فكّك فيديو',
      showSettings: false,
      slivers: [
        SliverToBoxAdapter(
          child: Section(
            footer: 'Gemini يتفرّج على الفيديو كامل ويفصّله: القصة، المونتاج، الزوايا، الصوت، الكلام، وكل التفاصيل.',
            children: [
              InputRow(controller: link, placeholder: 'رابط فيديو يوتيوب ناجح', icon: CupertinoIcons.link),
              FieldRow(label: 'لغة التحليل', child: Segmented(options: const {true: 'عربي', false: 'إنكليزي'}, value: ar, onChanged: (v) => setState(() => ar = v))),
            ],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton('فكّك الفيديو', onPressed: _run, loading: loading)),
        if (loading) const SliverToBoxAdapter(child: EmptyNote('Gemini كاعد يتفرّج على الفيديو ويفككه… ممكن تاخذ دقيقة.')),
        if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
        if (r != null) ...[
          SliverToBoxAdapter(child: _hero(p, r)),
          SliverToBoxAdapter(
            child: Section(header: 'لحظة بلحظة', children: [
              for (final (t, what, why) in r.beats) _beat(p, t, what, why),
            ]),
          ),
          SliverToBoxAdapter(
            child: Section(header: 'التفكيك من كل زاوية', children: [
              for (final (label, detail) in r.aspects) _aspect(p, label, detail),
            ]),
          ),
          SliverToBoxAdapter(
            child: Section(header: 'قلّد هذا بقناتك', children: [
              for (final c in r.copy)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(CupertinoIcons.checkmark_circle_fill, size: 17, color: Brand.green),
                    const SizedBox(width: 8),
                    Expanded(child: Text(c, style: font(14.5, color: p.text, height: 1.4))),
                  ]),
                ),
            ]),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ],
    );
  }

  Widget _hero(Palette p, Deconstruction r) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: HeroCard(
          eyebrow: 'الصيغة القابلة للتقليد',
          title: r.formula,
          children: [
            if (r.summary.isNotEmpty) Text(r.summary, style: font(14, color: Colors.white.withValues(alpha: 0.85), height: 1.5)),
            if (r.verdict.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                child: Text.rich(TextSpan(children: [
                  const TextSpan(text: '💡 '),
                  TextSpan(text: r.verdict, style: font(14.5, weight: FontWeight.w600, color: Colors.white)),
                ])),
              ),
            ],
          ],
        ),
      );

  Widget _beat(Palette p, String t, String what, String why) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: Brand.red.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
            child: Text(t, style: font(12.5, weight: FontWeight.w700, color: Brand.red)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(what, style: font(14.5, weight: FontWeight.w600, color: p.text, height: 1.35)),
              if (why.isNotEmpty) Text(why, style: font(13, color: p.secondary, height: 1.35)),
            ]),
          ),
        ]),
      );

  Widget _aspect(Palette p, String label, String detail) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: font(14.5, weight: FontWeight.w700, color: Brand.gold)),
          const SizedBox(height: 3),
          Text(detail, style: font(14, color: p.text, height: 1.45)),
        ]),
      );
}
