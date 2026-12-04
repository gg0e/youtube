import 'dart:math';

import 'youtube_api.dart';

/// Turns a channel's public numbers into findings and per-video reasons.
/// Everything is relative to the channel itself, so small and big channels are judged fairly.

const _days = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

double median(Iterable<num> xs) {
  final l = xs.map((e) => e.toDouble()).toList()..sort();
  if (l.isEmpty) return 0;
  final m = l.length ~/ 2;
  return l.length.isOdd ? l[m] : (l[m - 1] + l[m]) / 2;
}

bool isShort(VideoInfo v) => v.durationSec > 0 && v.durationSec <= 180;

String durationBucket(int sec) => sec <= 180
    ? 'شورتس'
    : sec < 300
        ? 'أقل من 5 د'
        : sec < 600
            ? '5–10 د'
            : sec < 1200
                ? '10–20 د'
                : 'أكثر من 20 د';

String hourBucket(int h) => h < 6
    ? 'بعد نص الليل'
    : h < 12
        ? 'الصبح'
        : h < 17
            ? 'الظهر'
            : h < 21
                ? 'العصر والمغرب'
                : 'الليل';

enum Verdict { hit, normal, weak, tooNew }

class Reason {
  const Reason(this.positive, this.text);
  final bool positive;
  final String text;
}

class VideoAnalysis {
  VideoAnalysis(this.v, this.ratio, this.verdict, this.reasons);
  final VideoInfo v;

  /// views ÷ channel median for the same format (short/long).
  final double ratio;
  final Verdict verdict;
  final List<Reason> reasons;
}

class Insight {
  const Insight(this.title, this.value, this.detail, this.positive);
  final String title, value, detail;
  final bool? positive;
}

class ChannelAnalysis {
  ChannelAnalysis({
    required this.videos,
    required this.insights,
    required this.medianLong,
    required this.medianShort,
    required this.hitRate,
    required this.trend,
  });
  final List<VideoAnalysis> videos;
  final List<Insight> insights;
  final double medianLong, medianShort, hitRate;

  /// last 10 vs previous 10 (median views), e.g. 1.4 = 40% better.
  final double? trend;
}

ChannelAnalysis analyseChannel(ChannelReport r) {
  final all = r.videos;
  final mature = all.where((v) => v.hoursSince >= 24 * 7).toList();
  final longs = mature.where((v) => !isShort(v)).toList();
  final shorts = mature.where(isShort).toList();
  final medLong = median(longs.map((v) => v.views));
  final medShort = median(shorts.map((v) => v.views));
  double base(VideoInfo v) => max(1, isShort(v) ? medShort : medLong);

  // Groups to learn what this channel's winners have in common.
  final rated = mature.map((v) => (v, v.views / base(v))).toList()..sort((a, b) => b.$2.compareTo(a.$2));
  final q = max(1, rated.length ~/ 4);
  final top = rated.take(q).map((e) => e.$1).toList();
  final bottom = rated.reversed.take(q).map((e) => e.$1).toList();

  double share(List<VideoInfo> l, bool Function(VideoInfo) f) => l.isEmpty ? 0 : l.where(f).length / l.length;
  bool hasNumber(VideoInfo v) => RegExp(r'[0-9٠-٩]').hasMatch(v.title);
  bool hasQuestion(VideoInfo v) => v.title.contains('?') || v.title.contains('؟');
  final topDur = median(top.where((v) => !isShort(v)).map((v) => v.durationSec));
  final topTitle = median(top.map((v) => v.title.length));
  final medLike = median(mature.map((v) => v.likeRate));
  final medComment = median(mature.map((v) => v.views == 0 ? 0 : v.comments / v.views));

  // Best slots by median ratio.
  String? bestOf(String Function(VideoInfo) key) {
    final g = <String, List<double>>{};
    for (final (v, ratio) in rated) {
      g.putIfAbsent(key(v), () => []).add(ratio);
    }
    final ok = g.entries.where((e) => e.value.length >= 2).toList();
    if (ok.isEmpty) return null;
    ok.sort((a, b) => median(b.value).compareTo(median(a.value)));
    return ok.first.key;
  }

  final bestDay = bestOf((v) => _days[v.publishedAt.toLocal().weekday - 1]);
  final bestHour = bestOf((v) => hourBucket(v.publishedAt.toLocal().hour));
  final bestLen = bestOf((v) => durationBucket(v.durationSec));

  // Gaps before each upload (all videos are newest first).
  final gapBefore = <String, double>{};
  for (var i = 0; i < all.length - 1; i++) {
    gapBefore[all[i].id] = all[i].publishedAt.difference(all[i + 1].publishedAt).inHours / 24;
  }

  final analyses = <VideoAnalysis>[];
  for (final v in all) {
    if (v.hoursSince < 24 * 7) {
      analyses.add(VideoAnalysis(v, v.views / base(v), Verdict.tooNew, [
        Reason(true, 'عمره ${v.hoursSince < 48 ? '${v.hoursSince.round()} ساعة' : '${(v.hoursSince / 24).round()} يوم'}. نحكم عليه بعد ما يكمل أسبوع.'),
        Reason(v.views / base(v) >= 0.5, 'لهسه جاب ${(100 * v.views / base(v)).round()}% من المعتاد لفيديوهات قناتك.'),
      ]));
      continue;
    }
    final ratio = v.views / base(v);
    final verdict = ratio >= 2 ? Verdict.hit : ratio >= 0.6 ? Verdict.normal : Verdict.weak;
    final rs = <Reason>[];

    if (v.likeRate > 0 && medLike > 0) {
      final x = v.likeRate / medLike;
      if (x >= 1.3) rs.add(Reason(true, 'اللايكات أعلى من معدل قناتك بـ ${((x - 1) * 100).round()}%. يوتيوب يقرأها رضا ويكافئ الفيديو.'));
      if (x <= 0.7) rs.add(Reason(false, 'اللايكات أقل من معدل قناتك بـ ${((1 - x) * 100).round()}%. إشارة إن اللي دخلوا ما انبسطوا.'));
    }
    final cr = v.views == 0 ? 0.0 : v.comments / v.views;
    if (medComment > 0 && cr >= medComment * 1.8) rs.add(const Reason(true, 'التعليقات ضعف معدل قناتك. الفيديو حرّك الناس.'));

    if (!isShort(v) && topDur > 0) {
      final d = v.durationSec / topDur;
      if (d >= 0.7 && d <= 1.4) {
        rs.add(Reason(true, 'طوله قريب من طول أنجح فيديوهاتك (${(topDur / 60).round()} دقيقة).'));
      } else {
        rs.add(Reason(false, 'طوله ${(v.durationSec / 60).round()} دقيقة، وأنجح فيديوهاتك تقريباً ${(topDur / 60).round()} دقيقة.'));
      }
    }

    final len = v.title.length;
    if (len > 60) rs.add(Reason(false, 'العنوان طويل ($len حرف) وينقص على الموبايل.'));
    if (len < 18) rs.add(Reason(false, 'العنوان قصير ($len حرف) وما يثير فضول كافي.'));
    if (len >= 18 && len <= 60 && (len - topTitle).abs() <= 12) rs.add(const Reason(true, 'طول العنوان مثل عناوين أنجح فيديوهاتك.'));

    final nTop = share(top, hasNumber), nBottom = share(bottom, hasNumber);
    if ((nTop - nBottom).abs() >= 0.3) {
      final good = hasNumber(v) == (nTop > nBottom);
      rs.add(Reason(good, hasNumber(v) ? 'العنوان بيه رقم${good ? '، ونجاحاتك عادةً بيها أرقام.' : '، وبقناتك الأرقام ما تشتغل زين.'}' : 'العنوان بدون رقم${good ? '، ومثل نجاحاتك.' : '، وأنجح فيديوهاتك عادةً بيها أرقام.'}'));
    }
    final qTop = share(top, hasQuestion), qBottom = share(bottom, hasQuestion);
    if ((qTop - qBottom).abs() >= 0.3 && hasQuestion(v)) {
      rs.add(Reason(qTop > qBottom, qTop > qBottom ? 'العنوان سؤال، والأسئلة تشتغل بقناتك.' : 'العنوان سؤال، وبقناتك الأسئلة أضعف.'));
    }

    final day = _days[v.publishedAt.toLocal().weekday - 1];
    final hour = hourBucket(v.publishedAt.toLocal().hour);
    if (bestDay != null && day == bestDay) rs.add(Reason(true, 'نزل يوم $day، وهو أفضل يوم بقناتك.'));
    if (bestHour != null && hour != bestHour && verdict == Verdict.weak) {
      rs.add(Reason(false, 'نزل $hour، وأفضل وقت بقناتك $bestHour.'));
    }

    final gap = gapBefore[v.id];
    if (gap != null && gap >= 14) rs.add(Reason(false, 'نزل بعد انقطاع ${gap.round()} يوم. الجمهور يبرد ويوتيوب ينسى القناة.'));
    if (gap != null && gap <= 1 && verdict == Verdict.weak) rs.add(const Reason(false, 'نزل بعد فيديو ثاني بأقل من يوم، فتنافسوا على نفس الجمهور.'));

    if (v.views > 0 && r.channel.subs > 0 && v.views > r.channel.subs * 3) {
      rs.add(const Reason(true, 'المشاهدات أكثر من مشتركينك بـ 3 مرات، يعني يوتيوب طلّعه لناس جدد.'));
    }

    rs.sort((a, b) => (a.positive == (verdict != Verdict.weak) ? 0 : 1).compareTo(b.positive == (verdict != Verdict.weak) ? 0 : 1));
    analyses.add(VideoAnalysis(v, ratio, verdict, rs.take(5).toList()));
  }

  final hits = analyses.where((a) => a.verdict == Verdict.hit).length;
  final judged = analyses.where((a) => a.verdict != Verdict.tooNew).length;
  final hitRate = judged == 0 ? 0.0 : hits / judged;

  double? trend;
  final longsNewest = all.where((v) => v.hoursSince >= 24 * 7).toList();
  if (longsNewest.length >= 12) {
    final n = min(10, longsNewest.length ~/ 2);
    final recent = median(longsNewest.take(n).map((v) => v.views / base(v)));
    final before = median(longsNewest.skip(n).take(n).map((v) => v.views / base(v)));
    if (before > 0) trend = recent / before;
  }

  final gaps = gapBefore.values.toList();
  final insights = <Insight>[
    if (trend != null)
      Insight('الاتجاه', trend >= 1 ? '+${((trend - 1) * 100).round()}%' : '-${((1 - trend) * 100).round()}%',
          'آخر الفيديوهات مقارنة بالقبلها.', trend >= 1),
    Insight('نسبة الضربات', '${(hitRate * 100).round()}%', 'فيديوهات جابت ضعف المعتاد أو أكثر.', hitRate >= 0.15),
    if (bestDay != null) Insight('أفضل يوم للنشر', bestDay, 'فيديوهات هذا اليوم جابت أعلى من غيرها بقناتك.', null),
    if (bestHour != null) Insight('أفضل وقت', bestHour, 'حسب توقيت تلفونك.', null),
    if (bestLen != null) Insight('أفضل طول', bestLen, 'هذا الطول أنجح شي بقناتك لهسه.', null),
    if (shorts.isNotEmpty && longs.isNotEmpty)
      Insight('شورتس ضد طويل', '${_k(medShort)} / ${_k(medLong)}', 'معدل مشاهدات الشورتس ضد الفيديو الطويل.', null),
    if (gaps.isNotEmpty)
      Insight('انتظام النشر', 'كل ${median(gaps).toStringAsFixed(1)} يوم',
          'أطول انقطاع ${gaps.reduce(max).round()} يوم. القنوات الصاروخية تنزل فيديو لفيديو ونص بالأسبوع.', median(gaps) <= 7),
  ];

  return ChannelAnalysis(
    videos: analyses,
    insights: insights,
    medianLong: medLong,
    medianShort: medShort,
    hitRate: hitRate,
    trend: trend,
  );
}

String _k(num n) => n >= 1e6
    ? '${(n / 1e6).toStringAsFixed(1)}M'
    : n >= 1e3
        ? '${(n / 1e3).toStringAsFixed(1)}K'
        : n.round().toString();
