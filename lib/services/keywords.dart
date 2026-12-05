import 'dart:convert';

import 'package:http/http.dart' as http;

import 'video_ai.dart';
import 'youtube_api.dart';

/// One keyword/phrase people search, with an optional competition reading.
class Keyword {
  Keyword(this.phrase);
  final String phrase;
  bool checked = false;
  int? score; // 0..100 opportunity (high = open)
  int? medianViews;
  int? smallShare; // % of top results from channels under 100k subs
  int? freshShare; // % of top results under ~4 months old
  String? error;

  String get label => score == null
      ? ''
      : score! >= 60
          ? 'فرصة ذهبية'
          : score! >= 40
              ? 'جيدة'
              : 'مزدحمة';
}

/// Keyword discovery engine.
/// - [suggest]/[discover] use YouTube's real search autocomplete: free, no API key, no quota.
/// - [trending] and [check] use the YouTube Data API (needs the key, spends quota).
class KeywordService {
  final _yt = YouTubeApi();

  /// Real YouTube search autocomplete for a seed — what people actually type.
  Future<List<String>> suggest(String seed, {bool ar = true}) async {
    if (seed.trim().isEmpty) return [];
    final uri = Uri.parse('https://suggestqueries.google.com/complete/search').replace(queryParameters: {
      'client': 'firefox',
      'ds': 'yt',
      'hl': ar ? 'ar' : 'en',
      'q': seed,
    });
    try {
      final r = await http.get(uri);
      if (r.statusCode != 200) return [];
      final data = jsonDecode(utf8.decode(r.bodyBytes));
      final list = (data is List && data.length > 1 && data[1] is List) ? data[1] as List : const [];
      return [for (final x in list) '$x'.trim()];
    } catch (_) {
      return [];
    }
  }

  /// Expand one or more seeds into a deduped list of real searched phrases.
  Future<List<Keyword>> discover(List<String> seeds, {bool ar = true}) async {
    final seen = <String>{};
    final out = <Keyword>[];
    for (final s in seeds) {
      for (final p in await suggest(s, ar: ar)) {
        if (p.isNotEmpty && seen.add(p.toLowerCase())) out.add(Keyword(p));
      }
    }
    return out;
  }

  /// Ask Gemini for channel-specific seed phrases, then nothing else (caller expands them).
  Future<List<String>> aiSeeds({required String niche, required bool ar}) async {
    final key = await VideoAi.savedKey();
    if (key == null || key.isEmpty) throw Exception('حط مفتاح Gemini من الإعدادات حتى أولّد كلمات لقناتك.');
    final model = await VideoAi.model();
    final prompt =
        'Give 10 short YouTube SEARCH seed phrases (2-4 words each) that real people would type to find videos of a "$niche" channel. '
        'Language: ${ar ? 'Arabic' : 'English'}. Prefer tight, specific sub-topics, not one generic word. '
        'Reply ONLY with JSON: {"seeds":["...","..."]}';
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
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.8},
      }),
    );
    final body = jsonDecode(r.body);
    if (r.statusCode != 200) throw Exception(body['error']?['message'] ?? 'خطأ ${r.statusCode}');
    final text = body['candidates'][0]['content']['parts'][0]['text'] as String;
    final seeds = (jsonDecode(text)['seeds'] as List?) ?? [];
    return [for (final s in seeds) '$s'.trim()];
  }

  /// Trending terms in a niche: pull the most-viewed recent videos and rank the
  /// words and 2-word phrases that keep showing up in their titles.
  Future<List<Keyword>> trending({required String niche, required int days, bool ar = true}) async {
    final vids = await _yt.searchVideos(q: niche, days: days, order: 'viewCount', limit: 45, ar: ar);
    final stop = ar ? _stopAr : _stopEn;
    final count = <String, int>{};
    for (final v in vids) {
      final words = v.title
          .toLowerCase()
          .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
          .split(RegExp(r'\s+'))
          .where((w) => w.length > 2 && !stop.contains(w))
          .toList();
      final grams = <String>{...words};
      for (var i = 0; i < words.length - 1; i++) {
        grams.add('${words[i]} ${words[i + 1]}');
      }
      for (final g in grams) {
        count[g] = (count[g] ?? 0) + 1;
      }
    }
    final sorted = count.entries.where((e) => e.value >= 3).toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in sorted.take(25)) Keyword(e.key)];
  }

  /// Read how crowded a keyword is (1 search + videos + channels quota units).
  Future<void> check(Keyword k, {bool ar = true}) async {
    try {
      final vids = await _yt.searchVideos(q: k.phrase, order: 'relevance', limit: 20, ar: ar, withChannels: true);
      if (vids.isEmpty) {
        k.score = 0;
        k.checked = true;
        return;
      }
      final views = [for (final v in vids) v.views]..sort();
      final med = views[views.length ~/ 2];
      final small = vids.where((v) => (v.channel?.subs ?? 1 << 30) < 100000).length / vids.length;
      final fresh = vids.where((v) => v.hoursSince <= 24 * 120).length / vids.length;
      final lowBonus = med < 50000
          ? 30
          : med < 200000
              ? 18
              : med < 1000000
                  ? 8
                  : 0;
      k.medianViews = med;
      k.smallShare = (small * 100).round();
      k.freshShare = (fresh * 100).round();
      k.score = (small * 50 + fresh * 20 + lowBonus).round().clamp(0, 100);
      k.checked = true;
    } catch (e) {
      k.error = e.toString().replaceFirst('ApiError: ', '').replaceFirst('Exception: ', '');
      k.checked = true;
    }
  }

  static const _stopAr = {
    'في', 'من', 'على', 'الى', 'إلى', 'عن', 'مع', 'هذا', 'هذه', 'ماذا', 'كيف', 'لماذا',
    'هل', 'شنو', 'ليش', 'بعد', 'قبل', 'كل', 'يوم', 'اذا', 'إذا', 'التي', 'الذي', 'شلون'
  };
  static const _stopEn = {
    'the', 'and', 'for', 'you', 'your', 'how', 'why', 'what', 'this', 'that', 'with',
    'from', 'top', 'best', 'video', 'youtube', 'shorts', 'full', 'new'
  };
}
