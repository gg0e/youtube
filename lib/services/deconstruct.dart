import 'dart:convert';

import 'package:http/http.dart' as http;

import 'video_ai.dart';

/// A full breakdown of a successful YouTube video, part by part.
class Deconstruction {
  Deconstruction(this.summary, this.formula, this.beats, this.aspects, this.copy, this.verdict);
  final String summary, formula, verdict;
  final List<(String time, String what, String why)> beats;
  final List<(String label, String detail)> aspects;
  final List<String> copy;

  factory Deconstruction.fromJson(Map<String, dynamic> j) {
    const labels = {
      'hook': 'الخطّاف (أول ثواني)',
      'story': 'القصة والبناء',
      'editing': 'المونتاج والإيقاع',
      'shots': 'الزوايا واللقطات',
      'audio': 'الصوت والموسيقى',
      'voice': 'الكلام والتعليق',
      'packaging': 'العنوان والصورة',
      'retention': 'حِيَل الاحتفاظ',
    };
    return Deconstruction(
      '${j['summary'] ?? ''}',
      '${j['formula'] ?? ''}',
      [for (final b in (j['beats'] as List? ?? [])) ('${b['time'] ?? ''}', '${b['what'] ?? ''}', '${b['why'] ?? ''}')],
      [for (final e in labels.entries) if ('${j[e.key] ?? ''}'.isNotEmpty) (e.value, '${j[e.key]}')],
      [for (final c in (j['copy'] as List? ?? [])) '$c'],
      '${j['verdict'] ?? ''}',
    );
  }
}

/// A side-by-side reading of why one video won and the other didn't.
class Comparison {
  Comparison(this.summary, this.reasons, this.loserFixes, this.copy);
  final String summary;
  final List<(String aspect, String detail)> reasons; // what the winner did better
  final List<String> loserFixes; // what the weak one should change
  final List<String> copy; // what to take for your channel

  factory Comparison.fromJson(Map<String, dynamic> j) => Comparison(
        '${j['summary'] ?? ''}',
        [for (final r in (j['reasons'] as List? ?? [])) ('${r['aspect'] ?? ''}', '${r['detail'] ?? ''}')],
        [for (final f in (j['loser_fixes'] as List? ?? [])) '$f'],
        [for (final c in (j['copy'] as List? ?? [])) '$c'],
      );
}

/// Sends a public YouTube URL straight to Gemini (no upload) and asks it to watch
/// the whole clip and break it down from every angle, against the lab's rules.
class Deconstructor {
  /// Watch BOTH videos and explain, aspect by aspect, why A won and B didn't.
  Future<Comparison> compare(String winnerUrl, String loserUrl, {bool ar = true}) async {
    final key = await VideoAi.savedKey();
    if (key == null || key.isEmpty) throw Exception('حط مفتاح Gemini من الإعدادات حتى أقارن الفيديوهات.');
    final model = await VideoAi.model();
    final lang = ar ? 'simple Iraqi Arabic' : 'English';
    final prompt = '''
VIDEO A is the one that SUCCEEDED (got pushed widely). VIDEO B underperformed on a similar topic.
Watch both and explain WHY A won and B didn't — concretely, aspect by aspect: hook/first seconds, story/structure, editing and pacing, shots and angles, audio (music/SFX/mix), narration/script and delivery, title+thumbnail packaging, and retention. Judge by what earns WATCH TIME and holds the first viewers.
Then say what B should FIX, and what to COPY from A for a new channel.
Reply ONLY with JSON, every field in $lang:
{
 "summary": "the core reason A beat B, one line",
 "reasons": [{"aspect":"الخطّاف / المونتاج / ...","detail":"what A did better than B here"}],
 "loser_fixes": ["what B should change", "..."],
 "copy": ["what to copy from A for your channel", "..."]
}''';
    final r = await http.post(
      Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': 'VIDEO A (the winner):'},
              {
                'file_data': {'file_uri': winnerUrl}
              },
              {'text': 'VIDEO B (the weaker one):'},
              {
                'file_data': {'file_uri': loserUrl}
              },
              {'text': prompt},
            ]
          }
        ],
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.4},
      }),
    );
    final body = jsonDecode(r.body);
    if (r.statusCode != 200) {
      final msg = (body['error']?['message'] ?? 'خطأ ${r.statusCode}').toString();
      throw Exception(msg.contains('supported') || msg.contains('URL') || msg.contains('fetch')
          ? 'ما كدر يفتح أحد الرابطين. لازم يكونون فيديوهات يوتيوب علنية.'
          : msg);
    }
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    return Comparison.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  Future<Deconstruction> analyze(String url, {bool ar = true}) async {
    final key = await VideoAi.savedKey();
    if (key == null || key.isEmpty) throw Exception('حط مفتاح Gemini من الإعدادات حتى أفكّك الفيديو.');
    final model = await VideoAi.model();
    final lang = ar ? 'simple Iraqi Arabic' : 'English';
    final prompt = '''
Watch this entire YouTube video and deconstruct it like a film analyst teaching a new creator how to copy what works. Cover every angle: the story/structure, the editing and pacing, shot types and camera angles, the audio (music, sound effects, mix), the narration/script and delivery, and the packaging. Tie each judgement to how YouTube rewards WATCH TIME and holds the first viewers (second-5 ping, concrete promise before 0:30, honest packaging, retention).

Give a beat-by-beat timeline of the key moments (what happens + why it works), then a reading of each aspect, then the replicable formula and concrete things to copy.

Reply ONLY with JSON, every field in $lang (keep timestamps as m:ss):
{
 "summary": "what the video is, one line",
 "formula": "the repeatable pattern behind its success, 1-2 lines",
 "beats": [{"time":"0:00","what":"what happens","why":"why it works / holds attention"}],
 "hook": "how the first 5-15 seconds grab and why",
 "story": "the story arc and structure",
 "editing": "cutting rhythm, pacing, transitions, b-roll",
 "shots": "shot types, angles, framing, text/graphics on screen",
 "audio": "music, sound effects, silence, loudness, ducking",
 "voice": "narration/script style, tone, delivery, wording",
 "packaging": "title + thumbnail and how they set the promise",
 "retention": "specific tricks used to stop viewers leaving",
 "copy": ["concrete thing a new creator should copy", "..."],
 "verdict": "the single biggest lesson, one line"
}''';
    final r = await http.post(
      Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {
                'file_data': {'file_uri': url}
              },
              {'text': prompt},
            ]
          }
        ],
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.4},
      }),
    );
    final body = jsonDecode(r.body);
    if (r.statusCode != 200) {
      final msg = (body['error']?['message'] ?? 'خطأ ${r.statusCode}').toString();
      throw Exception(msg.contains('supported') || msg.contains('URL') || msg.contains('fetch')
          ? 'ما كدر يفتح هذا الرابط. لازم يكون فيديو يوتيوب علني ومو طويل جداً.'
          : msg);
    }
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    return Deconstruction.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}
