import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/brain.dart';
import '../services/youtube_api.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final key = TextEditingController();
  bool saved = false;

  @override
  void initState() {
    super.initState();
    YouTubeApi.savedKey().then((k) {
      if (mounted) setState(() => key.text = k ?? '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return LargeTitlePage(
      title: 'الإعدادات',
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
        const SliverToBoxAdapter(
          child: Section(header: 'حول التطبيق', children: [
            Tile(leading: IconBadge(CupertinoIcons.info, Brand.gray), title: 'الإصدار', trailing: Text('1.0')),
          ]),
        ),
      ],
    );
  }
}
