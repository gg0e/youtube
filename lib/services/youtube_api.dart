import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

class VideoInfo {
  VideoInfo({
    required this.id,
    required this.title,
    required this.channelId,
    required this.channelTitle,
    required this.publishedAt,
    required this.views,
    required this.likes,
    required this.comments,
    required this.durationSec,
    required this.thumb,
  });

  final String id, title, channelId, channelTitle, thumb;
  final DateTime publishedAt;
  final int views, likes, comments, durationSec;
  ChannelInfo? channel;

  double get hoursSince => DateTime.now().toUtc().difference(publishedAt).inMinutes.clamp(1, 1 << 30) / 60;
  double get viewsPerHour => views / hoursSince;
  double get likeRate => views == 0 ? 0 : likes / views;
  String get url => 'https://youtu.be/$id';
}

class ChannelInfo {
  ChannelInfo(this.id, this.title, this.createdAt, this.subs, this.videoCount, this.totalViews);
  final String id, title;
  final DateTime createdAt;
  final int subs, videoCount, totalViews;
  int get ageDays => DateTime.now().toUtc().difference(createdAt).inDays;
  double get viewsPerVideo => videoCount == 0 ? 0 : totalViews / videoCount;
}

class YouTubeApi {
  static const _base = 'https://www.googleapis.com/youtube/v3';
  static const keyPref = 'yt_api_key';

  static Future<String?> savedKey() async {
    final k = (await SharedPreferences.getInstance()).getString(keyPref);
    if (k != null && k.isNotEmpty) return k;
    return builtInYouTubeKey.isEmpty ? null : builtInYouTubeKey;
  }

  static Future<void> saveKey(String k) async => (await SharedPreferences.getInstance()).setString(keyPref, k.trim());

  Future<Map<String, dynamic>> _get(String path, Map<String, String> q) async {
    final key = await savedKey();
    if (key == null || key.isEmpty) throw ApiError('حط مفتاح YouTube API من الإعدادات ⚙️ أول شي.');
    final uri = Uri.parse('$_base/$path').replace(queryParameters: {...q, 'key': key});
    final r = await http.get(uri, headers: {if (iosBundleId.isNotEmpty) 'X-Ios-Bundle-Identifier': iosBundleId});
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode != 200) {
      final msg = (body['error']?['message'] ?? 'خطأ ${r.statusCode}').toString();
      if (msg.contains('quota')) throw ApiError('خلصت حصة اليوم من YouTube API. ترجع باچر.');
      String? reason;
      final det = body['error']?['details'];
      if (det is List) {
        for (final d in det) {
          if (d is Map && d['reason'] != null) {
            reason = d['reason'].toString();
            break;
          }
        }
      }
      reason ??= body['error']?['status']?.toString();
      throw ApiError(reason == null ? msg : '$msg [$reason]');
    }
    return body;
  }

  /// Newest channels that blew up: search recent videos, keep those whose channel is young.
  Future<List<VideoInfo>> radar({
    required String query,
    required int days,
    required int channelMaxAgeDays,
    required int limit,
    String region = '',
  }) async {
    final after = DateTime.now().toUtc().subtract(Duration(days: days)).toIso8601String();
    final ids = <String>[];
    String? page;
    for (var i = 0; i < 2; i++) {
      final s = await _get('search', {
        'part': 'id',
        'type': 'video',
        'q': query,
        'order': 'viewCount',
        'publishedAfter': after,
        'maxResults': '50',
        'relevanceLanguage': 'ar',
        if (region.isNotEmpty) 'regionCode': region,
        'pageToken': ?page,
      });
      ids.addAll((s['items'] as List).map((e) => e['id']['videoId'] as String));
      page = s['nextPageToken'] as String?;
      if (page == null) break;
    }
    final videos = await videosByIds(ids);
    await _attachChannels(videos);
    final young = videos.where((v) => v.channel != null && v.channel!.ageDays <= channelMaxAgeDays).toList()
      ..sort((a, b) => b.views.compareTo(a.views));
    final seen = <String>{};
    return young.where((v) => seen.add(v.channelId)).take(limit).toList();
  }

  /// Plain video search. [days] > 0 limits to recently published; [withChannels]
  /// also attaches channel stats (one extra quota unit per 50 channels).
  Future<List<VideoInfo>> searchVideos({
    required String q,
    int days = 0,
    String order = 'relevance',
    int limit = 25,
    bool ar = true,
    bool withChannels = false,
  }) async {
    final params = {
      'part': 'id',
      'type': 'video',
      'q': q,
      'order': order,
      'maxResults': '${limit.clamp(1, 50)}',
      'relevanceLanguage': ar ? 'ar' : 'en',
      if (days > 0) 'publishedAfter': DateTime.now().toUtc().subtract(Duration(days: days)).toIso8601String(),
    };
    final s = await _get('search', params);
    final ids = (s['items'] as List).map((e) => e['id']?['videoId'] as String?).whereType<String>().toList();
    if (ids.isEmpty) return [];
    final vids = await videosByIds(ids);
    if (withChannels) await _attachChannels(vids);
    return vids;
  }

  Future<List<VideoInfo>> videosByIds(List<String> ids) async {
    final out = <VideoInfo>[];
    for (var i = 0; i < ids.length; i += 50) {
      final chunk = ids.sublist(i, i + 50 > ids.length ? ids.length : i + 50);
      if (chunk.isEmpty) continue;
      final r = await _get('videos', {'part': 'snippet,statistics,contentDetails', 'id': chunk.join(',')});
      for (final it in r['items'] as List) {
        final sn = it['snippet'], st = it['statistics'] ?? {};
        out.add(VideoInfo(
          id: it['id'],
          title: sn['title'] ?? '',
          channelId: sn['channelId'] ?? '',
          channelTitle: sn['channelTitle'] ?? '',
          publishedAt: DateTime.parse(sn['publishedAt']),
          views: int.tryParse('${st['viewCount'] ?? 0}') ?? 0,
          likes: int.tryParse('${st['likeCount'] ?? 0}') ?? 0,
          comments: int.tryParse('${st['commentCount'] ?? 0}') ?? 0,
          durationSec: parseIsoDuration(it['contentDetails']?['duration'] ?? ''),
          thumb: (sn['thumbnails']?['high'] ?? sn['thumbnails']?['default'])?['url'] ?? '',
        ));
      }
    }
    return out;
  }

  Future<void> _attachChannels(List<VideoInfo> videos) async {
    final ids = videos.map((v) => v.channelId).toSet().toList();
    final map = <String, ChannelInfo>{};
    for (var i = 0; i < ids.length; i += 50) {
      final chunk = ids.sublist(i, i + 50 > ids.length ? ids.length : i + 50);
      final r = await _get('channels', {'part': 'snippet,statistics', 'id': chunk.join(',')});
      for (final it in r['items'] as List) {
        final st = it['statistics'] ?? {};
        map[it['id']] = ChannelInfo(
          it['id'],
          it['snippet']['title'] ?? '',
          DateTime.parse(it['snippet']['publishedAt']),
          int.tryParse('${st['subscriberCount'] ?? 0}') ?? 0,
          int.tryParse('${st['videoCount'] ?? 0}') ?? 0,
          int.tryParse('${st['viewCount'] ?? 0}') ?? 0,
        );
      }
    }
    for (final v in videos) {
      v.channel = map[v.channelId];
    }
  }

  Future<VideoInfo> video(String urlOrId) async {
    final id = extractVideoId(urlOrId);
    if (id == null) throw ApiError('الرابط مو صحيح.');
    final list = await videosByIds([id]);
    if (list.isEmpty) throw ApiError('ما لكيت هذا الفيديو.');
    await _attachChannels(list);
    return list.first;
  }

  /// Current stats for several channels at once (1 quota unit per 50 channels).
  Future<Map<String, ChannelInfo>> channelsByIds(List<String> ids) async {
    final out = <String, ChannelInfo>{};
    for (var i = 0; i < ids.length; i += 50) {
      final chunk = ids.sublist(i, i + 50 > ids.length ? ids.length : i + 50);
      final r = await _get('channels', {'part': 'snippet,statistics', 'id': chunk.join(',')});
      for (final it in r['items'] as List) {
        final st = it['statistics'] ?? {};
        out[it['id']] = ChannelInfo(
          it['id'],
          it['snippet']['title'] ?? '',
          DateTime.parse(it['snippet']['publishedAt']),
          int.tryParse('${st['subscriberCount'] ?? 0}') ?? 0,
          int.tryParse('${st['videoCount'] ?? 0}') ?? 0,
          int.tryParse('${st['viewCount'] ?? 0}') ?? 0,
        );
      }
    }
    return out;
  }

  /// A whole channel: its stats plus up to [max] latest uploads with full stats.
  Future<ChannelReport> channelReport(String input, {int max = 100}) async {
    final q = parseChannelInput(input);
    if (q == null) throw ApiError('اكتب رابط القناة لو اسمها بعد @');
    final r = await _get('channels', {'part': 'snippet,statistics,contentDetails', ...q});
    final items = r['items'] as List? ?? [];
    if (items.isEmpty) throw ApiError('ما لكيت هاي القناة.');
    final it = items.first;
    final st = it['statistics'] ?? {};
    final info = ChannelInfo(
      it['id'],
      it['snippet']['title'] ?? '',
      DateTime.parse(it['snippet']['publishedAt']),
      int.tryParse('${st['subscriberCount'] ?? 0}') ?? 0,
      int.tryParse('${st['videoCount'] ?? 0}') ?? 0,
      int.tryParse('${st['viewCount'] ?? 0}') ?? 0,
    );
    final avatar = (it['snippet']['thumbnails']?['high'] ?? it['snippet']['thumbnails']?['default'])?['url'] ?? '';
    final uploads = it['contentDetails']?['relatedPlaylists']?['uploads'] as String?;
    final ids = <String>[];
    String? page;
    while (uploads != null && ids.length < max) {
      final pl = await _get('playlistItems', {
        'part': 'contentDetails',
        'playlistId': uploads,
        'maxResults': '50',
        'pageToken': ?page,
      });
      ids.addAll((pl['items'] as List).map((e) => e['contentDetails']['videoId'] as String));
      page = pl['nextPageToken'] as String?;
      if (page == null) break;
    }
    final videos = await videosByIds(ids.take(max).toList());
    for (final v in videos) {
      v.channel = info;
    }
    videos.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    return ChannelReport(info, avatar, videos);
  }
}

class ChannelReport {
  ChannelReport(this.channel, this.avatar, this.videos);
  final ChannelInfo channel;
  final String avatar;
  final List<VideoInfo> videos;
}

/// Accepts a channel URL, @handle or UC… id and returns the matching channels.list filter.
Map<String, String>? parseChannelInput(String s) {
  s = s.trim();
  final id = RegExp(r'(UC[\w-]{22})').firstMatch(s)?.group(1);
  if (id != null) return {'id': id};
  final h = RegExp(r'@([^/?\s]+)').firstMatch(s)?.group(1) ?? (s.isNotEmpty && !s.contains('/') ? s : null);
  if (h == null) return null;
  return {'forHandle': '@${Uri.decodeComponent(h)}'};
}

class ApiError implements Exception {
  ApiError(this.message);
  final String message;
  @override
  String toString() => message;
}

String? extractVideoId(String s) {
  s = s.trim();
  if (RegExp(r'^[\w-]{11}$').hasMatch(s)) return s;
  final m = RegExp(r'(?:v=|youtu\.be/|shorts/|live/|embed/)([\w-]{11})').firstMatch(s);
  return m?.group(1);
}

int parseIsoDuration(String d) {
  final m = RegExp(r'P(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?').firstMatch(d);
  if (m == null) return 0;
  int g(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
  return g(1) * 86400 + g(2) * 3600 + g(3) * 60 + g(4);
}
