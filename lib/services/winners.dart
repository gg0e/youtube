import 'dart:convert';

import 'package:http/http.dart' as http;

import 'scoring.dart';
import 'video_ai.dart';
import 'youtube_api.dart';

/// A real, currently-winning video + why it won (measured against the brain).
class Winner {
  Winner(this.v, this.outlierX, this.why);
  final VideoInfo v;
  final double outlierX; // how many times it beat its own channel's average video
  final List<String> why;
}

/// A content recommendation modeled on the winners, with an action plan.
class ContentPlan {
  ContentPlan(this.title, this.modeledOn, this.hook, this.length, this.cadence, this.attach, this.why);
  final String title, modeledOn, hook, length, cadence, attach, why;
}

/// Mines YouTube for content that is winning RIGHT NOW, reads why it won, then
/// turns the pattern into recommendations + an action plan grounded in the brain.
class WinnerMiner {
  final _yt = YouTubeApi();

  Future<List<Winner>> find({required String niche, required int days, bool ar = true}) async {
    final vids = await _yt.searchVideos(q: niche, days: days, order: 'viewCount', limit: 40, ar: ar, withChannels: true);
    final winners = <Winner>[];
    for (final v in vids) {
      final c = v.channel;
      final base = c?.viewsPerVideo ?? 0;
      final outX = base > 0 ? v.views / base : 0.0;
      final small = (c?.subs ?? 0) < 100000;
      if (outX >= 3 || (small && v.views >= 50000)) {
        winners.add(Winner(v, outX, whyItBlewUp(v)));
      }
    }
    winners.sort((a, b) => b.outlierX.compareTo(a.outlierX));
    if (winners.length < 5) {
      final extra = vids.where((v) => !winners.any((w) => w.v.id == v.id)).toList()..sort((a, b) => b.views.compareTo(a.views));
      for (final v in extra.take(5 - winners.length)) {
        final base = v.channel?.viewsPerVideo ?? 0;
        winners.add(Winner(v, base > 0 ? v.views / base : 0.0, whyItBlewUp(v)));
      }
    }
    return winners.take(12).toList();
  }

  Future<List<ContentPlan>> plan({required String niche, required String audience, required List<Winner> winners}) async {
    final key = await VideoAi.savedKey();
    if (key == null || key.isEmpty) throw Exception('حط مفتاح Gemini من الإعدادات حتى أولّد الاقتراحات والخطة.');
    final model = await VideoAi.model();
    final ar = audience != 'en';
    final lang = ar ? 'Arabic (simple, Iraqi-friendly)' : 'English';
    final examples = [
      for (final w in winners.take(10))
        '- "${w.v.title}" | ${fmt(w.v.views)} views | beat its channel ×${w.outlierX.toStringAsFixed(1)} | '
            '${fmtDuration(w.v.durationSec)} | channel ${fmt(w.v.channel?.subs ?? 0)} subs'
    ].join('\n');
    final prompt = '''
These are REAL videos winning RIGHT NOW in the "$niche" niche (sorted by how much each beat its own channel's average — i.e. the recommender pushed them out to strangers):
$examples

Study the shared PATTERN in these winners (topic angle, framing, length, specificity). Then design content a NEW channel could make to ride the same pattern.

Ground every plan in these MEASURED rules:
- Reach = semantic adjacency: each idea must be ONE tight topic that can sit beside these exact winning videos.
- Freshness is an advantage; the suggested rail is full of <30-day videos.
- The mega-weight is WATCH TIME per video, not clicks or subscribe asks (subscribers are a by-product).
- Honesty beats clickbait (title text barely predicts success); 10–20 min beats short.
- The breakout video is usually the 6th+, so cadence matters, but only with strong videos — so plan a repeatable series.

Give 5 recommendations, best first. Reply ONLY with JSON, all fields in $lang except the title:
{"plans":[{"title":"video/series title","modeledOn":"which winning pattern it copies, one line","hook":"first 5 seconds","length":"target minutes + format","cadence":"how often to post","attach":"the winning video/cluster it will sit beside","why":"why it can win now, one line"}]}''';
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
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.85},
      }),
    );
    final body = jsonDecode(r.body);
    if (r.statusCode != 200) throw Exception(body['error']?['message'] ?? 'خطأ ${r.statusCode}');
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    final list = (jsonDecode(text)['plans'] as List?) ?? [];
    return [
      for (final c in list)
        ContentPlan('${c['title'] ?? ''}', '${c['modeledOn'] ?? ''}', '${c['hook'] ?? ''}', '${c['length'] ?? ''}',
            '${c['cadence'] ?? ''}', '${c['attach'] ?? ''}', '${c['why'] ?? ''}'),
    ];
  }
}
