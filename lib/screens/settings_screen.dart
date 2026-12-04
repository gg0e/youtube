import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/youtube_api.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final key = TextEditingController();
  String? msg;

  @override
  void initState() {
    super.initState();
    YouTubeApi.savedKey().then((k) => setState(() => key.text = k ?? ''));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Lab.bg1,
      appBar: AppBar(backgroundColor: Colors.transparent, title: Text('⚙️ الإعدادات', style: Lab.title(22))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Glass(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مفتاح YouTube API', style: Lab.title(20)),
            Text('مجاني من Google. الرادار والمقارنة يحتاجوه.', style: Lab.body(14, Lab.muted)),
            const SizedBox(height: 10),
            TextField(controller: key, obscureText: true, decoration: const InputDecoration(labelText: 'الصق المفتاح هنا')),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: () async {
                await YouTubeApi.saveKey(key.text);
                setState(() => msg = 'انحفظ ✅');
              },
              child: Text('احفظ', style: Lab.body(15, Colors.white, FontWeight.w800)),
            ),
            if (msg != null) Text(msg!, style: Lab.body(14, Lab.good)),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => launchUrl(Uri.parse('https://console.cloud.google.com/apis/library/youtube.googleapis.com'),
                  mode: LaunchMode.externalApplication),
              child: Text('شلون أجيب المفتاح؟ ←', style: Lab.body(14, Lab.accent2)),
            ),
          ]),
        ),
      ]),
    );
  }
}
