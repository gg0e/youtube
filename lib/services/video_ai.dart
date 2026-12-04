import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Sends a video to Google Gemini (the user's own key) and asks it to judge the video
/// against the lab's rules. Returns structured feedback.
class VideoAi {
  static const keyPref = 'gemini_api_key';
  static const modelPref = 'gemini_model';
  static const defaultModel = 'gemini-2.5-flash';
  static const _base = 'https://generativelanguage.googleapis.com';

  static Future<String?> savedKey() async => (await SharedPreferences.getInstance()).getString(keyPref);
  static Future<void> saveKey(String k) async => (await SharedPreferences.getInstance()).setString(keyPref, k.trim());
  static Future<String> model() async =>
      (await SharedPreferences.getInstance()).getString(modelPref)?.trim().isNotEmpty == true
          ? (await SharedPreferences.getInstance()).getString(modelPref)!.trim()
          : defaultModel;
  static Future<void> saveModel(String m) async => (await SharedPreferences.getInstance()).setString(modelPref, m.trim());

  Future<AiReview> review({
    required Uint8List bytes,
    required String mimeType,
    required String title,
    required String niche,
    void Function(String)? onStatus,
  }) async {
    final key = await savedKey();
    if (key == null || key.isEmpty) throw Exception('حط مفتاح Gemini من الإعدادات حتى أفحص الفيديو نفسه.');

    onStatus?.call('كاعد أرفع الفيديو…');
    final start = await http.post(
      Uri.parse('$_base/upload/v1beta/files?key=$key'),
      headers: {
        'X-Goog-Upload-Protocol': 'resumable',
        'X-Goog-Upload-Command': 'start',
        'X-Goog-Upload-Header-Content-Length': '${bytes.length}',
        'X-Goog-Upload-Header-Content-Type': mimeType,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'file': {'display_name': 'lab-check'}
      }),
    );
    final uploadUrl = start.headers['x-goog-upload-url'];
    if (uploadUrl == null) throw Exception(_err(start));

    final up = await http.post(
      Uri.parse(uploadUrl),
      headers: {'X-Goog-Upload-Offset': '0', 'X-Goog-Upload-Command': 'upload, finalize'},
      body: bytes,
    );
    if (up.statusCode != 200) throw Exception(_err(up));
    var file = jsonDecode(up.body)['file'] as Map<String, dynamic>;

    onStatus?.call('Gemini كاعد يتفرج على الفيديو…');
    for (var i = 0; i < 60 && file['state'] == 'PROCESSING'; i++) {
      await Future.delayed(const Duration(seconds: 3));
      final r = await http.get(Uri.parse('$_base/v1beta/${file['name']}?key=$key'));
      file = jsonDecode(r.body) as Map<String, dynamic>;
    }
    if (file['state'] != 'ACTIVE') throw Exception('الفيديو ما اكتمل تجهيزه. جرب مرة ثانية.');

    onStatus?.call('كاعد أحلل…');
    final m = await model();
    final gen = await http.post(
      Uri.parse('$_base/v1beta/models/$m:generateContent?key=$key'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {
                'file_data': {'mime_type': mimeType, 'file_uri': file['uri']}
              },
              {'text': _prompt(title, niche)},
            ]
          }
        ],
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.3},
      }),
    );
    if (gen.statusCode != 200) throw Exception(_err(gen));
    final text = jsonDecode(gen.body)['candidates'][0]['content']['parts'][0]['text'] as String;
    http.delete(Uri.parse('$_base/v1beta/${file['name']}?key=$key')).ignore();
    return AiReview.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  String _err(http.Response r) {
    try {
      return (jsonDecode(r.body)['error']['message'] ?? 'خطأ ${r.statusCode}').toString();
    } catch (_) {
      return 'خطأ ${r.statusCode}';
    }
  }

  String _prompt(String title, String niche) => '''
You are a strict YouTube retention analyst. Judge this video for a NEW channel that needs its first
viewers to keep watching. Facts about YouTube you must use:
- YouTube sends a special ping at second 5; leaving before it counts as a failed click.
- It reports at seconds 10, 20 and 30, then every 40 s: the first 30 seconds are measured most finely.
- The model optimises expected watch time per impression and viewer satisfaction, not clicks.
- Title and thumbnail must match the content; misleading packaging loses watch time.
Planned title: "$title". Niche: "$niche".
Reply ONLY with JSON, all text in simple Iraqi Arabic:
{
 "hook_5s": {"score": 0-10, "comment": "..."},
 "promise_30s": {"score": 0-10, "comment": "..."},
 "pacing": {"score": 0-10, "comment": "..."},
 "audio": {"score": 0-10, "comment": "..."},
 "visuals": {"score": 0-10, "comment": "..."},
 "title_match": {"score": 0-10, "comment": "..."},
 "drop_risks": [{"time": "m:ss", "issue": "...", "fix": "..."}],
 "top_fixes": ["...", "...", "..."],
 "verdict": "ready" | "needs_edits" | "weak"
}''';
}

class AiReview {
  AiReview(this.parts, this.risks, this.fixes, this.verdict);
  final List<(String label, int score, String comment)> parts;
  final List<(String time, String issue, String fix)> risks;
  final List<String> fixes;
  final String verdict;

  int get score => parts.isEmpty ? 0 : (parts.map((p) => p.$2).reduce((a, b) => a + b) * 10 / parts.length).round();

  static const _labels = {
    'hook_5s': 'أول 5 ثواني',
    'promise_30s': 'الوعد بأول 30 ثانية',
    'pacing': 'الإيقاع',
    'audio': 'الصوت',
    'visuals': 'الصورة والمونتاج',
    'title_match': 'تطابق العنوان',
  };

  factory AiReview.fromJson(Map<String, dynamic> j) => AiReview(
        [
          for (final e in _labels.entries)
            if (j[e.key] is Map)
              (e.value, ((j[e.key]['score'] ?? 0) as num).round().clamp(0, 10), '${j[e.key]['comment'] ?? ''}'),
        ],
        [for (final r in (j['drop_risks'] as List? ?? [])) ('${r['time'] ?? ''}', '${r['issue'] ?? ''}', '${r['fix'] ?? ''}')],
        [for (final f in (j['top_fixes'] as List? ?? [])) '$f'],
        '${j['verdict'] ?? ''}',
      );
}
