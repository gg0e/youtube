import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../data/brain.dart';
import '../services/scoring.dart';
import '../services/video_ai.dart';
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

  XFile? video;
  int? videoBytes;
  VideoPlayerController? player;
  bool analysing = false;
  String? status, aiError;
  AiReview? review;

  @override
  void dispose() {
    player?.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final f = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (f == null) return;
    await player?.dispose();
    final c = f.path.startsWith('blob:') || f.path.startsWith('http')
        ? VideoPlayerController.networkUrl(Uri.parse(f.path))
        : VideoPlayerController.contentUri(Uri.file(f.path));
    final size = await f.length();
    setState(() {
      video = f;
      videoBytes = size;
      player = c;
      review = null;
      aiError = null;
    });
    try {
      await c.initialize();
      setState(() {
        final d = c.value.duration.inSeconds;
        if (d > 0) minutes = (d / 60).clamp(1, 60).toDouble();
      });
    } catch (_) {
      setState(() {});
    }
  }

  Future<void> analyse() async {
    final f = video;
    if (f == null) return;
    setState(() {
      analysing = true;
      aiError = null;
      status = 'كاعد أجهز الفيديو…';
    });
    try {
      final bytes = await f.readAsBytes();
      final r = await VideoAi().review(
        bytes: bytes,
        mimeType: f.mimeType ?? 'video/mp4',
        title: title.text,
        niche: niches[nicheIndex].name,
        onStatus: (s) => setState(() => status = s),
      );
      int part(String l) => r.parts.firstWhere((p) => p.$1 == l, orElse: () => (l, 0, '')).$2;
      setState(() {
        review = r;
        hook5s = part('أول 5 ثواني') >= 7;
        payoff30 = part('الوعد بأول 30 ثانية') >= 7;
        match = part('تطابق العنوان') >= 7;
      });
      run();
    } catch (e) {
      setState(() => aiError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      setState(() => analysing = false);
    }
  }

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
        SliverToBoxAdapter(child: _uploadCard(p)),
        if (video != null) SliverToBoxAdapter(child: PrimaryButton('افحص الفيديو بالذكاء الاصطناعي', onPressed: analyse, loading: analysing)),
        if (analysing)
          SliverToBoxAdapter(
            child: AnalyzingBar(
              status ?? 'جاري المعالجة…',
              estimateSeconds: videoBytes == null ? 90 : ((videoBytes! / 1e6) * 1.2 + 60).round().clamp(60, 240),
            ),
          ),
        if (aiError != null) SliverToBoxAdapter(child: EmptyNote(aiError!, color: Brand.orange)),
        if (review != null) ..._reviewSlivers(p, review!),
        SliverToBoxAdapter(
          child: Section(header: 'معلومات الفيديو', children: [
            InputRow(controller: title, placeholder: 'عنوان الفيديو', icon: CupertinoIcons.textformat),
            FieldRow(
              label: 'المجال',
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (i, n) in niches.indexed)
                    ChoiceChip(
                      label: Text(n.name, style: font(12.5, color: nicheIndex == i ? Colors.white : Palette.of(context).text)),
                      selected: nicheIndex == i,
                      selectedColor: Brand.red,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => nicheIndex = i),
                    ),
                ],
              ),
            ),
            _slider(p, 'الطول', '${minutes.round()} دقيقة', minutes, 1, 60, (v) => minutes = v),
            _slider(p, 'كم فيديو بالأسبوع', perWeek.toStringAsFixed(1), perWeek, 0.5, 7, (v) => perWeek = v),
          ]),
        ),
        SliverToBoxAdapter(
          child: Section(
            header: 'البداية والتغليف',
            footer: review == null ? null : 'تعبّت تلقائياً من فحص الفيديو. تكدر تغيرها.',
            children: [
              _switch(CupertinoIcons.timer, Brand.red, 'أول 5 ثواني بيها خطاف؟', hook5s, (v) => hook5s = v),
              _switch(CupertinoIcons.scope, Brand.orange, 'وعد واضح قبل الثانية 30؟', payoff30, (v) => payoff30 = v),
              _switch(CupertinoIcons.photo, Brand.blue, 'الصورة فكرة وحدة واضحة؟', thumbOne, (v) => thumbOne = v),
              _switch(CupertinoIcons.link, Brand.purple, 'العنوان والصورة متفقين بدون خداع؟', match, (v) => match = v),
            ],
          ),
        ),
        SliverToBoxAdapter(child: PrimaryButton('احسب العلامة النهائية', onPressed: run)),
        if (result != null) ...[
          SliverToBoxAdapter(child: _score(p, result!.score)),
          SliverToBoxAdapter(
            child: Section(
              header: 'حسب قواعد الأسرار',
              footer: 'العلامة تجمع فحص الفيديو وقواعد الأسرار. هذا تقدير، مو ضمان.',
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

  Widget _uploadCard(Palette p) {
    final c = player;
    final ready = c != null && c.value.isInitialized;
    if (video == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: GestureDetector(
          onTap: pick,
          child: HeroCard(
            eyebrow: 'الخطوة الأولى',
            title: 'ارفع الفيديو قبل ما تنشره',
            trailing: Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(gradient: brandGradient, shape: BoxShape.circle),
              child: const Icon(CupertinoIcons.arrow_up, color: Colors.white, size: 28),
            ),
            children: [
              Text(
                'يتفرج عليه الذكاء الاصطناعي، ويقيس أول 5 ثواني وأول 30 ثانية والإيقاع والصوت، ويكلك وين راح يطلع المشاهد وشلون تصلّحه.',
                style: font(14.5, color: Colors.white.withValues(alpha: 0.85), height: 1.55),
              ),
            ],
          ),
        ),
      );
    }
    final d = ready ? c.value.duration : Duration.zero;
    final sz = ready ? c.value.size : Size.zero;
    final vertical = sz.height > sz.width;
    final low = ready && (vertical ? sz.width : sz.height) < 720;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Container(
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          AspectRatio(
            aspectRatio: ready ? c.value.aspectRatio.clamp(0.5, 2.0) : 16 / 9,
            child: ready
                ? Stack(alignment: Alignment.center, children: [
                    VideoPlayer(c),
                    GestureDetector(
                      onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: Colors.black54,
                        child: Icon(c.value.isPlaying ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill, color: Colors.white),
                      ),
                    ),
                  ])
                : ColoredBox(color: p.fill, child: const Center(child: CupertinoActivityIndicator())),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Expanded(
                child: Wrap(spacing: 6, runSpacing: 6, children: [
                  if (ready) Tag(fmtDuration(d.inSeconds), color: Brand.blue),
                  if (ready) Tag('${sz.width.round()}×${sz.height.round()}', color: low ? Brand.orange : Brand.green),
                  if (ready) Tag(vertical ? (d.inSeconds <= 180 ? 'شورتس' : 'عمودي') : 'فيديو طويل', color: Brand.purple),
                  if (videoBytes != null) Tag('${(videoBytes! / 1e6).toStringAsFixed(0)} MB', color: Brand.gray),
                ]),
              ),
              CupertinoButton(padding: EdgeInsets.zero, onPressed: pick, child: Text('غيّر', style: font(15, weight: FontWeight.w600, color: Brand.red))),
            ]),
          ),
          if (low)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Text('الجودة أقل من 720p. يوتيوب يعرض الفيديو الواضح أكثر، صدّره بجودة أعلى.', style: font(13, color: Brand.orange)),
            ),
        ]),
      ),
    );
  }

  List<Widget> _reviewSlivers(Palette p, AiReview r) {
    final verdict = switch (r.verdict) {
      'ready' => ('جاهز ينتشر', Brand.green),
      'needs_edits' => ('يحتاج تعديلات', Brand.orange),
      _ => ('ضعيف حالياً', Brand.red),
    };
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: HeroCard(
            eyebrow: 'نتيجة فحص الفيديو',
            title: verdict.$1,
            trailing: ScoreRing(r.score, size: 78, onDark: true),
            children: [
              for (final (label, s, comment) in r.parts) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: Text(label, style: font(14, weight: FontWeight.w600, color: Colors.white))),
                  Text('$s/10', style: font(14, weight: FontWeight.w700, color: s >= 7 ? Brand.green : s >= 5 ? Brand.gold : Brand.red)),
                ]),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: s / 10,
                    minHeight: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    color: s >= 7 ? Brand.green : s >= 5 ? Brand.gold : Brand.red,
                  ),
                ),
                if (comment.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(comment, style: font(13, color: Colors.white.withValues(alpha: 0.7))),
                  ),
              ],
            ],
          ),
        ),
      ),
      if (r.risks.isNotEmpty)
        SliverToBoxAdapter(
          child: Section(header: 'وين ممكن يطلع المشاهد', children: [
            for (final (t, issue, fix) in r.risks)
              Tile(
                leading: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Brand.red.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                  child: Text(t, textDirection: TextDirection.ltr, style: font(13, weight: FontWeight.w700, color: Brand.red)),
                ),
                title: issue,
                subtitle: 'التصليح: $fix',
                subtitleLines: 4,
              ),
          ]),
        ),
      if (r.fixes.isNotEmpty)
        SliverToBoxAdapter(
          child: Section(header: 'أهم التعديلات', children: [
            for (final (i, f) in r.fixes.indexed)
              Tile(leading: IconBadge(CupertinoIcons.wrench_fill, i == 0 ? Brand.red : Brand.gold, size: 28), title: f),
          ]),
        ),
    ];
  }

  Widget _score(Palette p, int s) {
    final c = s >= 70 ? Brand.green : s >= 45 ? Brand.orange : Brand.red;
    final label = s >= 70 ? 'جاهز للنشر' : s >= 45 ? 'يحتاج تحسين' : 'ضعيف';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(18)),
        child: Column(children: [
          ScoreRing(s, size: 120),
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
