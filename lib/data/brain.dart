/// The lab's knowledge base: every rule we found, with where it came from.
/// New discoveries are added here, and the radar / compare / check screens use them.
library;

import 'package:flutter/cupertino.dart';

import '../theme.dart';

enum Source { official, liveInspection, paper, youniverse, puppets }

extension SourceLabel on Source {
  String get label => switch (this) {
        Source.official => 'يوتيوب رسمياً',
        Source.liveInspection => 'فحص مباشر ليوتيوب',
        Source.paper => 'أبحاث مهندسي يوتيوب',
        Source.youniverse => 'تحليل 12 ألف قناة',
        Source.puppets => 'المشاهدين الوهميين',
      };

  Color get color => switch (this) {
        Source.official => Brand.gold,
        Source.liveInspection => Brand.red,
        Source.paper => Brand.blue,
        Source.youniverse => Brand.purple,
        Source.puppets => Brand.teal,
      };

  IconData get icon => switch (this) {
        Source.official => CupertinoIcons.checkmark_seal_fill,
        Source.liveInspection => CupertinoIcons.waveform_path_ecg,
        Source.paper => CupertinoIcons.doc_text,
        Source.youniverse => CupertinoIcons.chart_bar_alt_fill,
        Source.puppets => CupertinoIcons.person_2_fill,
      };
}

class Rule {
  const Rule(this.icon, this.title, this.detail, this.source, this.ref);
  final IconData icon;
  final String title;
  final String detail;
  final Source source;
  final String ref;
}

const rules = <Rule>[
  Rule(CupertinoIcons.star_fill, 'بس تقييم 4 و5 نجوم ينحسب "وقت مفيد"',
      'يوتيوب يسأل المشاهدين يقيّمون الفيديو من 1 لـ 5. بس 4 و5 نجوم تنحسب "وقت مشاهدة مفيد"، ونموذج يتنبأ بهالتقييم لكل الناس حتى اللي ما جاوبوا.',
      Source.official, "blog.youtube: On YouTube's recommendation system"),
  Rule(CupertinoIcons.list_bullet, 'الإشارات الرسمية',
      'يوتيوب يذكر: النقر، ووقت المشاهدة، وإجابات الاستبيان، والمشاركة، واللايك والديسلايك، وزر "غير مهتم". مو المشاهدات وحدها.',
      Source.official, 'support.google.com/youtube/answer/16089387'),
  Rule(CupertinoIcons.person, 'الاقتراح لكل مشاهد بروحه',
      'يوتيوب ما يدز الفيديو لمجموعة. يختار لكل شخص حسب تاريخه. فالسؤال الصح: هل فيديوي يناسب شخص يتفرج على هالنوع؟',
      Source.official, 'Todd Beaupré (YouTube), via PPC Land 2026'),
  Rule(CupertinoIcons.arrow_2_squarepath, 'اختبار الصورة يفوز بوقت المشاهدة، مو بالنقر',
      'بأداة Test & Compare، الفائز هو اللي جاب أكثر حصة من وقت المشاهدة، مو أكثر نقرات. صورة تجيب نقر وبعدها خروج تخسر.',
      Source.official, 'support.google.com/youtube/answer/13861714'),
  Rule(CupertinoIcons.arrow_counterclockwise, 'الخوارزمية ما تستسلم على فيديو',
      'فيديوهات تنفجر بعد أسابيع. الفيديو القديم يرجع ينعرض إذا صار يناسب ناس. لا تحكم على فيديو من أول يومين.',
      Source.official, 'Rene Ritchie (YouTube), June 2024'),
  Rule(CupertinoIcons.trash_slash, 'لا تحذف الفيديوهات الضعيفة',
      'الحذف يقطع رابط القناة بالناس اللي تفرجوا. خليه "غير مدرج" بدل الحذف. وفيديو ضعيف ما يجر الفيديو الجاي، لأن التقييم لكل فيديو.',
      Source.official, 'Todd Beaupré (YouTube), 2024, via secondary reports'),
  Rule(CupertinoIcons.clock, 'وقت النشر ما يغيّر الأداء البعيد',
      'يوتيوب يكول وقت النشر مو معروف إنه يأثر على أداء الفيديو على المدى البعيد، والجودة الثابتة أهم من كثرة الرفع.',
      Source.official, 'YouTube Help / Rachel Alves (2021)'),
  Rule(CupertinoIcons.flame_fill, 'زر Hype يعطي القنوات الصغيرة 150 ضعف',
      'للقنوات 500–500 ألف مشترك بالبرنامج: كل Hype لقناة 500 مشترك يعطي 7500 نقطة، ولقناة 500 ألف يعطي 50 بس. للفيديو الطويل بأول 7 أيام.',
      Source.official, 'support.google.com/youtube/answer/15334500'),
  Rule(CupertinoIcons.hand_draw, 'الشورتس: "شاف ولا سحب"',
      'ستوديو يقيس شكد من الناس بقوا يتفرجون على الشورت بدل ما يسحبون. ومن 2025 المشاهدة تنحسب من أول تشغيل، بس الربح يعتمد على المشاهدات الفعلية.',
      Source.official, 'Studio metric + TechCrunch, Mar 2025'),
  Rule(CupertinoIcons.repeat, 'المشاهد المنتظم يجي من الثبات',
      'يوتيوب ينصح: نفس المواضيع ونفس الشكل حتى يرجعون الناس. والمنتظمين عادةً أقل من 1% بالقنوات الجديدة، فلا تخاف من الرقم.',
      Source.official, 'support.google.com/youtube/answer/13615784'),
  Rule(CupertinoIcons.exclamationmark_shield_fill, 'قصص مكررة بالذكاء الاصطناعي = بدون ربح',
      'يوتيوب ذكر بالاسم: قنوات قصص مسرودة الفرق بيناتها سطحي، وعروض صور بنفس السرد. الذكاء الاصطناعي مسموح، بس لازم كل فيديو يضيف شي حقيقي.',
      Source.official, 'Inauthentic content policy, Jul 2025 / Jul 2026'),
  Rule(CupertinoIcons.eye_slash, 'غير مدرج ثم علني ما يضر، والانتظار ما يفيد',
      'يوتيوب يتعلم بس من تصرف الناس بعد ما يصير الفيديو علني. فتنزيله غير مدرج أول ما يأثر، والانتظار 24–48 ساعة قبل النشر ما يعطي أي فايدة.',
      Source.official, 'support.google.com/youtube/answer/141805 + Rene Ritchie'),
  Rule(CupertinoIcons.tag, 'التاكات دورها قليل جداً',
      'يوتيوب نفسه يكول: العنوان والصورة والوصف أهم. التاكات تفيد بس إذا الكلمة الناس تغلط بكتابتها. والكلمة لازم تكون بالعنوان حتى يطلع الفيديو بالبحث.',
      Source.official, 'support.google.com/youtube/answer/146402'),
  Rule(CupertinoIcons.search_circle, 'فجوات المحتوى: بحث بلا فيديوهات زينة',
      'بستوديو ← البحث، تكدر تفلتر "فجوات المحتوى": أشياء الناس تدور عليها وما تلكى نتايج زينة. هاي أسهل باب لقناة جديدة.',
      Source.official, 'support.google.com/youtube/answer/11962757'),
  Rule(CupertinoIcons.link_circle, 'اربط كل شورت بفيديو طويل',
      'بخيار "فيديو مرتبط" بالشورت توجّه الناس للفيديو الطويل اللي بيه إعلانات وساعات. وأول 5–10 ثواني من الطويل لازم تكمّل وعد الشورت.',
      Source.official, 'support.google.com/youtube/answer/14075157 + YouTube traffic guide'),
  Rule(CupertinoIcons.square_stack_3d_up, 'تجربة أشكال جديدة ما تلخبط الخوارزمية',
      'يوتيوب يكول تجربة الشورتس والطويل والبث ما تخربط القناة ولا تضر أداءها العام.',
      Source.official, 'support.google.com/youtube/answer/16559651'),
  Rule(CupertinoIcons.pencil_circle, 'غيّر العنوان والصورة بس بهالحالة',
      'لا تغيّر الشي اللي شغال. التغيير يفيد بس إذا نسبة النقر واطية والظهور أقل من المعتاد مالك.',
      Source.official, 'support.google.com/youtube/answer/16559651'),
  Rule(CupertinoIcons.calendar_badge_plus, 'شروط الربح تتضاعف من 1 شباط 2027',
      'المتقدمين الجدد بعدها يحتاجون 1000 مشترك و8000 ساعة، أو 20 مليون مشاهدة شورتس. اللي يدخل البرنامج قبلها ما يتأثر.',
      Source.official, 'Reported Aug 2026 (TechTimes, others) — confirm in Studio'),
  Rule(CupertinoIcons.timer, 'أول 5 ثواني هي البوابة',
      'يوتيوب يرسل تبليغ خاص لمن المشاهد يوصل الثانية 5. اللي يطلع قبلها، نقرته تنحسب كأنها فاشلة.',
      Source.liveInspection, 'atrUrl elapsedMediaTimeSeconds=5'),
  Rule(CupertinoIcons.scope, 'أول 30 ثانية تحت المجهر',
      'يبلّغ عن المشاهد بالثانية 10 و20 و30، وبعدها مرة كل 40 ثانية. البداية تنقاس أدق بأربع مرات من الباقي.',
      Source.liveInspection, 'videostatsScheduledFlushWalltimeSeconds=[10,20,30]'),
  Rule(CupertinoIcons.eye, 'الظهور ينحسب بس لمن الصورة تبين',
      'كل صورة مصغرة بيها علامة تبليغ تشتغل لمن تطلع على الشاشة. نسبة النقر تنحسب على اللي شافوها فعلاً.',
      Source.liveInspection, 'loggingDirectives.visibility'),
  Rule(CupertinoIcons.headphones, 'يعرف إذا إنت حاضر فعلاً',
      'يبلّغ هل الصفحة قدامك لو مخفية، وشكد صار لك من آخر حركة، وهل الصوت مكتوم.',
      Source.liveInspection, 'vis / lact / muted'),
  Rule(CupertinoIcons.shuffle, 'كل مشاهد داخل بأكثر من 130 تجربة',
      'يوتيوب يجرّب نسخ مختلفة من الخوارزمية على كل شخص بنفس الوقت. هذا جزء من سبب العشوائية.',
      Source.liveInspection, 'fexp'),
  Rule(CupertinoIcons.hourglass, 'الهدف: وقت المشاهدة لكل ظهور',
      'النموذج يتنبأ شكد راح يتفرج الشخص إذا شاف الصورة. العنوان الخادع يجيب نقرة ويخسّر.',
      Source.paper, 'Covington et al. 2016'),
  Rule(CupertinoIcons.hand_thumbsup, 'الرضا مو بس المشاهدة',
      'يوتيوب يسأل الناس "هل كان وقتاً مفيداً؟"، ويدرّب نموذج يتنبأ بالجواب لكل فيديو.',
      Source.paper, 'Zhao et al. 2019 / YouTube blog 2021'),
  Rule(CupertinoIcons.list_number, 'مكان الفيديو بالصفحة ينحسب',
      'النقرة على فيديو بالمركز العاشر أقوى من نقرة على المركز الأول، لأن الخوارزمية تصحح انحياز المكان.',
      Source.paper, 'Zhao et al. 2019'),
  Rule(CupertinoIcons.bolt_horizontal_fill, 'خط خاص للفيديوهات الجديدة',
      'أبحاث Google تشرح نظام منفصل للمحتوى الجديد: نموذج يوسّع الوصول، ونموذج ثاني يتحدث تقريباً لحظياً من ردة فعل أول المشاهدين. يعني أول ساعات تغيّر مباشرة منو يشوف الفيديو.',
      Source.paper, 'Wang et al., KDD 2023 — Fresh Content Needs More Attention'),
  Rule(CupertinoIcons.arrow_branch, 'الاستكشاف استثمار حتى لو يخسر يوم',
      'Google تقيس قيمة عرض المحتوى المجهول على المدى البعيد، وتقبل خسارة تفاعل قصيرة حتى تكبر مكتبة المحتوى. لهذا الفيديو الجديد ياخذ فرصة حتى بدون تاريخ.',
      Source.paper, 'Su, Chen et al., WSDM 2024 (short-video platform)'),
  Rule(CupertinoIcons.hand_thumbsdown_fill, 'الديسلايك و"غير مهتم" يعلّمون النظام',
      'نماذج Google تتدرب على "لا تقترح هذا" من الرفض الصريح، والأثر يوصل لتقليل عرض نفس القناة لهذا الشخص. فالعنوان الخادع يخسّرك ناس للأبد.',
      Source.paper, 'Wang et al., RecSys 2023 — Learning from Negative Feedback'),
  Rule(CupertinoIcons.wand_stars, 'Gemini يفهم فيديوك من محتواه',
      'يوتيوب صار يمثّل كل فيديو برموز مأخوذة من محتواه نفسه (Semantic IDs)، ونموذج مبني على Gemini يولّد الاقتراحات منها. فالفيديو الجديد ينقترح من أول يوم إذا يشبه بمحتواه فيديوهات ناجحة عند هذا المشاهد.',
      Source.paper, 'Singh et al. 2023; PLUM, Google/YouTube 2025'),
  Rule(CupertinoIcons.scope, 'خلي قناتك موضوع واحد واضح',
      'لأن النظام يفهم المحتوى نفسه ويجمع الفيديوهات المتشابهة، القناة اللي تخلط مواضيع تصعّب على يوتيوب يلكالها جمهور. موضوع واحد = جمهور واضح.',
      Source.paper, 'inference from Semantic IDs + two-tower retrieval'),
  Rule(CupertinoIcons.sidebar_left, 'باب الوصول: نص الاقتراحات فيديوهات جديدة',
      'فحصنا قائمة اقتراحات 10 فيديوهات كبيرة (باب وصولك للجمهور). الطريف: 54–59% من الاقتراحات عمرها أقل من شهر! يعني الجدّة مو عيب، هي ميزة — يوتيوب يدفع الفيديو الطازة بقوة.',
      Source.liveInspection, 'watch-next sidebar, 197 suggestions, fresh<30d'),
  Rule(CupertinoIcons.arrow_turn_up_right, 'التصق بفيديو كبير شغّال بنفس موضوعك',
      '35–45% من الاقتراحات كانت بنفس موضوع الفيديو الكبير بالضبط. وصولك يجي من إنك تقعد جنب فيديو كبير نشط على نفس الموضوع الضيق. موضوع عايم = ماكو جار تلتصق بيه = ماكو وصول.',
      Source.liveInspection, 'watch-next topic adjacency 35–45%'),
  Rule(CupertinoIcons.exclamationmark_triangle_fill, 'باب القنوات الصغيرة ضيق بس موجود',
      'بس 7–10% من الاقتراحات فيديوهات تحت 10 آلاف مشاهدة، والباقي كبار (30–54% فوق مليون). يعني تتنافس على باب ضيق — لازم فيديوك يمسك البذرة من أول عرض حتى يوسّعله يوتيوب، ماكو مجال للضعيف.',
      Source.liveInspection, 'watch-next: <10k views = 7–10% of slots'),
  Rule(CupertinoIcons.compass, 'يوتيوب يجرّب الجديد عمداً',
      'جزء من الظهور محجوز لمحتوى ما مجرّب، ويوتيوب يعتبره استثمار طويل الأمد.',
      Source.paper, 'Chen et al. 2021'),
  Rule(CupertinoIcons.calendar, 'أول شهر يحسم كل شي',
      'القنوات اللي كانت بأقوى 20% بالأسبوع 4، ثلثها انفجرت. الأضعف، أقل من 2%.',
      Source.youniverse, 'week-4 views/video vs week-26 subs, ρ=0.57'),
  Rule(CupertinoIcons.rocket, 'الانفجار يصير بسرعة',
      'القنوات الصاروخية وصلت 10 آلاف مشترك بالأسبوع 6، بعد 6 فيديوهات بس.',
      Source.youniverse, 'median of top 10%'),
  Rule(CupertinoIcons.scope, 'القوة بكل فيديو، مو بالكثرة',
      'الصاروخية تنزل 1.4 فيديو بالأسبوع (البطيئة 0.8)، بس كل فيديو يجيب مشاهدات أكثر بـ 63 مرة.',
      Source.youniverse, 'median views per video'),
  Rule(CupertinoIcons.graph_square, 'دفع مستمر، مو ضربة حظ',
      'القنوات الصاروخية مشاهداتها موزعة على كل الفيديوهات. الضربة الوحدة أكثر عند القنوات البطيئة.',
      Source.youniverse, 'best-week share 0.6% vs 2.3%'),
  Rule(CupertinoIcons.time, 'الطول الذهبي لأول الفيديوهات: 10–20 دقيقة',
      'القنوات اللي أول 10 فيديوهات منها طولها 10–20 دقيقة، انفجرت ضعف القنوات اللي فيديوهاتها أقل من 3 دقايق (15% ضد 7.6%).',
      Source.youniverse, 'first 10 uploads, median length bins'),
  Rule(CupertinoIcons.calendar_badge_minus, 'لا تنقطع أكثر من أسبوعين',
      'القنوات اللي تنقطع أكثر من 14 يوم بين أول فيديوهاتها، فرصتها تنزل للنص تقريباً (6% ضد 11%).',
      Source.youniverse, 'median gap between first uploads'),
  Rule(CupertinoIcons.scope, 'الرقم السحري: 22 ألف مشاهدة لكل فيديو بأول شهر',
      'القنوات اللي كل فيديو منها جاب 22 ألف مشاهدة أو أكثر بأول شهر، فرصتها تنفجر 7 أضعاف غيرها (32% ضد 5%). الصاروخية بالمعدل تجيب 91 ألف لكل فيديو، وغيرها 3 آلاف بس.',
      Source.youniverse, 'best separating threshold, views/video week 4'),
  Rule(CupertinoIcons.hand_thumbsup_fill, 'مو مشكلة تحويل، مشكلة مشاهدات',
      'نسبة تحويل المشاهد لمشترك متقاربة بين الناجح والفاشل (34 ضد 29 لكل ألف، فرق ×1.2 بس). يعني لا تضيع وقتك بـ "اشترك"، ضيّعه بجذب مشاهدات أكثر لكل فيديو — هذا اللي يفرق 7 أضعاف.',
      Source.youniverse, 'conversion vs views separation power'),
  Rule(CupertinoIcons.person_2_fill, 'المشتركين لوحة نتيجة، مو محرّك',
      'اختبرنا: هل المشتركين يدفعون المشاهدات الجاية؟ معرفة مشاهداتك المبكرة تتنبأ بالمشاهدات الجاية (R²=0.42)، ومعرفة عدد مشتركينك تضيف فوكها +0.005 بس — صفر تقريباً. وأغرب: القنوات اللي حوّلت مشتركين أكثر لكل مشاهدة نمت أقل (×0.65) بنفس المستوى! يعني نموك الكبير يجي من ناس مو مشتركين عبر الاقتراحات، مو من قاعدتك الوفية. لا تطارد زر الاشتراك.',
      Source.youniverse, 'subs add +0.005 R² over views; high conversion → ×0.65 later growth'),
  Rule(CupertinoIcons.textformat, 'العنوان الكلك-بيتي وحده ما يصنع انفجار',
      'جرّبنا نتنبأ بالانفجار من نص عناوين أول 10 فيديوهات بس (طول، أرقام، أقواس، كلمات فضول/إثارة): الدقة 0.575 — بالكاد فوق الصدفة. بل الصاروخية عناوينها فيها أرقام وأقواس وكلمات إثارة أقل شوي من غيرها. العنوان لازم يكون واضح وصادق، بس هو مو السبب — المشاهدات لكل فيديو هي اللي تفرق.',
      Source.youniverse, 'title-only model AUC 0.575, 12,107 channels'),
  Rule(CupertinoIcons.forward_end_fill, 'الفيديو الكاسر نادراً يكون الأول — استمر',
      'فحصنا تسلسل فيديوهات 12 ألف قناة: بس 13% انفجرت من فيديوها الأول (ونفس الرقم للقنوات الميتة). الفيديو اللي كسر الحاجز وسيطه السادس، و44% من الصاروخية انكسرت بالفيديو 8–15. يعني الانفجار يجي بالاستمرار والتجربة، مو من الإطلاق. اللي يوقف بعد 3 فيديوهات يخسر قبل دوره.',
      Source.youniverse, 'breakout upload index, median 6, 44% at #8-15'),
  Rule(CupertinoIcons.gauge_badge_plus, 'الوزن العملاق: المشاهدات لكل فيديو',
      'بنينا نموذج دقته 0.936 يتنبأ بالقناة الصاروخية. عامل واحد يسوي 81% منه: المشاهدات لكل فيديو (لحاله دقته 0.853). كل العوامل الثانية سوا ما تقارب هذا. فإذا تركّز على شي واحد، خلي كل فيديو يجيب أكبر عدد مشاهدات ممكن — هذا الميزان الثقيل الحقيقي.',
      Source.youniverse, 'full model AUC 0.936, views/video = 81%'),
  Rule(CupertinoIcons.timer_fill, 'النشر المتكرر ينفع بس مع فيديوهات قوية',
      'إيقاع النشر لحاله شبه ما يتنبأ بشي (دقة 0.543، قريب الحظ). بس داخل النموذج الكامل طلع ثاني أثقل وزن (15%)! السبب: التكرار يضاعف بس لمن كل فيديو قوي. يعني لا تنشر فيديوهات ضعيفة بكثرة — بس أول ما تلكه الصيغة الشغالة، زيد النشر حتى تكبّر الأثر.',
      Source.youniverse, 'uploads/week: 0.543 alone, 15% in full model'),
  Rule(CupertinoIcons.square_grid_2x2_fill, 'المجال يميّل حظك شوية، مو هو اللي يفجّر',
      'نسبة الانفجار تفرق حسب المجال: كوميديا 17%، ترفيه وتعليم 12-13%، مقابل سفر وسيارات وعلوم 4-6% (أحسن نيش ×4 أسوأ نيش). بس لمن نثبّت جودة الفيديو، وزن المجال يطيح لـ 1% بس. يعني المجال يعطيك ميلان بسيط، والفرق الحقيقي بجودة فيديوك مو باسم النيش.',
      Source.youniverse, 'category base rate ×4.1; niche weight 0.8% once quality held'),
  Rule(CupertinoIcons.hourglass_bottomhalf_fill, 'مصير القناة ما ينحسم بأول أسبوع',
      'درّبنا نموذج يتنبأ بالقناة الصاروخية: بأول أسبوع التنبؤ شبه حظ (0.56)، وبالأسبوع 4 يصير 0.72، وما يصير قوي إلا بالأسبوع 8–12. يعني يوتيوب يقرر على مدى شهرين–ثلاثة، مو من فيديو واحد. لا تيأس بدري.',
      Source.youniverse, 'rocket-prediction AUC by week cutoff'),
  Rule(CupertinoIcons.graph_circle, 'النمو التدريجي يغلب الانفجار الفوري',
      'القنوات اللي انفجرت بأول أسبوعين وبعدها ثبتت، أقل نسبة نجاح (5%) وأقل نمو. القنوات اللي تبني تدريجي على أشهر نمت 10–40 ضعف ونجاحها أعلى. الثبات والاستمرار يغلبون الضربة الوحدة.',
      Source.youniverse, 'first-16-week trajectory clusters'),
  Rule(CupertinoIcons.speedometer, 'مو سرعة النمو — المستوى هو اللي يفرق',
      'قسنا نسبة تضاعف المشاهدات أسبوع بعد أسبوع: الصاروخية ×1.21 بالأسبوع، وغيرها ×1.21 بالضبط — متطابقة! يعني الاثنين ينمون بنفس السرعة. الفرق مو بكم تتسارع، بل بالمستوى اللي يبدأ منه كل فيديو (المشاهدات لكل فيديو). لا تطارد "النمو الصاروخي السريع"، طارد مستوى أعلى لكل فيديو.',
      Source.youniverse, 'weekly view multiple ×1.21 rocket == rest'),
  Rule(CupertinoIcons.arrow_2_circlepath, 'الموجة الثانية حقيقية وللكل — لا تحذف ولا تيأس',
      'قسنا: 63% من القنوات توسّعت مرة ثانية بعد ركود 3 أسابيع أو أكثر (62% صاروخية، 65% غيرها — يعني للجميع). يوتيوب يعيد اختبار الفيديو القديم لمن يلكاله ناس جداد. الحذف يقطع هالفرصة. خلي فيديوهاتك موجودة، ممكن تنبعث بعد شهر.',
      Source.youniverse, 'second-wave re-expansion 63% of channels'),
  Rule(CupertinoIcons.number, 'الانفجار عادةً بالفيديو الخامس',
      'أكثر فيديو جاب مشاهدات بين أول 10 كان بالمعدل الفيديو رقم 5، و38% بس كان من أول 3. لا تيأس من أول فيديو.',
      Source.youniverse, 'breakout index among first 10'),
  Rule(CupertinoIcons.sparkles, 'يوتيوب مهووس بالجديد',
      '40% من الاقتراحات عمرها أقل من أسبوع، و20% أقل من يوم.',
      Source.puppets, '3 personas, Dec 2026'),
  Rule(CupertinoIcons.person_2, 'مقاعد محجوزة للصغار',
      'بين 6% و17% من الاقتراحات فيديوهات تحت 10 آلاف مشاهدة، والنسبة تختلف حسب المجال.',
      Source.puppets, 'sidebar <10k views'),
  Rule(CupertinoIcons.link, 'الاقتراحات مو بالكلمات، بالجمهور',
      'خُمس الفيديوهات المقترحة بس تشارك كلمة وحدة ويه عنوان الفيديو. يعني يوتيوب يربط الفيديوهات حسب منو يتفرج عليها، مو حسب التاكات والكلمات.',
      Source.puppets, 'title word overlap 20–24% (948 sidebar slots)'),
  Rule(CupertinoIcons.arrow_up_to_line, 'الفيديوهات الصغيرة تنحط فوك',
      'الفيديوهات تحت 10 آلاف مشاهدة تطلع بأول 3 اقتراحات ضعف ما تطلع بالمراكز الأخيرة (18% ضد 9%). يوتيوب يجرّب الجديد بمكان يبين، مو تحت.',
      Source.puppets, '2300+ sidebar slots, Dec 2026'),
  Rule(CupertinoIcons.rectangle_stack_person_crop, 'نفس القناة تاخذ خُمس أول 3',
      'تقريباً 18% من أول 3 اقتراحات من نفس قناة الفيديو، والباقي من قنوات ثانية. فأغلب انتشارك يجي من الظهور جنب قنوات غيرك، لازم تشبه جمهورها.',
      Source.puppets, 'same-channel share in top 3'),
  Rule(CupertinoIcons.chart_pie_fill, 'أكو مجالات مفتوحة وأكو محتكرة',
      'بعلوم الجسم والدراما أكثر من 140 قناة تتقاسم الاقتراحات ومحد ياخذ فوك 4% — سوق مفتوح. بالمقابل القصص الإنكليزي وجسم الإنكليزي قناة وحدة تاخذ سُدس الاقتراحات. اختار مجال موزّع.',
      Source.puppets, 'channel concentration (HHI) across 15 niches'),
  Rule(CupertinoIcons.person_crop_circle, 'كل شخص يشوف يوتيوب مختلف',
      'بعد 4 فيديوهات بس، الصفحة الرئيسية صارت مختلفة بين المشاهدين بنسبة 96 إلى 98%.',
      Source.puppets, 'home overlap 2–4%'),
];

/// How open each niche is to small / new channels (from the sock-puppet runs).
class Niche {
  const Niche(this.name, this.smallShare, this.top5Share, this.medianMinutes, {this.english = false});
  final String name;

  /// % of sidebar recommendations with under 10k views.
  final int smallShare;

  /// % of recommendations taken by the 5 biggest channels.
  final int top5Share;
  final int medianMinutes;
  final bool english;

  /// 0..100, higher = easier for a new channel.
  int get openness => (smallShare * 2.5 + (100 - top5Share) * 0.5).clamp(0, 100).round();
}

/// All niches we measured, Dec 2026. Arabic first.
const niches = <Niche>[
  Niche('علوم الجسم', 17, 13, 13),
  Niche('جرائم حقيقية', 22, 36, 34),
  Niche('دراما وقصص', 14, 10, 16),
  Niche('طبخ ووصفات', 9, 21, 7),
  Niche('تقنية', 9, 32, 18),
  Niche('تاريخ وغموض', 6, 28, 33),
  Niche('ربح من الانترنت', 4, 24, 17),
  Niche('كوميديا', 2, 31, 20),
  Niche('أنيميشن', 0, 32, 23),
  Niche('ترفيه (إنكليزي)', 11, 21, 19, english: true),
  Niche('قصص (إنكليزي)', 14, 35, 50, english: true),
  Niche('علوم (إنكليزي)', 10, 26, 16, english: true),
  Niche('تاريخ (إنكليزي)', 8, 24, 53, english: true),
  Niche('تعليم كوميدي (إنكليزي)', 8, 31, 21, english: true),
  Niche('جسم (إنكليزي)', 8, 49, 23, english: true),
];
