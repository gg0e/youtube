import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/brain.dart';
import 'video_ai.dart';

class Idea {
  Idea(this.title, this.hook, this.promise, this.thumbnail, this.why);
  final String title, hook, promise, thumbnail, why;
}

class ChannelIdea {
  ChannelIdea(this.name, this.angle, this.whyOpen, this.attach, this.firstVideo, this.format);
  final String name, angle, whyOpen, attach, firstVideo, format;
}

/// Picks a whole channel concept for the user, reasoning over the lab's measured
/// niche-openness map plus the reach secrets, using the user's own Gemini key.
class ChannelIdeaGenerator {
  Future<List<ChannelIdea>> generate({required String audience, String interests = ''}) async {
    final key = await VideoAi.savedKey();
    if (key == null || key.isEmpty) throw Exception('حط مفتاح Gemini من الإعدادات حتى أولّد أفكار القنوات.');
    final model = await VideoAi.model();
    final english = audience == 'en';
    final lang = english ? 'English' : 'Arabic (simple, Iraqi-friendly)';
    final table = [
      for (final n in niches.where((n) => n.english == english))
        '- ${n.name}: openness ${n.openness}/100 (small-video share ${n.smallShare}%, top-5 channels take ${n.top5Share}%, median ${n.medianMinutes} min)'
    ].join('\n');
    final prompt = '''
Pick whole NEW YouTube CHANNEL concepts for a creator starting from zero, choosing niches that the recommender leaves open to newcomers.
Audience language: $lang. ${interests.isEmpty ? '' : 'Creator interests/strengths: $interests.'}

This lab MEASURED how open each niche is (higher openness = more room for a small channel; a niche where the top-5 channels take a big share is monopolised — avoid it):
$table

Secrets you must build each concept around (measured, not generic):
- REACH = semantic adjacency: a new channel grows by sitting beside an already-big, currently-active video on ONE exact narrow sub-topic. So each concept must be a TIGHT, single-topic channel, never a mixed bag — name the active cluster it will attach to.
- Freshness is an advantage (54–59% of suggested videos are <30 days old): pick topics that are evergreen yet actively watched now.
- The small-channel door is narrow (only 7–10% of suggested slots), so the concept must be built to HOLD the first 100 viewers (retention), not to chase clicks.
- Clickbait is not the lever (title model AUC 0.575). Favour honest, clear, high-retention topics.
- 10–20 minute videos explode about twice as often as <3-minute ones.
- The breakout video is usually the 6th+, so the concept must be one the creator can keep making many videos about.

Give 6 concepts, best (most open + best fit) first. Reply ONLY with JSON:
{"channels":[{"name":"channel concept name","angle":"the one tight topic + format, one line","whyOpen":"why this niche is open for a newcomer, cite the openness","attach":"the big active topic/cluster its videos will sit beside","firstVideo":"a concrete first-video title + its hook in one line","format":"length and style, e.g. 12-min narrated explainer"}]}
Write every field in simple Iraqi Arabic except names/titles which follow the audience language.''';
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
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.9},
      }),
    );
    final body = jsonDecode(r.body);
    if (r.statusCode != 200) throw Exception(VideoAi.errorText(body, r.statusCode));
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    final list = (jsonDecode(text)['channels'] as List?) ?? [];
    return [
      for (final c in list)
        ChannelIdea('${c['name'] ?? ''}', '${c['angle'] ?? ''}', '${c['whyOpen'] ?? ''}', '${c['attach'] ?? ''}', '${c['firstVideo'] ?? ''}', '${c['format'] ?? ''}'),
    ];
  }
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

These rules come from THIS lab measuring real YouTube behaviour (not generic advice). Obey them:

REACH — how a new video reaches people (our live scrape of the suggested rail):
- A new video's first impressions come from sitting BESIDE an already-big, currently-active video on the EXACT SAME narrow topic (semantic adjacency). So every idea must target one tight, specific sub-topic that big channels are getting views on RIGHT NOW — name that anchor in "why".
- Freshness is an advantage, not a handicap: 54–59% of suggested videos are under 30 days old. Tie the idea to an evergreen question that is also being actively watched.
- The small-channel door is narrow (only 7–10% of suggested slots go to <10k-view videos), so the first 100 viewers must stay — engineer the hook for retention, not for a click.

SEED — holding the first viewers:
- First 5 seconds must open on the single strongest moment (YouTube pings at second 5; a click that bounces before 5s counts as failed).
- A clear, concrete promise before second 30 (pings at 10/20/30s).
- Plan the video for 10–20 minutes of watchable content (our data: this length band doubled the explosion rate vs <3-minute videos).

HONESTY beats clickbait (measured):
- Title text alone barely predicts explosions (model AUC 0.575). Clickbait is NOT the lever. Title must be clear and honest, 20–55 chars; curiosity without lying. Do not stuff numbers/brackets/hype.
- Don't optimise for "subscribe" — conversion barely separates winners. Optimise every second for watch-time.

THUMBNAIL: one idea readable in one second; title and thumbnail complete each other (don't repeat the same words).

Give 10 DIFFERENT shots (our data: the breakout video is usually the 6th+, so the channel needs varied attempts, not one perfect launch).
Reply ONLY with JSON:
{"ideas":[{"title":"...","hook":"first 5 seconds, what we see and hear","promise":"what we say before second 30","thumbnail":"what is in the thumbnail","why":"the big active topic/video this sits beside + why it can spread, one line"}]}
Write hook/promise/thumbnail/why in simple Iraqi Arabic. Title in the audience language.''';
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
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.9},
      }),
    );
    final body = jsonDecode(r.body);
    if (r.statusCode != 200) throw Exception(VideoAi.errorText(body, r.statusCode));
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    final ideas = (jsonDecode(text)['ideas'] as List?) ?? [];
    return [
      for (final i in ideas) Idea('${i['title'] ?? ''}', '${i['hook'] ?? ''}', '${i['promise'] ?? ''}', '${i['thumbnail'] ?? ''}', '${i['why'] ?? ''}'),
    ];
  }
}
