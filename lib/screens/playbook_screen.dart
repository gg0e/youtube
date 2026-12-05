import 'package:flutter/cupertino.dart';

import '../services/winners.dart';
import '../theme.dart';

/// "دليل تقلّد القناة": study a successful channel and get a guide to replicate it.
class PlaybookScreen extends StatefulWidget {
  const PlaybookScreen({super.key, required this.channelInput, this.audience = 'ar'});
  final String channelInput, audience;
  @override
  State<PlaybookScreen> createState() => _PlaybookScreenState();
}

class _PlaybookScreenState extends State<PlaybookScreen> {
  bool loading = true;
  String? error;
  Playbook? pb;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await WinnerMiner().channelPlaybook(channelInput: widget.channelInput, audience: widget.audience);
      setState(() => pb = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', '').replaceFirst('ApiError: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final r = pb;
    return LargeTitlePage(
      title: 'دليل تقلّد القناة',
      showSettings: false,
      slivers: [
        if (loading) const SliverToBoxAdapter(child: AnalyzingBar('جاري دراسة القناة', estimateSeconds: 60)),
        if (error != null) ...[
          SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
          SliverToBoxAdapter(child: PrimaryButton('جرّب مرة ثانية', onPressed: _run)),
        ],
        if (r != null) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: HeroCard(
                eyebrow: 'صيغة ${r.channelTitle}',
                title: r.formula,
                children: const [],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Section(header: 'ليش هالقناة ناجحة', children: [
              for (final w in r.why) _bullet(p, CupertinoIcons.checkmark_seal_fill, Brand.green, w),
            ]),
          ),
          SliverToBoxAdapter(
            child: Section(header: 'دليل خطوة بخطوة حتى تنجح مثلهم', children: [
              for (final (i, s) in r.steps.indexed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(gradient: brandGradient, shape: BoxShape.circle),
                      child: Text('${i + 1}', style: font(12, weight: FontWeight.w700, color: CupertinoColors.white)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s, style: font(14.5, color: p.text, height: 1.45))),
                  ]),
                ),
            ]),
          ),
          if (r.firstVideos.isNotEmpty)
            SliverToBoxAdapter(
              child: Section(header: 'أول فيديوهاتك', children: [
                for (final v in r.firstVideos) _bullet(p, CupertinoIcons.play_circle_fill, Brand.red, v),
              ]),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ],
    );
  }

  Widget _bullet(Palette p, IconData i, Color c, String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 16, color: c),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: font(14.5, color: p.text, height: 1.45))),
        ]),
      );
}
