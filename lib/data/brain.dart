/// The lab's knowledge base: every rule we found, with where it came from.
/// New discoveries are added here, and the radar / compare / check screens use them.
library;

enum Source { liveInspection, paper, youniverse, puppets }

extension SourceLabel on Source {
  String get label => switch (this) {
        Source.liveInspection => 'فحص مباشر ليوتيوب',
        Source.paper => 'أبحاث مهندسي يوتيوب',
        Source.youniverse => 'تحليل 12 ألف قناة',
        Source.puppets => 'المشاهدين الوهميين',
      };
}

class Rule {
  const Rule(this.icon, this.title, this.detail, this.source, this.ref);
  final String icon;
  final String title;
  final String detail;
  final Source source;
  final String ref;
}

const rules = <Rule>[
  Rule('⏱️', 'أول 5 ثواني هي البوابة',
      'يوتيوب يرسل تبليغ خاص لمن المشاهد يوصل الثانية 5. اللي يطلع قبلها، نقرته تنحسب كأنها فاشلة.',
      Source.liveInspection, 'atrUrl elapsedMediaTimeSeconds=5'),
  Rule('🔬', 'أول 30 ثانية تحت المجهر',
      'يبلّغ عن المشاهد بالثانية 10 و20 و30، وبعدها مرة كل 40 ثانية. البداية تنقاس أدق بأربع مرات من الباقي.',
      Source.liveInspection, 'videostatsScheduledFlushWalltimeSeconds=[10,20,30]'),
  Rule('👁️', 'الظهور ينحسب بس لمن الصورة تبين',
      'كل صورة مصغرة بيها علامة تبليغ تشتغل لمن تطلع على الشاشة. نسبة النقر تنحسب على اللي شافوها فعلاً.',
      Source.liveInspection, 'loggingDirectives.visibility'),
  Rule('🎧', 'يعرف إذا إنت حاضر فعلاً',
      'يبلّغ هل الصفحة قدامك لو مخفية، وشكد صار لك من آخر حركة، وهل الصوت مكتوم.',
      Source.liveInspection, 'vis / lact / muted'),
  Rule('🎲', 'كل مشاهد داخل بأكثر من 130 تجربة',
      'يوتيوب يجرّب نسخ مختلفة من الخوارزمية على كل شخص بنفس الوقت. هذا جزء من سبب العشوائية.',
      Source.liveInspection, 'fexp'),
  Rule('⏳', 'الهدف: وقت المشاهدة لكل ظهور',
      'النموذج يتنبأ شكد راح يتفرج الشخص إذا شاف الصورة. العنوان الخادع يجيب نقرة ويخسّر.',
      Source.paper, 'Covington et al. 2016'),
  Rule('😊', 'الرضا مو بس المشاهدة',
      'يوتيوب يسأل الناس "هل كان وقتاً مفيداً؟"، ويدرّب نموذج يتنبأ بالجواب لكل فيديو.',
      Source.paper, 'Zhao et al. 2019 / YouTube blog 2021'),
  Rule('📍', 'مكان الفيديو بالصفحة ينحسب',
      'النقرة على فيديو بالمركز العاشر أقوى من نقرة على المركز الأول، لأن الخوارزمية تصحح انحياز المكان.',
      Source.paper, 'Zhao et al. 2019'),
  Rule('🧭', 'يوتيوب يجرّب الجديد عمداً',
      'جزء من الظهور محجوز لمحتوى ما مجرّب، ويوتيوب يعتبره استثمار طويل الأمد.',
      Source.paper, 'Chen et al. 2021'),
  Rule('📅', 'أول شهر يحسم كل شي',
      'القنوات اللي كانت بأقوى 20% بالأسبوع 4، ثلثها انفجرت. الأضعف، أقل من 2%.',
      Source.youniverse, 'week-4 views/video vs week-26 subs, ρ=0.57'),
  Rule('🚀', 'الانفجار يصير بسرعة',
      'القنوات الصاروخية وصلت 10 آلاف مشترك بالأسبوع 6، بعد 6 فيديوهات بس.',
      Source.youniverse, 'median of top 10%'),
  Rule('🎯', 'القوة بكل فيديو، مو بالكثرة',
      'الصاروخية تنزل 1.4 فيديو بالأسبوع (البطيئة 0.8)، بس كل فيديو يجيب مشاهدات أكثر بـ 63 مرة.',
      Source.youniverse, 'median views per video'),
  Rule('📈', 'دفع مستمر، مو ضربة حظ',
      'القنوات الصاروخية مشاهداتها موزعة على كل الفيديوهات. الضربة الوحدة أكثر عند القنوات البطيئة.',
      Source.youniverse, 'best-week share 0.6% vs 2.3%'),
  Rule('🆕', 'يوتيوب مهووس بالجديد',
      '40% من الاقتراحات عمرها أقل من أسبوع، و20% أقل من يوم.',
      Source.puppets, '3 personas, Dec 2026'),
  Rule('🪑', 'مقاعد محجوزة للصغار',
      'بين 6% و17% من الاقتراحات فيديوهات تحت 10 آلاف مشاهدة، والنسبة تختلف حسب المجال.',
      Source.puppets, 'sidebar <10k views'),
  Rule('🧬', 'كل شخص يشوف يوتيوب مختلف',
      'بعد 4 فيديوهات بس، الصفحة الرئيسية صارت مختلفة بين المشاهدين بنسبة 96 إلى 98%.',
      Source.puppets, 'home overlap 2–4%'),
];

/// How open each niche is to small / new channels (from the puppets).
class Niche {
  const Niche(this.name, this.smallShare, this.top5Share, this.medianMinutes);
  final String name;

  /// % of sidebar recommendations with under 10k views.
  final int smallShare;

  /// % of recommendations taken by the 5 biggest channels.
  final int top5Share;
  final int medianMinutes;

  /// 0..100, higher = easier for a new channel.
  int get openness => (smallShare * 2.5 + (100 - top5Share) * 0.5).clamp(0, 100).round();
}

const niches = <Niche>[
  Niche('دراما وقصص', 14, 10, 16),
  Niche('علوم الجسم', 17, 13, 13),
  Niche('تاريخ وغموض', 6, 28, 33),
];
