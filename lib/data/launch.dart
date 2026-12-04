/// New-channel advice for each audience, built from what the lab measured.
library;

import 'package:flutter/cupertino.dart';

import '../theme.dart';

class NichePick {
  const NichePick(this.name, this.score, this.why, this.format, this.example);
  final String name;

  /// 0..100 chance indicator from our data (openness for Arabic, rocket lift for English).
  final int score;
  final String why, format, example;
}

class LaunchStep {
  const LaunchStep(this.icon, this.color, this.title, this.detail, this.basis);
  final IconData icon;
  final Color color;
  final String title, detail, basis;
}

class Audience {
  const Audience({
    required this.label,
    required this.picks,
    required this.avoid,
    required this.dataNote,
  });
  final String label;
  final List<NichePick> picks;
  final String avoid;
  final String dataNote;
}

const arabic = Audience(
  label: 'العربي',
  picks: [
    NichePick(
      'علوم الجسم والصحة',
      86,
      'أكثر مجال يعطي القنوات الصغيرة مكان بالاقتراحات (17% فيديوهات صغيرة)، وما محتكره أحد.',
      'فيديو 10–14 دقيقة: سؤال غريب عن الجسم، وجواب بقصة.',
      'شنو يصير لجسمك إذا ما نمت 3 أيام؟',
    ),
    NichePick(
      'دراما وقصص واقعية',
      80,
      'أكبر 5 قنوات ماخذة 10% بس من الاقتراحات، يعني الساحة موزعة والباب مفتوح.',
      'قصة 12–18 دقيقة، تبدي من أخطر لحظة بيها.',
      'رجع للبيت ولكى عائلته اختفت…',
    ),
  ],
  avoid: 'التاريخ والغموض: 5 قنوات كبيرة ماخذة 28% من الاقتراحات، والفيديوهات الصغيرة بس 6%.',
  dataNote: 'من المشاهدين الوهميين على يوتيوب العربي، ديسمبر 2026.',
);

const english = Audience(
  label: 'الإنكليزي',
  picks: [
    NichePick(
      'تعليم بأسلوب كوميدي',
      88,
      'الكوميديا أكثر فئة تطلع منها قنوات صاروخية (1.75× المعدل)، والتعليم 1.24×. خلطهم يجمع القوتين.',
      'رسوم بسيطة مضحكة تشرح سؤال واحد بـ 6–10 دقايق.',
      'Why do we still have wisdom teeth?',
    ),
    NichePick(
      'ترفيه وتحديات',
      72,
      'الترفيه 1.26× المعدل، وهو أكبر فئة بين القنوات الصاروخية (26% منها).',
      'فكرة وحدة قوية بالعنوان، وتصعيد مستمر للنهاية.',
      'I tried living like a caveman for 7 days',
    ),
  ],
  avoid: 'العلوم والتقنية: أضعف فئة (0.57× المعدل). والألعاب والموسيقى تحت المعدل.',
  dataNote: 'من تحليل 12 ألف قناة إنكليزية جديدة (2016–2019). البيانات قديمة شوية، فنأكدها بالرادار.',
);

/// The launch plan: what rocket channels did, step by step.
const launchPlan = <LaunchStep>[
  LaunchStep(CupertinoIcons.antenna_radiowaves_left_right, Brand.blue, 'دوّر بالرادار قبل ما تصور',
      'شوف شنو انفجر بمجالك آخر 7 أيام عند قنوات جديدة. خذ الشكل والفكرة، مو المحتوى.',
      'يوتيوب مهووس بالجديد: 40% من الاقتراحات عمرها أقل من أسبوع.'),
  LaunchStep(CupertinoIcons.photo, Brand.purple, 'الصورة والعنوان فكرة وحدة',
      'الصورة تنفهم بثانية، والعنوان بين 20 و55 حرف، والاثنين يكمّلون بعض بدون خداع.',
      'الظهور ينحسب بس لمن الصورة تبين، والهدف وقت مشاهدة لكل ظهور.'),
  LaunchStep(CupertinoIcons.timer, Brand.red, 'أول 5 ثواني: الخطاف',
      'ابدي من أقوى لحظة. لا مقدمة ولا ترحيب ولا شعار.',
      'يوتيوب يرسل تبليغ خاص بالثانية 5.'),
  LaunchStep(CupertinoIcons.scope, Brand.gold, 'قبل الثانية 30: الوعد',
      'كول للمشاهد شنو راح ياخذ إذا كمّل، وخلي سؤال مفتوح للنهاية.',
      'يبلّغ بالثانية 10 و20 و30، وهي أدق فترة ينقاس عليها الفيديو.'),
  LaunchStep(CupertinoIcons.calendar, Brand.green, '6 فيديوهات بأول 6 أسابيع',
      'فيديو لفيديو ونص بالأسبوع. قوة كل فيديو أهم من العدد.',
      'القنوات الصاروخية وصلت 10 آلاف مشترك بالأسبوع 6 بعد 6 فيديوهات.'),
  LaunchStep(CupertinoIcons.person_2, Brand.teal, 'لا تجيب مشاهدين غرباء عن المجال',
      'لا مشاهدات مزيفة، ولا تنشر الفيديو لأصدقاء ما يهمهم الموضوع. خلي يوتيوب يلكه جمهوره.',
      'استنتاج: يوتيوب يتعلم من أول جمهور. الجمهور الغلط يعلّمه الشي الغلط.'),
  LaunchStep(CupertinoIcons.chart_bar_alt_fill, Brand.orange, 'بالأسبوع 4 قرر',
      'قارن مشاهدات كل فيديو بقنوات مجالك الجديدة. إذا بأقوى 20% كمّل، وإذا لا غيّر الشكل أو المجال.',
      'أقوى 20% بالأسبوع 4: ثلثها انفجرت. الأضعف: أقل من 2%.'),
];
