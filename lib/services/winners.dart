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

/// A guide to make your channel succeed like a specific successful channel.
class Playbook {
  Playbook(this.channelTitle, this.formula, this.why, this.steps, this.firstVideos);
  final String channelTitle, formula;
  final List<String> why, steps, firstVideos;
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

  /// Study a whole successful channel and produce a guide to replicate it.
  Future<Playbook> channelPlaybook({required String channelInput, required String audience}) async {
    final rep = await _yt.channelReport(channelInput, max: 30);
    final key = await VideoAi.savedKey();
    if (key == null || key.isEmpty) throw Exception('حط مفتاح Gemini من الإعدادات حتى أطلّع الدليل.');
    final model = await VideoAi.model();
    final ar = audience != 'en';
    final lang = ar ? 'simple Iraqi Arabic' : 'English';
    final c = rep.channel;
    final top = [...rep.videos]..sort((a, b) => b.views.compareTo(a.views));
    final examples = [for (final v in top.take(12)) '- "${v.title}" | ${fmt(v.views)} views | ${fmtDuration(v.durationSec)}'].join('\n');
    final prompt = '''
Study this successful YouTube channel and write a guide for a NEW creator to build a channel that wins the same way.
Channel: "${c.title}" — ${fmt(c.subs)} subscribers, ${c.videoCount} videos, ${c.ageDays} days old, ~${fmt(c.viewsPerVideo)} views per video.
Its top videos:
$examples

From these, infer the repeatable formula (topic, angle, length, framing). Then give a concrete replication guide grounded in these measured rules: reach comes from one tight topic adjacent to active big videos; freshness helps; the mega-weight is watch time per video; honesty beats clickbait; 10–20 min; the breakout video is usually the 6th+, so plan a repeatable series and keep posting.

Reply ONLY with JSON, every field in $lang (titles may stay in the channel's language):
{
 "formula": "the repeatable formula behind this channel, 1-2 lines",
 "why": ["why this channel succeeds — concrete reasons", "..."],
 "steps": ["step-by-step guide to build a channel like it", "..."],
 "first_videos": ["a concrete first video idea + its hook", "..."]
}''';
    final r = await http.post(
      Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$key'),
      headers: {...VideoAi.iosHeader, 'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.7},
      }),
    );
    final body = jsonDecode(r.body);
    if (r.statusCode != 200) throw Exception(VideoAi.errorText(body, r.statusCode));
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    final j = jsonDecode(text) as Map<String, dynamic>;
    return Playbook(
      c.title,
      '${j['formula'] ?? ''}',
      [for (final x in (j['why'] as List? ?? [])) '$x'],
      [for (final x in (j['steps'] as List? ?? [])) '$x'],
      [for (final x in (j['first_videos'] as List? ?? [])) '$x'],
    );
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
      headers: {...VideoAi.iosHeader, 'Content-Type': 'application/json'},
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
    if (r.statusCode != 200) throw Exception(VideoAi.errorText(body, r.statusCode));
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    final list = (jsonDecode(text)['plans'] as List?) ?? [];
    return [
      for (final c in list)
        ContentPlan('${c['title'] ?? ''}', '${c['modeledOn'] ?? ''}', '${c['hook'] ?? ''}', '${c['length'] ?? ''}',
            '${c['cadence'] ?? ''}', '${c['attach'] ?? ''}', '${c['why'] ?? ''}'),
    ];
  }
}
