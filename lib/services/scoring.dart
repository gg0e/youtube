import '../data/brain.dart';
import 'youtube_api.dart';

String fmt(num n) {
  String d(double x) => x.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
  if (n >= 1e6) return '${d(n / 1e6)} مليون';
  if (n >= 1e3) return '${d(n / 1e3)} ألف';
  return n.round().toString();
}

String fmtDuration(int sec) {
  final h = sec ~/ 3600, m = (sec % 3600) ~/ 60, s = sec % 60;
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}' : '$m:${s.toString().padLeft(2, '0')}';
}

/// Why did this video from a young channel take off? Plain-language reasons tied to the brain.
List<String> whyItBlewUp(VideoInfo v) {
  final c = v.channel;
  final out = <String>[];
  out.add('سرعة: ${fmt(v.viewsPerHour)} مشاهدة بالساعة من نزل.');
  if (c != null) {
    out.add('القناة عمرها ${c.ageDays} يوم، وبيها ${c.videoCount} فيديو بس.');
    if (c.videoCount <= 6) out.add('🚀 انفجرت بأقل من 6 فيديوهات، مثل القنوات الصاروخية.');
    final ratio = c.viewsPerVideo == 0 ? 0 : v.views / c.viewsPerVideo;
    if (ratio >= 2) out.add('هذا الفيديو جاب ${ratio.toStringAsFixed(1)}× معدل فيديوهات قناته، يعني هو اللي فتح الباب.');
    if (c.subs > 0 && v.views / c.subs >= 10) {
      out.add('المشاهدات أكثر من المشتركين بـ ${(v.views / c.subs).round()} مرة، يعني يوتيوب عرضه لناس غرباء.');
    }
  }
  if (v.likeRate >= 0.04) out.add('رضا عالي: ${(v.likeRate * 100).toStringAsFixed(1)}% من المشاهدين سووا لايك.');
  if (v.hoursSince <= 72) out.add('🆕 عمره أقل من 3 أيام، ويوتيوب يحب الجديد.');
  return out;
}

class Diff {
  Diff(this.label, this.a, this.b, this.winnerA, this.note);
  final String label, a, b, note;
  final bool? winnerA;
}

List<Diff> compareVideos(VideoInfo a, VideoInfo b) {
  bool? w(num x, num y) => x == y ? null : x > y;
  final ca = a.channel, cb = b.channel;
  return [
    Diff('مشاهدات بالساعة', fmt(a.viewsPerHour), fmt(b.viewsPerHour), w(a.viewsPerHour, b.viewsPerHour),
        'هذا أوضح مؤشر على شكد يوتيوب دافع الفيديو.'),
    Diff('نسبة اللايك', '${(a.likeRate * 100).toStringAsFixed(1)}%', '${(b.likeRate * 100).toStringAsFixed(1)}%',
        w(a.likeRate, b.likeRate), 'إشارة رضا. يوتيوب يكافئ الفيديو اللي يرضي الناس.'),
    Diff('الطول', fmtDuration(a.durationSec), fmtDuration(b.durationSec), null,
        'الطول وحده ما يحسم. المهم شكد الناس تكمّل.'),
    Diff('طول العنوان', '${a.title.length} حرف', '${b.title.length} حرف', null,
        'العنوان الطويل ينقص على الموبايل بعد 50 حرف تقريباً.'),
    Diff('ساعة النشر (UTC)', '${a.publishedAt.hour}:00', '${b.publishedAt.hour}:00', null,
        'وقت النشر يحدد مع منو يتنافس الفيديو بأول ساعات.'),
    if (ca != null && cb != null) ...[
      Diff('مشتركين القناة', fmt(ca.subs), fmt(cb.subs), w(ca.subs, cb.subs), 'الجمهور الأول اللي يجرب الفيديو.'),
      Diff('مشاهدات ÷ مشتركين', (a.views / (ca.subs == 0 ? 1 : ca.subs)).toStringAsFixed(1),
          (b.views / (cb.subs == 0 ? 1 : cb.subs)).toStringAsFixed(1),
          w(a.views / (ca.subs == 0 ? 1 : ca.subs), b.views / (cb.subs == 0 ? 1 : cb.subs)),
          'إذا عالي، يوتيوب طلّع الفيديو لبرّا جمهور القناة.'),
    ],
  ];
}

class CheckInput {
  CheckInput({
    required this.title,
    required this.minutes,
    required this.niche,
    required this.hook5s,
    required this.payoffIn30s,
    required this.thumbOneIdea,
    required this.titleMatchesThumb,
    required this.perWeek,
  });
  final String title;
  final double minutes;
  final Niche niche;
  final bool hook5s, payoffIn30s, thumbOneIdea, titleMatchesThumb;
  final double perWeek;
}

class CheckResult {
  CheckResult(this.score, this.notes);
  final int score;
  final List<(bool ok, String text)> notes;
}

/// Rule-based estimate (not a trained model yet). Each point ties to a rule in the brain.
CheckResult checkVideo(CheckInput i) {
  var s = 0.0;
  final n = <(bool, String)>[];
  void add(bool ok, double pts, String good, String bad) {
    if (ok) s += pts;
    n.add((ok, ok ? good : bad));
  }

  add(i.hook5s, 22, 'أول 5 ثواني بيها خطاف قوي.', 'أول 5 ثواني ضعيفة. هاي البوابة، يوتيوب يقيسها لحالها.');
  add(i.payoffIn30s, 18, 'تعطي المشاهد سبب يكمل قبل الثانية 30.',
      'ما أكو وعد واضح بأول 30 ثانية، وهي أكثر فترة ينقاس عليها الفيديو.');
  add(i.thumbOneIdea, 14, 'الصورة فكرة وحدة واضحة.', 'الصورة مزدحمة. خليها فكرة وحدة تنفهم بثانية.');
  add(i.titleMatchesThumb, 14, 'العنوان والصورة يكمّلون بعض.',
      'العنوان والصورة ما متفقين. لو خدعت المشاهد، يطلع بسرعة ويخسّر الفيديو.');
  final len = i.title.trim().length;
  add(len >= 20 && len <= 55, 8, 'طول العنوان مناسب للموبايل ($len حرف).',
      len < 20 ? 'العنوان قصير ($len حرف). ما يكفي حتى يثير الفضول.' : 'العنوان طويل ($len حرف) وراح ينقص على الموبايل.');
  add(i.perWeek >= 1 && i.perWeek <= 3, 8, 'وتيرة النشر مثل القنوات الصاروخية (1–3 بالأسبوع).',
      i.perWeek < 1 ? 'النشر قليل. القنوات الصاروخية تنزل فيديو ونص بالأسبوع تقريباً.' : 'النشر هواي. الأهم قوة كل فيديو مو العدد.');
  final open = i.niche.openness;
  s += open * 0.16;
  n.add((open >= 50, 'المجال "${i.niche.name}": درجة الانفتاح للقنوات الجديدة $open/100.'));
  final fit = (i.minutes - i.niche.medianMinutes).abs() <= i.niche.medianMinutes * 0.6;
  add(fit, 0, 'الطول قريب من اللي ينجح بهذا المجال (${i.niche.medianMinutes} دقيقة تقريباً).',
      'الطول بعيد عن المعتاد بهذا المجال (${i.niche.medianMinutes} دقيقة تقريباً).');
  return CheckResult(s.round().clamp(0, 100), n);
}
