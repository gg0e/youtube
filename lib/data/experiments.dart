/// Results of the lab's own controlled experiments and imitation models (Dec 2026).
library;

class Experiment {
  const Experiment({
    required this.question,
    required this.method,
    required this.bars,
    required this.unit,
    required this.maxValue,
    required this.finding,
    required this.note,
  });
  final String question, method, unit, finding, note;
  final List<(String, double)> bars;
  final double maxValue;
}

const experiments = <Experiment>[
  Experiment(
    question: 'بعد كم فيديو الرئيسية تمسك اهتمامك؟',
    method: 'متصفح جديد بدون حساب يتفرج 6 فيديوهات عن الجسم، ونقيس بعد كل فيديو شكد من الرئيسية صار عن نفس الموضوع.',
    bars: [('بعد 1', 11), ('بعد 2', 9), ('بعد 3', 13), ('بعد 4', 22), ('بعد 5', 9), ('بعد 6', 18)],
    unit: '%',
    maxValue: 40,
    finding: 'بدون حساب، الرئيسية ما تمسك الموضوع حتى بعد 6 فيديوهات (أعلى شي 22%) وتبقى تتذبذب. يوتيوب يستمر يستكشف. فالمشاهد الجديد يلكاك من البحث والمقترحة أكثر من الرئيسية.',
    note: 'تجربة وحدة بالعربي (والإنكليزي نفس الاتجاه: 13–22%). المشاهد المسجّل دخول ممكن يتعلم أسرع.',
  ),
  Experiment(
    question: 'هل 4 ثواني مشاهدة تنحسب مثل 90 ثانية؟',
    method: 'متصفحين جداد يتفرجون نفس 3 فيديوهات: واحد 4 ثواني لكل فيديو، والثاني 90 ثانية. بعدها نقيس الرئيسية.',
    bars: [('عربي 4ث', 18), ('عربي 90ث', 13), ('إنكليزي 4ث', 11), ('إنكليزي 90ث', 18)],
    unit: '%',
    maxValue: 40,
    finding: 'ما طلع فرق ثابت: مرة الـ 4 ثواني أثّرت أكثر ومرة الـ 90. يعني بالجلسات بدون حساب، النقرة نفسها تحرّك الاقتراحات تقريباً مثل المشاهدة الطويلة. هذا يفسّر ليش يوتيوب يقيس الثانية 5 لحالها حتى يفرز النقرات الفاشلة.',
    note: 'عينة صغيرة، تحتاج تكرار حتى نتأكد.',
  ),
  Experiment(
    question: 'البحث يرتّب حسب المشاهدات؟',
    method: 'أول 20 نتيجة لـ 10 كلمات (5 عربي و5 إنكليزي: جسم الإنسان، قصة، وصفات، الذكاء الاصطناعي، الحرب، النوم، الجرائم، الطبخ، مصر القديمة). نقيس علاقة الترتيب بالمشاهدات والعمر.',
    bars: [('علاقة بالمشاهدات', 0.10), ('فيديوهات <10 آلاف', 2), ('أقل من شهر', 12)],
    unit: '',
    maxValue: 30,
    finding: 'الترتيب ما يتبع المشاهدات أبداً (العلاقة 0.10 بس من 1، ونص الكلمات طلعت سالبة). يعني فيديو مشاهداته أقل يطلع فوك إذا كان أنسب للكلمة. يوتيوب يرتّب البحث حسب الملاءمة والرضا، مو الأرقام. والفيديوهات الصغيرة نادرة جداً (2%).',
    note: 'العلاقة رقم من -1 لـ 1 (0 يعني ماكو علاقة). النسب بالمية. 10 كلمات، عربي وإنكليزي.',
  ),
];

/// Concrete month-1 targets that separate rockets, and per-niche conversion. (targets.py)
class Target {
  const Target(this.name, this.rocketValue, this.restValue, this.lift, this.line, this.unit);
  final String name, unit;
  final double rocketValue, restValue, lift;
  final double line;
}

const targets = <Target>[
  Target('مشاهدات لكل فيديو (أول شهر)', 90922, 3056, 7.0, 22000, 'مشاهدة'),
  Target('تحويل: مشتركين لكل 1000 مشاهدة', 34.3, 29.1, 1.2, 22, 'مشترك'),
];

/// Median subs per 1000 views that rocket channels hit, by category.
const conversionByCategory = <(String, double)>[
  ('People & Blogs', 50.3),
  ('Gaming', 49.5),
  ('Comedy', 47.1),
  ('Science & Tech', 38.1),
  ('Entertainment', 27.8),
  ('Howto & Style', 26.5),
  ('Music', 20.3),
  ('Education', 18.6),
  ('Sports', 14.9),
  ('Film & Animation', 7.3),
];

/// Decision window: how good our rocket prediction is using only data up to each week.
/// Higher = YouTube has effectively "decided" by then. (deep_secrets.py)
const decisionWindow = <(String, double)>[
  ('أسبوع 1', 0.56),
  ('أسبوع 2', 0.62),
  ('أسبوع 3', 0.67),
  ('أسبوع 4', 0.72),
  ('أسبوع 6', 0.80),
  ('أسبوع 8', 0.86),
  ('أسبوع 12', 0.94),
  ('أسبوع 16', 0.97),
];

/// Weights of our imitation models (algo_lab.py). Direction: +1 more helps, -1 more hurts.
class Weight {
  const Weight(this.name, this.weight, this.direction);
  final String name;
  final double weight;
  final int direction;
}

class ImitationModel {
  const ImitationModel(this.title, this.question, this.auc, this.n, this.weights, this.takeaway);
  final String title, question, takeaway;
  final double auc;
  final int n;
  final List<Weight> weights;
}

const imitationModels = <ImitationModel>[
  ImitationModel(
    'إطلاق القناة',
    'شنو يخلي يوتيوب يدفع قناة جديدة لأقوى 10%؟',
    0.866,
    6160,
    [
      Weight('مشتركين لكل فيديو بأول شهر', 64.3, 1),
      Weight('إجمالي مشاهدات أول شهر', 13.4, 1),
      Weight('عدد الفيديوهات بأول شهر', 5.0, 1),
      Weight('لايكات لكل ألف مشاهدة', 3.6, -1),
      Weight('الأيام بين أول الفيديوهات', 3.4, -1),
      Weight('تسارع النمو (أسبوع 4 ÷ 1)', 3.3, 1),
      Weight('نسبة اللايك للديسلايك', 1.9, -1),
      Weight('اعتماد على فيديو واحد', 1.5, -1),
      Weight('طول أول 10 فيديوهات', 1.0, 1),
      Weight('الفئة وساعة النشر', 0.5, 0),
    ],
    'أثقل وزن بفارق هائل (64%): شكد كل فيديو يحوّل المشاهد لمشترك بأول شهر. مو المشاهدات بس، هو هذا المؤشر اللي يفصل الصاروخية عن غيرها. بعده إجمالي المشاهدات، والتسارع (نمو أسبوع 4 أكبر من أسبوع 1). ساعة النشر والمجال تقريباً صفر. دقة عالية وثابتة (0.87 ±0.02 بعد 20 اختبار).',
  ),
  ImitationModel(
    'أول الاقتراحات',
    'شنو يحط الفيديو بأول 3 اقتراحات بدل المراكز 11–20؟',
    0.566,
    1230,
    [
      Weight('مشاهداته أقل من الفيديو الحالي', 18.0, 1),
      Weight('طول الفيديو', 15.6, 1),
      Weight('مشاهدات الفيديو المقترح', 14.2, 1),
      Weight('عمر الفيديو', 13.5, 1),
      Weight('من نفس القناة', 11.3, 1),
      Weight('طول العنوان', 9.4, 1),
      Weight('نسبة الكلمات المشتركة', 5.4, 1),
      Weight('رقم/سؤال بالعنوان', 1.6, -1),
    ],
    'حتى بعد ما أضفنا عوامل العنوان، دقة هذا النموذج بقت واطية (0.57). وهذا بحد ذاته سر: ترتيب الاقتراحات ما ينفسّر بالأشياء الظاهرة (مشاهدات، عمر، عنوان). يعني يعتمد بالدرجة الأولى على تاريخ كل مشاهد — شي ما نشوفه من برّا. الثابت الوحيد: نفس القناة والفيديوهات الأصغر تطلع فوك (استكشاف).',
  ),
];
