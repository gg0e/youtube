import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data/brain.dart';
import '../services/video_ai.dart';
import '../services/youtube_api.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final key = TextEditingController(), gemini = TextEditingController(), model = TextEditingController();
  bool saved = false, geminiSaved = false;

  @override
  void initState() {
    super.initState();
    () async {
      final k = await YouTubeApi.savedKey();
      final g = await VideoAi.savedKey();
      final m = await VideoAi.model();
      if (mounted) {
        setState(() {
          key.text = k ?? '';
          gemini.text = g ?? '';
          model.text = m == VideoAi.defaultModel ? '' : m;
        });
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'الإعدادات',
      showSettings: false,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const LabLogo(size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('مختبر', style: font(20, weight: FontWeight.w700, color: p.text)),
                    Text('أسرار خوارزمية يوتيوب • ${rules.length} سر', style: font(13, color: p.secondary)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        if (builtInYouTubeKey.isEmpty)
        SliverToBoxAdapter(
          child: Section(
            header: 'مفتاح YouTube API',
            footer: 'مجاني من Google. الرادار والمقارنة يحتاجوه. ينحفظ على تلفونك بس.',
            children: [
              InputRow(controller: key, placeholder: 'الصق المفتاح هنا', icon: CupertinoIcons.lock_fill, obscure: true),
              Tile(
                leading: const IconBadge(CupertinoIcons.checkmark_alt, Brand.green),
                title: saved ? 'انحفظ' : 'احفظ المفتاح',
                onTap: () async {
                  await YouTubeApi.saveKey(key.text);
                  setState(() => saved = true);
                },
              ),
              Tile(
                leading: const IconBadge(CupertinoIcons.question, Brand.blue),
                title: 'شلون أجيب المفتاح؟',
                onTap: () => launchUrl(Uri.parse('https://console.cloud.google.com/apis/library/youtube.googleapis.com'),
                    mode: LaunchMode.externalApplication),
              ),
            ],
          ),
        ),
        if (builtInGeminiKey.isEmpty)
        SliverToBoxAdapter(
          child: Section(
            header: 'مفتاح Gemini (لفحص الفيديو)',
            footer: 'مجاني من Google AI Studio. الفيديو يروح لـ Google بس لمن تضغط "افحص الفيديو"، وينحذف بعدها.',
            children: [
              InputRow(controller: gemini, placeholder: 'الصق مفتاح Gemini', icon: CupertinoIcons.sparkles, obscure: true),
              InputRow(controller: model, placeholder: 'الموديل (${VideoAi.defaultModel})', icon: CupertinoIcons.cube),
              Tile(
                leading: const IconBadge(CupertinoIcons.checkmark_alt, Brand.green),
                title: geminiSaved ? 'انحفظ' : 'احفظ',
                onTap: () async {
                  await VideoAi.saveKey(gemini.text);
                  await VideoAi.saveModel(model.text);
                  setState(() => geminiSaved = true);
                },
              ),
              Tile(
                leading: const IconBadge(CupertinoIcons.question, Brand.blue),
                title: 'شلون أجيب مفتاح Gemini؟',
                onTap: () => launchUrl(Uri.parse('https://aistudio.google.com/apikey'), mode: LaunchMode.externalApplication),
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(
          child: Section(header: 'حول التطبيق', children: [
            Tile(leading: IconBadge(CupertinoIcons.info, Brand.gray), title: 'الإصدار', trailing: Text('1.0')),
          ]),
        ),
      ],
    );
  }
}
