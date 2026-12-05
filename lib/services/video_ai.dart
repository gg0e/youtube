import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

/// Sends a video to Google Gemini (the user's own key) and asks it to judge the video
/// against the lab's rules. Returns structured feedback.
class VideoAi {
  static const keyPref = 'gemini_api_key';
  static const modelPref = 'gemini_model';
  static const defaultModel = 'gemini-flash-latest';
  static const _base = 'https://generativelanguage.googleapis.com';

  /// A header that lets iOS-app-restricted keys accept our requests.
  static const iosHeader = {'X-Ios-Bundle-Identifier': iosBundleId};

  /// Lighter models with more free-tier capacity, tried in turn when the main one
  /// is overloaded. First is the default fallback.
  static const fallbackModel = 'gemini-flash-lite-latest';
  static const _fallbackChain = ['gemini-flash-lite-latest', 'gemini-2.5-flash-lite', 'gemini-flash-latest'];

  /// Posts a generateContent request, retrying on transient "overloaded /
  /// UNAVAILABLE / rate-limit" errors and walking a chain of fallback models when
  /// one is busy. Returns the last HTTP response (caller checks statusCode + errorText).
  static Future<http.Response> genContent(String key, Map<String, dynamic> body) async {
    final primary = await model();
    final models = <String>[primary, ..._fallbackChain.where((m) => m != primary)];
    final payload = jsonEncode(body);
    http.Response? last;
    for (final m in models) {
      for (var i = 0; i < 2; i++) {
        last = await http.post(
          Uri.parse('$_base/v1beta/models/$m:generateContent?key=$key'),
          headers: {...iosHeader, 'Content-Type': 'application/json'},
          body: payload,
        );
        if (last.statusCode == 200) return last;
        final b = last.body;
        final transient = last.statusCode == 503 ||
            last.statusCode == 429 ||
            b.contains('UNAVAILABLE') ||
            b.contains('overloaded') ||
            b.contains('high demand') ||
            b.contains('try again') ||
            b.contains('RESOURCE_EXHAUSTED');
        if (!transient) return last; // a real error (bad key, bad request) — surface it
        await Future.delayed(Duration(seconds: 2 * (i + 1))); // 2s, then 4s
      }
    }
    return last!;
  }

  static Future<String?> savedKey() async {
    final k = (await SharedPreferences.getInstance()).getString(keyPref);
    if (k != null && k.isNotEmpty) return k;
    return builtInGeminiKey.isEmpty ? null : builtInGeminiKey;
  }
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

    onStatus?.call('جاري رفع الفيديو…');
    final start = await http.post(
      Uri.parse('$_base/upload/v1beta/files?key=$key'),
      headers: {
        ...iosHeader,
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
      headers: {...iosHeader, 'X-Goog-Upload-Offset': '0', 'X-Goog-Upload-Command': 'upload, finalize'},
      body: bytes,
    );
    if (up.statusCode != 200) throw Exception(_err(up));
    var file = jsonDecode(up.body)['file'] as Map<String, dynamic>;

    onStatus?.call('جاري التفرّج على الفيديو…');
    for (var i = 0; i < 60 && file['state'] == 'PROCESSING'; i++) {
      await Future.delayed(const Duration(seconds: 3));
      final r = await http.get(Uri.parse('$_base/v1beta/${file['name']}?key=$key'), headers: iosHeader);
      file = jsonDecode(r.body) as Map<String, dynamic>;
    }
    if (file['state'] != 'ACTIVE') throw Exception('الفيديو ما اكتمل تجهيزه. جرب مرة ثانية.');

    onStatus?.call('كاعد أحلل…');
    final gen = await VideoAi.genContent(key, {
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
    });
    if (gen.statusCode != 200) throw Exception(_err(gen));
    final text = jsonDecode(gen.body)['candidates'][0]['content']['parts'][0]['text'] as String;
    http.delete(Uri.parse('$_base/v1beta/${file['name']}?key=$key')).ignore();
    return AiReview.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  String _err(http.Response r) {
    try {
      return VideoAi.errorText(jsonDecode(r.body), r.statusCode);
    } catch (_) {
      return 'خطأ ${r.statusCode}';
    }
  }

  /// Pulls Google's message AND the real reason/status out of an error body,
  /// so the user sees e.g. "... [API_KEY_IOS_APP_BLOCKED]" instead of a vague line.
  static String errorText(dynamic body, int code) {
    final e = body is Map ? body['error'] : null;
    final msg = (e is Map ? e['message'] : null)?.toString() ?? 'خطأ $code';
    if (code == 503 || code == 429 || msg.contains('UNAVAILABLE') || msg.contains('overloaded') || msg.contains('high demand') || msg.contains('RESOURCE_EXHAUSTED')) {
      return 'الموديل مزدحم هسه. جرّبنا موديلات احتياطية وما زال مشغول — انتظر دقيقة وجرّب مرة ثانية.';
    }
    String? reason;
    final det = e is Map ? e['details'] : null;
    if (det is List) {
      for (final d in det) {
        if (d is Map && d['reason'] != null) {
          reason = d['reason'].toString();
          break;
        }
      }
    }
    reason ??= (e is Map ? e['status'] : null)?.toString();
    return reason == null ? msg : '$msg [$reason]';
  }

  String _prompt(String title, String niche) => '''
You are a strict YouTube retention analyst. Judge this video for a NEW channel that needs its first
viewers to keep watching. Use THESE measured facts about how YouTube actually works:

SEED (holding the first viewers — the thing that decides everything):
- YouTube sends a special ping at second 5; leaving before it counts as a FAILED click. The first 5 seconds must open on the strongest moment, no slow intro/logo.
- It reports at seconds 10, 20 and 30, then every 40 s: the first 30 seconds are measured 4x more finely, so a clear concrete promise must land before second 30.
- It optimises expected WATCH TIME per impression and satisfaction, not clicks or subscribes.

REACH (how the video reaches people): a new video grows only by sitting beside an already-big, currently-active video on ONE exact narrow topic. So the video must be a tight single topic, not a mixed bag — judge whether it clearly belongs to one active cluster it can attach to.

HONESTY over clickbait (measured): title text alone barely predicts success (model AUC 0.575). Title and thumbnail must MATCH the content — misleading packaging loses watch time and teaches YouTube to stop showing this channel. Do not reward clickbait.

LENGTH: 10–20 minutes of genuinely watchable content explode about twice as often as <3-minute videos; flag padding and dead air that would make viewers leave.

Planned title: "$title". Niche: "$niche".
Reply ONLY with JSON, all text in simple Iraqi Arabic:
{
 "hook_5s": {"score": 0-10, "comment": "..."},
 "promise_30s": {"score": 0-10, "comment": "..."},
 "reach_fit": {"score": 0-10, "comment": "هل الموضوع ضيق وواضح يكدر يلتصق بعنقود كبير نشط؟"},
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
    'reach_fit': 'ملاءمة الوصول (موضوع ضيق)',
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
