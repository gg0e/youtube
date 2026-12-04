import 'dart:convert';

import 'package:http/http.dart' as http;

import 'video_ai.dart';

class Idea {
  Idea(this.title, this.hook, this.promise, this.thumbnail, this.why);
  final String title, hook, promise, thumbnail, why;
}

/// Video ideas written against the lab's rules, using the user's own Gemini key.
class IdeaGenerator {
  Future<List<Idea>> generate({required String niche, required String audience, String extra = ''}) async {
    final key = await VideoAi.savedKey();
    if (key == null || key.isEmpty) throw Exception('حط مفتاح Gemini من الإعدادات حتى أولّد الأفكار.');
    final model = await VideoAi.model();
    final lang = audience == 'en' ? 'English' : 'Arabic (simple, Iraqi-friendly fusha for titles)';
    final prompt = '''
You plan the first videos of a NEW YouTube channel that must get pushed by the recommendation system fast.
Niche: "$niche". Audience language: $lang. ${extra.isEmpty ? '' : 'Extra wish: $extra.'}
Rules you must follow (from measured YouTube behaviour):
- One idea per video, curiosity without lying; title 20–55 characters.
- The first 5 seconds must start at the strongest moment (YouTube pings at second 5).
- A clear promise before second 30 (pings at 10, 20, 30 s).
- Thumbnail = one idea readable in one second; title and thumbnail complete each other.
- Prefer evergreen questions people already wonder about; avoid topics dominated by huge channels.
Give 10 ideas. Reply ONLY with JSON:
{"ideas":[{"title":"...","hook":"first 5 seconds, what we see and hear","promise":"what we say before second 30","thumbnail":"what is in the thumbnail","why":"why it can spread, one line"}]}
Write hook/promise/thumbnail/why in simple Iraqi Arabic. Title in the audience language.''';
    final r = await http.post(
      Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.9},
      }),
    );
    final body = jsonDecode(r.body);
    if (r.statusCode != 200) throw Exception(body['error']?['message'] ?? 'خطأ ${r.statusCode}');
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    final ideas = (jsonDecode(text)['ideas'] as List?) ?? [];
    return [
      for (final i in ideas) Idea('${i['title'] ?? ''}', '${i['hook'] ?? ''}', '${i['promise'] ?? ''}', '${i['thumbnail'] ?? ''}', '${i['why'] ?? ''}'),
    ];
  }
}
