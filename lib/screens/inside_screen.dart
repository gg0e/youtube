import 'package:flutter/cupertino.dart';

import '../theme.dart';

/// "داخل الخوارزمية": the pipeline a video goes through, from published papers,
/// with what the creator controls at every stage.
class InsideScreen extends StatelessWidget {
  const InsideScreen({super.key});

  static const stages = [
    (
      CupertinoIcons.eye_fill,
      Brand.purple,
      'يفهم الفيديو',
      'Gemini يحول صورتك وصوتك وموضوعك لرموز (Semantic IDs) تحط الفيديو جنب الفيديوهات اللي تشبهه.',
      'موضوع واحد واضح، وصورة وعنوان يوضحون المجال من أول نظرة.',
      'Singh 2023 • PLUM 2025',
    ),
    (
      CupertinoIcons.square_stack_3d_down_right_fill,
      Brand.blue,
      'يختار المرشحين',
      'من مليارات الفيديوهات يطلّع مئات لكل شخص: نموذج برجين (مشاهد ↔ فيديو)، وخط خاص للجديد، ونموذج توليدي.',
      'تشبه الفيديوهات اللي جمهورك يتفرج عليها، حتى تدخل قائمة المرشحين عندهم.',
      'Covington 2016 • Yi 2019 • KDD 2023',
    ),
    (
      CupertinoIcons.chart_bar_alt_fill,
      Brand.red,
      'يرتّب',
      'نموذج متعدد المهام يتنبأ: هل ينقر؟ شكد يتفرج؟ هل يرضى (4–5 نجوم)؟ هل يرفض؟ وبعدها يجمعهم بعلامة وحدة.',
      'النقر × شكد يكمّلون. والرضا: لا خداع، وعد واضح، ونهاية تستاهل.',
      'Zhao 2019 • blog.youtube',
    ),
    (
      CupertinoIcons.shuffle,
      Brand.gold,
      'ينوّع ويستكشف',
      'يخلط الصفحة حتى ما تتكرر، ويحجز أماكن لفيديوهات جديدة ما مجربة، وغالباً فوق.',
      'انشر بانتظام حتى تاخذ فرص استكشاف أكثر، وخلي أول 5 ثواني تمسك.',
      'SlateQ 2019 • Chen 2021 • WSDM 2024',
    ),
    (
      CupertinoIcons.arrow_2_circlepath,
      Brand.green,
      'يتعلم من ردة الفعل',
      'تبليغات بالثانية 5 و10 و20 و30، واللايك والديسلايك و"غير مهتم". الخط الخاص بالجديد يتحدث تقريباً لحظياً.',
      'أول ساعات حاسمة: لا تجيب جمهور غريب عن المجال، وراقب الاحتفاظ وصلّح بالفيديو الجاي.',
      'فحص مباشر • RecSys 2023',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'داخل الخوارزمية',
      showSettings: false,
      slivers: [
        const SliverToBoxAdapter(
          child: EmptyNote('رحلة الفيديو من ما تنشره لحد ما يوصل لشاشة شخص، حسب الأبحاث اللي نشرها مهندسين يوتيوب وGoogle.'),
        ),
        SliverList.builder(
          itemCount: stages.length,
          itemBuilder: (c, i) {
            final (icon, color, title, what, you, ref) = stages[i];
            final last = i == stages.length - 1;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(
                    width: 44,
                    child: Column(children: [
                      IconBadge(icon, color, size: 40),
                      if (!last)
                        Expanded(
                          child: Container(
                            width: 3,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color, stages[i + 1].$2]),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${i + 1}. $title', style: font(17, weight: FontWeight.w700, color: p.text)),
                        const SizedBox(height: 4),
                        Text(what, style: font(14, color: p.text.withValues(alpha: 0.85))),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(CupertinoIcons.hand_point_left_fill, size: 15, color: color),
                            const SizedBox(width: 8),
                            Expanded(child: Text('بإيدك: $you', style: font(13.5, weight: FontWeight.w600, color: p.text))),
                          ]),
                        ),
                        const SizedBox(height: 6),
                        Text(ref, textDirection: TextDirection.ltr, style: font(11.5, color: p.secondary)),
                      ]),
                    ),
                  ),
                ]),
              ),
            );
          },
        ),
      ],
    );
  }
}
