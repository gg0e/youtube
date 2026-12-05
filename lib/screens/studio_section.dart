import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/scoring.dart';
import '../services/studio.dart';
import '../services/youtube_api.dart';
import '../theme.dart';

/// "تحليل بالملي": the owner signs in and sees YouTube Studio numbers with plain-language reasons.
class StudioSection extends StatefulWidget {
  const StudioSection({super.key, this.publicVideos = const []});
  final List<VideoInfo> publicVideos;
  @override
  State<StudioSection> createState() => _StudioSectionState();
}

class _StudioSectionState extends State<StudioSection> {
  bool busy = false;
  String? error;
  StudioReport? report;
  final extra = <String, VideoInfo>{};
  int? subsTotal;
  double? watchHours12mo;
  num? shortsViews90d;

  Future<void> signIn() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!Studio.signedIn) await Studio.signIn();
      final r = await Studio().load();
      final known = {for (final v in widget.publicVideos) v.id};
      final missing = r.videos.map((v) => v.id).where((id) => !known.contains(id)).toList();
      if (missing.isNotEmpty) {
        try {
          for (final v in await YouTubeApi().videosByIds(missing)) {
            extra[v.id] = v;
          }
        } catch (_) {}
      }
      try {
        final m = await Studio().monetization();
        final ct = await Studio().channelTotals();
        watchHours12mo = m.watchHours;
        shortsViews90d = m.shortsViews;
        subsTotal = ct.subs;
      } catch (_) {}
      setState(() => report = r);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  VideoInfo? info(String id) {
    for (final v in widget.publicVideos) {
      if (v.id == id) return v;
    }
    return extra[id];
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final r = report;
    if (r == null) return _signInCard(p);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _hero(r),
      if (subsTotal != null) _monetization(p),
      _traffic(p, r),
      if (r.countries.isNotEmpty) _countries(p, r),
      Section(
        header: 'كل فيديو من الداخل',
        footer: r.hasCtr ? null : 'الظهور ونسبة النقر ما متوفرة لحسابك من يوتيوب، فنعتمد على الاحتفاظ والمصادر.',
        children: [for (final v in r.videos.take(30)) _videoTile(p, r, v)],
      ),
    ]);
  }

  Widget _signInCard(Palette p) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: HeroCard(
          eyebrow: 'تحليل بالملي',
          title: 'سجل دخول بقناتك',
          trailing: const Icon(CupertinoIcons.lock_shield_fill, color: Brand.gold, size: 40),
          children: [
            Text(
              'نشوف أرقام يوتيوب ستوديو الحقيقية: وين يطلع المشاهد بكل فيديو، ومن وين إجت المشاهدات، وشكد يكمّلون، ونسبة النقر إذا متوفرة. وكل رقم وياه السبب.',
              style: font(14.5, color: Colors.white.withValues(alpha: 0.85), height: 1.55),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: busy ? null : signIn,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1F1F1F),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: busy
                    ? const CupertinoActivityIndicator()
                    : Text('G', style: font(20, weight: FontWeight.w700, color: Brand.blue)),
                label: Text('الدخول بحساب Google', style: font(16, weight: FontWeight.w600, color: const Color(0xFF1F1F1F))),
              ),
            ),
            const SizedBox(height: 8),
            Text('قراءة بس. التطبيق ما يكدر يغيّر أو ينشر أي شي بقناتك.', style: font(12, color: Colors.white.withValues(alpha: 0.6))),
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: font(13.5, color: Brand.gold)),
            ],
          ],
        ),
      );

  Widget _hero(StudioReport r) {
    final t = r.totals;
    Widget stat(String v, String k) => Expanded(
          child: Column(children: [
            Text(v, style: font(19, weight: FontWeight.w700, color: Colors.white)),
            Text(k, textAlign: TextAlign.center, style: font(11.5, color: Colors.white.withValues(alpha: 0.65))),
          ]),
        );
    final netSubs = (t['subscribersGained'] ?? 0) - (t['subscribersLost'] ?? 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: HeroCard(
        eyebrow: 'من يوتيوب ستوديو • آخر ${r.days} يوم',
        title: Studio.accountName ?? 'قناتك',
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () async {
            await Studio.signOut();
            setState(() => report = null);
          },
          child: Text('خروج', style: font(14, weight: FontWeight.w600, color: Brand.gold)),
        ),
        children: [
          Row(children: [
            stat(fmt(t['views'] ?? 0), 'مشاهدة'),
            stat(fmt((t['estimatedMinutesWatched'] ?? 0) / 60), 'ساعة مشاهدة'),
            stat('${(t['averageViewPercentage'] ?? 0).round()}%', 'يكمّلون من الفيديو'),
            stat('${netSubs >= 0 ? '+' : ''}$netSubs', 'مشترك'),
          ]),
        ],
      ),
    );
  }

  Widget _monetization(Palette p) {
    final subs = subsTotal ?? 0;
    final wh = watchHours12mo ?? 0;
    final sv = shortsViews90d ?? 0;
    final subsOk = subs >= 1000;
    final eligible = subsOk && (wh >= 4000 || sv >= 10000000);

    Widget bar(String label, double value, double target, String targetText) {
      final done = value >= target;
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(label, style: font(14.5, color: p.text))),
            Text('${fmt(value)} / $targetText', style: font(14, weight: FontWeight.w700, color: done ? Brand.green : p.text)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (value / target).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: p.fill,
              color: done ? Brand.green : Brand.red,
            ),
          ),
        ]),
      );
    }

    return Section(
      header: 'متابعة شروط الربح (YPP)',
      footer: eligible
          ? '🎉 حقّقت الشروط الأساسية! تكدر تقدّم على برنامج الشركاء.'
          : 'تحتاج: 1000 مشترك + (4000 ساعة مشاهدة بآخر سنة، أو 10 مليون مشاهدة شورتس بآخر 90 يوم).',
      children: [
        bar('مشتركين', subs.toDouble(), 1000, '1000'),
        bar('ساعات مشاهدة (12 شهر)', wh, 4000, '4000'),
        bar('مشاهدات شورتس (90 يوم)', sv.toDouble(), 10000000, '10 مليون'),
      ],
    );
  }

  Widget _traffic(Palette p, StudioReport r) {
    final total = r.traffic.fold<num>(0, (s, e) => s + (e.$2['views'] ?? 0));
    if (total == 0) return const SizedBox();
    final browse = r.traffic.where((e) => e.$1 == 'SUBSCRIBER').fold<num>(0, (s, e) => s + (e.$2['views'] ?? 0)) / total;
    final suggested = r.traffic.where((e) => e.$1 == 'RELATED_VIDEO').fold<num>(0, (s, e) => s + (e.$2['views'] ?? 0)) / total;
    final search = r.traffic.where((e) => e.$1 == 'YT_SEARCH').fold<num>(0, (s, e) => s + (e.$2['views'] ?? 0)) / total;
    final note = browse + suggested < 0.3
        ? 'يوتيوب بعده ما يدفع فيديوهاتك بالرئيسية والمقترحة (${((browse + suggested) * 100).round()}% بس). هذا معناه أول اختبار ما نجح: الخطاف والصورة يحتاجون تقوية.'
        : 'يوتيوب يدفع فيديوهاتك: ${((browse + suggested) * 100).round()}% من المشاهدات من الرئيسية والمقترحة.';
    return Section(
      header: 'من وين إجت المشاهدات',
      footer: search > 0.4 ? '$note والبحث ماخذ ${(search * 100).round()}%، يعني الناس تلكاك بالبحث أكثر من الاقتراحات.' : note,
      children: [
        for (final (k, m) in r.traffic.take(6))
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(trafficNames[k] ?? k, style: font(14.5, color: p.text))),
                Text('${((m['views'] ?? 0) * 100 / total).round()}%', style: font(14.5, weight: FontWeight.w700, color: p.text)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (m['views'] ?? 0) / total,
                  minHeight: 6,
                  backgroundColor: p.fill,
                  color: k == 'SUBSCRIBER' || k == 'RELATED_VIDEO' ? Brand.red : Brand.gold,
                ),
              ),
            ]),
          ),
      ],
    );
  }

  Widget _countries(Palette p, StudioReport r) => Section(header: 'أكثر الدول', children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (c, m) in r.countries) Tag('$c • ${fmt(m['views'] ?? 0)}', color: Brand.blue),
          ]),
        ),
      ]);

  Widget _videoTile(Palette p, StudioReport r, StudioVideo v) {
    final i = info(v.id);
    final good = v.avgPercent >= r.medianPercent;
    return Tile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 72,
          height: 40,
          child: i == null ? ColoredBox(color: p.fill) : Image.network(i.thumb, fit: BoxFit.cover, errorBuilder: (_, _, _) => ColoredBox(color: p.fill)),
        ),
      ),
      title: i?.title ?? v.id,
      subtitle: '${fmt(v.views)} مشاهدة • يكمّلون ${v.avgPercent.round()}%${v.ctr != null ? ' • نقر ${v.ctr!.toStringAsFixed(1)}%' : ''}',
      trailing: Icon(good ? CupertinoIcons.arrow_up_circle_fill : CupertinoIcons.arrow_down_circle_fill, color: good ? Brand.green : Brand.red),
      onTap: () => _detail(p, r, v, i),
    );
  }

  void _detail(Palette p, StudioReport r, StudioVideo v, VideoInfo? i) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.background,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          builder: (c, scroll) => FutureBuilder(
            future: Studio().retention(v.id),
            builder: (c, snap) {
              final curve = snap.data ?? const <(double, double, double)>[];
              final dur = i?.durationSec ?? (v.avgPercent > 0 ? (v.avgDuration * 100 / v.avgPercent).round() : 0);
              final dx = diagnoseRetention(curve, dur);
              final reasons = <(bool, String)>[
                (v.avgPercent >= r.medianPercent,
                    'الناس تكمّل ${v.avgPercent.round()}% منه، ومعدل قناتك ${r.medianPercent.round()}%.'),
                if (v.ctr != null && r.medianCtr > 0)
                  (v.ctr! >= r.medianCtr, 'نسبة النقر ${v.ctr!.toStringAsFixed(1)}%، ومعدل قناتك ${r.medianCtr.toStringAsFixed(1)}%. ${v.ctr! >= r.medianCtr ? 'الصورة والعنوان يجذبون.' : 'الصورة والعنوان يحتاجون شغل.'}'),
                if (v.views > 0) (v.subs * 1000 / v.views >= 5, 'جاب ${v.subs} مشترك (${(v.subs * 1000 / v.views).toStringAsFixed(1)} لكل ألف مشاهدة).'),
              ];
              return ListView(controller: scroll, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Text(i?.title ?? v.id, style: font(18, weight: FontWeight.w700, color: p.text)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: Container(
                    height: 210,
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                    decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('منحنى الاحتفاظ', style: font(13, weight: FontWeight.w600, color: p.secondary)),
                      const SizedBox(height: 8),
                      Expanded(
                        child: snap.connectionState != ConnectionState.done
                            ? const Center(child: CupertinoActivityIndicator())
                            : snap.hasError
                                ? Center(child: Text('ما كدرت أجيب المنحنى: ${snap.error}', style: font(13, color: Brand.orange)))
                                : curve.isEmpty
                                    ? Center(child: Text('ما أكو بيانات كافية لهذا الفيديو بعد.', style: font(13, color: p.secondary)))
                                    : CustomPaint(painter: _RetentionPainter(curve, dur, p), size: Size.infinite),
                      ),
                    ]),
                  ),
                ),
                if (dx.isNotEmpty)
                  Section(header: 'شنو يكول المنحنى', children: [
                    for (final (ok, t) in dx)
                      Tile(leading: IconBadge(ok ? CupertinoIcons.checkmark : CupertinoIcons.exclamationmark, ok ? Brand.green : Brand.orange, size: 26), title: t),
                  ]),
                Section(
                  header: 'الأسباب',
                  footer: 'كل رقم ينقارن بمعدل قناتك نفسها.',
                  children: [
                    for (final (ok, t) in reasons)
                      Tile(leading: IconBadge(ok ? CupertinoIcons.arrow_up : CupertinoIcons.arrow_down, ok ? Brand.green : Brand.red, size: 26), title: t),
                  ],
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

class _RetentionPainter extends CustomPainter {
  _RetentionPainter(this.curve, this.duration, this.p);
  final List<(double, double, double)> curve;
  final int duration;
  final Palette p;

  @override
  void paint(Canvas canvas, Size s) {
    final maxY = curve.map((c) => c.$2).fold<double>(1, (a, b) => b > a ? b : a);
    // RTL: start of the video on the right.
    Offset pt(double x, double y) => Offset(s.width * (1 - x), s.height * (1 - y / maxY));
    final grid = Paint()
      ..color = p.separator
      ..strokeWidth = 1;
    for (final g in [0.25, 0.5, 0.75]) {
      canvas.drawLine(Offset(0, s.height * (1 - g / maxY)), Offset(s.width, s.height * (1 - g / maxY)), grid);
    }
    final line = Path()..moveTo(pt(curve.first.$1, curve.first.$2).dx, pt(curve.first.$1, curve.first.$2).dy);
    for (final c in curve.skip(1)) {
      final o = pt(c.$1, c.$2);
      line.lineTo(o.dx, o.dy);
    }
    final fill = Path.from(line)
      ..lineTo(pt(curve.last.$1, 0).dx, s.height)
      ..lineTo(pt(curve.first.$1, 0).dx, s.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Brand.red.withValues(alpha: 0.35), Brand.red.withValues(alpha: 0)],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = Brand.red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    if (duration > 0) {
      for (final (sec, label) in [(5, '5ث'), (30, '30ث')]) {
        final x = sec / duration;
        if (x > 1) continue;
        final dx = s.width * (1 - x);
        canvas.drawLine(Offset(dx, 0), Offset(dx, s.height), Paint()
          ..color = Brand.gold.withValues(alpha: 0.7)
          ..strokeWidth = 1.2);
        final tp = TextPainter(text: TextSpan(text: label, style: font(10, weight: FontWeight.w700, color: Brand.gold)), textDirection: TextDirection.rtl)
          ..layout();
        tp.paint(canvas, Offset(dx - tp.width - 2, 0));
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
