import 'package:flutter/cupertino.dart';

import '../services/scoring.dart';
import '../services/youtube_api.dart';
import '../theme.dart';

/// "فاحص الإشارات": paste a video and see what YouTube measures on it — the public
/// signals (read via the API) plus the telemetry ladder the client itself reports.
class SignalsScreen extends StatefulWidget {
  const SignalsScreen({super.key});
  @override
  State<SignalsScreen> createState() => _SignalsScreenState();
}

class _SignalsScreenState extends State<SignalsScreen> {
  final url = TextEditingController();
  bool loading = false;
  String? error;
  VideoInfo? v;

  Future<void> _run() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await YouTubeApi().video(url.text);
      setState(() => v = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('ApiError: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final vi = v;
    return LargeTitlePage(
      title: 'فاحص الإشارات',
      showSettings: false,
      slivers: [
        SliverToBoxAdapter(
          child: Section(
            footer: 'يعرض الإشارات اللي يقيسها يوتيوب على الفيديو: العلنية نقرأها من الـ API، والباقي يرسلها مشغّل يوتيوب نفسه (ما تبين بالـ API).',
            children: [InputRow(controller: url, placeholder: 'رابط أي فيديو يوتيوب', icon: CupertinoIcons.link)],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton('افحص الإشارات', onPressed: _run, loading: loading)),
        if (loading) const SliverToBoxAdapter(child: AnalyzingBar('جاري فحص الإشارات', estimateSeconds: 20)),
        if (error != null) SliverToBoxAdapter(child: EmptyNote(error!, color: Brand.orange)),
        if (vi != null) ...[
          SliverToBoxAdapter(
            child: Section(header: 'إشارات علنية (مقاسة من الـ API)', children: [
              for (final s in _public(vi)) _sig(p, s.$1, s.$2, s.$3, true),
            ]),
          ),
          SliverToBoxAdapter(
            child: Section(header: 'إشارات يرسلها مشغّل يوتيوب (خفية)', children: [
              for (final s in _hidden) _sig(p, s.$1, s.$2, Brand.purple, false),
            ]),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
        if (vi == null && error == null)
          const SliverToBoxAdapter(child: EmptyNote('حط رابط فيديو وشوف شنو يراقب يوتيوب بيه نقطة نقطة. يحتاج مفتاح YouTube API.')),
      ],
    );
  }

  List<(String, String, Color)> _public(VideoInfo v) {
    final likePct = (v.likeRate * 100);
    final cph = v.views == 0 ? 0.0 : v.comments / v.views * 1000;
    final mins = v.durationSec / 60;
    return [
      ('${fmt(v.viewsPerHour)} مشاهدة/ساعة', 'أوضح مؤشر على شكد يوتيوب دافع الفيديو هالوكت.', v.viewsPerHour >= 500 ? Brand.green : Brand.gold),
      ('${likePct.toStringAsFixed(1)}% نسبة لايك', likePct >= 4 ? 'رضا عالي — إشارة إيجابية قوية.' : 'رضا متوسط. 4%+ يعتبر زين.', likePct >= 4 ? Brand.green : Brand.gray),
      ('${cph.toStringAsFixed(1)} تعليق/ألف مشاهدة', 'التفاعل بالتعليقات إشارة مشاركة.', cph >= 3 ? Brand.green : Brand.gray),
      ('${mins.toStringAsFixed(0)} دقيقة', mins >= 10 && mins <= 20 ? 'بالطول الذهبي (10–20) اللي ينفجر ضعف.' : 'برّة النطاق الذهبي 10–20 دقيقة.', mins >= 10 && mins <= 20 ? Brand.green : Brand.orange),
      ('عمره ${v.hoursSince < 48 ? '${v.hoursSince.round()} ساعة' : '${(v.hoursSince / 24).round()} يوم'}', v.hoursSince <= 720 ? 'طازة — يوتيوب يحب الجديد (أكثر من نص الاقتراحات <شهر).' : 'مو جديد، بس ممكن يرجع ينتشر بموجة ثانية.', v.hoursSince <= 720 ? Brand.green : Brand.gray),
    ];
  }

  static const _hidden = <(String, String)>[
    ('الثانية 5 — البوابة', 'المشغّل يرسل تبليغ خاص لمن المشاهد يوصل الثانية 5. الخروج قبلها ينحسب نقرة فاشلة.'),
    ('أول 30 ثانية (10/20/30)', 'يبلّغ بالثواني 10 و20 و30، وبعدها كل 40 ثانية — البداية تنقاس أدق بأربع مرات.'),
    ('الظهور الفعلي للصورة', 'كل صورة مصغّرة بيها علامة تشتغل لمن تبين على الشاشة فعلاً، فالنقر يتحسب على اللي شافوها.'),
    ('حضورك', 'يبلّغ هل الصفحة قدامك لو مخفية، شكد صارلك من آخر حركة، وهل الصوت مكتوم.'),
    ('130+ تجربة (fexp)', 'كل مشاهد داخل بأكثر من 130 نسخة تجريبية من الخوارزمية بنفس الوقت.'),
    ('الرضا (استبيان)', 'يوتيوب يسأل ناس "هل كان وقتاً مفيداً؟" ويدرّب نموذج يخمّن جوابهم للكل.'),
  ];

  Widget _sig(Palette p, String title, String detail, Color c, bool measured) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(measured ? CupertinoIcons.checkmark_seal_fill : CupertinoIcons.waveform_path_ecg, size: 18, color: c),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: font(15, weight: FontWeight.w700, color: p.text)),
              const SizedBox(height: 2),
              Text(detail, style: font(13, color: p.secondary, height: 1.4)),
            ]),
          ),
        ]),
      );
}
