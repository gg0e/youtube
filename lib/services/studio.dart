import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import 'analytics.dart' show median;

/// Private channel numbers from YouTube Analytics, after the owner signs in with Google.
class Studio {
  static const scopes = [
    'https://www.googleapis.com/auth/yt-analytics.readonly',
    'https://www.googleapis.com/auth/youtube.readonly',
  ];
  static bool _ready = false;
  static String? _token;
  static String? accountName;

  static String get _clientId => kIsWeb ? googleWebClientId : googleIosClientId;
  static bool get configured => _clientId.isNotEmpty;
  static bool get signedIn => _token != null;

  static Future<void> signIn() async {
    if (!configured) {
      throw Exception('تسجيل الدخول يحتاج إعداد مرة وحدة بـ Google Cloud (معرّف OAuth). كلّي وأجهزه وياك.');
    }
    final g = GoogleSignIn.instance;
    if (!_ready) {
      await g.initialize(clientId: _clientId);
      _ready = true;
    }
    GoogleSignInClientAuthorization authz;
    if (g.supportsAuthenticate()) {
      final account = await g.authenticate(scopeHint: scopes);
      accountName = account.displayName ?? account.email;
      authz = await account.authorizationClient.authorizationForScopes(scopes) ??
          await account.authorizationClient.authorizeScopes(scopes);
    } else {
      authz = await g.authorizationClient.authorizeScopes(scopes);
    }
    _token = authz.accessToken;
  }

  static Future<void> signOut() async {
    _token = null;
    accountName = null;
    if (_ready) await GoogleSignIn.instance.signOut();
  }

  Future<Map<String, dynamic>> _report(Map<String, String> q) async {
    if (_token == null) throw Exception('سجل دخول أول.');
    final uri = Uri.https('youtubeanalytics.googleapis.com', '/v2/reports', {'ids': 'channel==MINE', ...q});
    final r = await http.get(uri, headers: {'Authorization': 'Bearer $_token'});
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode == 401) {
      _token = null;
      throw Exception('انتهت الجلسة. سجل دخول مرة ثانية.');
    }
    if (r.statusCode != 200) throw Exception(body['error']?['message'] ?? 'خطأ ${r.statusCode}');
    return body;
  }

  static String _d(DateTime d) => d.toIso8601String().substring(0, 10);

  /// Total channel subscribers / videos / views for the signed-in account.
  Future<({int subs, int videos, num views})> channelTotals() async {
    if (_token == null) throw Exception('سجل دخول أول.');
    final uri = Uri.https('www.googleapis.com', '/youtube/v3/channels', {'part': 'statistics', 'mine': 'true'});
    final r = await http.get(uri, headers: {'Authorization': 'Bearer $_token'});
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    final items = body['items'] as List? ?? [];
    final st = items.isEmpty ? {} : (items.first['statistics'] ?? {});
    return (
      subs: int.tryParse('${st['subscriberCount'] ?? 0}') ?? 0,
      videos: int.tryParse('${st['videoCount'] ?? 0}') ?? 0,
      views: num.tryParse('${st['viewCount'] ?? 0}') ?? 0,
    );
  }

  List<Map<String, num>> _rows(Map<String, dynamic> body) {
    final cols = [for (final h in body['columnHeaders'] as List) h['name'] as String];
    return [
      for (final row in body['rows'] as List? ?? [])
        {
          for (var i = 0; i < cols.length; i++)
            if (row[i] is num) cols[i]: row[i] as num,
        }
    ];
  }

  List<(String, Map<String, num>)> _keyed(Map<String, dynamic> body) {
    final cols = [for (final h in body['columnHeaders'] as List) h['name'] as String];
    return [
      for (final row in body['rows'] as List? ?? [])
        ('${row[0]}', {for (var i = 1; i < cols.length; i++) if (row[i] is num) cols[i]: row[i] as num}),
    ];
  }

  Future<StudioReport> load({int days = 28}) async {
    final end = DateTime.now();
    final start = end.subtract(Duration(days: days));
    final range = {'startDate': _d(start), 'endDate': _d(end)};

    final totals = _rows(await _report({
      ...range,
      'metrics': 'views,estimatedMinutesWatched,averageViewDuration,averageViewPercentage,subscribersGained,subscribersLost,likes,shares',
    }));
    final traffic = _keyed(await _report({
      ...range,
      'dimensions': 'insightTrafficSourceType',
      'metrics': 'views',
      'sort': '-views',
    }));
    final videos = _keyed(await _report({
      'startDate': _d(end.subtract(const Duration(days: 365))),
      'endDate': _d(end),
      'dimensions': 'video',
      'metrics': 'views,estimatedMinutesWatched,averageViewDuration,averageViewPercentage,likes,subscribersGained',
      'sort': '-views',
      'maxResults': '50',
    }));
    final countries = _keyed(await _report({
      ...range,
      'dimensions': 'country',
      'metrics': 'views',
      'sort': '-views',
      'maxResults': '5',
    }));

    // Impressions and click rate: newer metrics, not on every account. Optional.
    var ctr = <String, Map<String, num>>{};
    try {
      ctr = {
        for (final (id, m) in _keyed(await _report({
          'startDate': _d(end.subtract(const Duration(days: 365))),
          'endDate': _d(end),
          'dimensions': 'video',
          'metrics': 'videoThumbnailImpressions,videoThumbnailImpressionsClickRate',
          'sort': '-videoThumbnailImpressions',
          'maxResults': '50',
        })))
          id: m,
      };
    } catch (_) {}

    return StudioReport(
      days: days,
      totals: totals.isEmpty ? {} : totals.first,
      traffic: traffic,
      videos: [
        for (final (id, m) in videos)
          StudioVideo(id, m, ctr[id]?['videoThumbnailImpressions'], ctr[id]?['videoThumbnailImpressionsClickRate']),
      ],
      countries: countries,
    );
  }

  /// Audience retention curve for one video: 100 points of (position 0..1, share still watching).
  Future<List<(double, double, double)>> retention(String videoId) async {
    final end = DateTime.now();
    final body = await _report({
      'startDate': _d(end.subtract(const Duration(days: 365))),
      'endDate': _d(end),
      'dimensions': 'elapsedVideoTimeRatio',
      'metrics': 'audienceWatchRatio,relativeRetentionPerformance',
      'filters': 'video==$videoId',
    });
    return [
      for (final row in body['rows'] as List? ?? [])
        ((row[0] as num).toDouble(), (row[1] as num).toDouble(), (row[2] as num).toDouble()),
    ];
  }
}

/// Numbers YouTube uses for the Partner Program: watch hours (12 months) and Shorts views (90 days).
extension StudioMonetization on Studio {
  Future<({double watchHours, num shortsViews})> monetization() async {
    final end = DateTime.now();
    final hours = _rows(await _report({
      'startDate': Studio._d(end.subtract(const Duration(days: 365))),
      'endDate': Studio._d(end),
      'metrics': 'estimatedMinutesWatched',
    }));
    num shorts = 0;
    try {
      for (final (type, m) in _keyed(await _report({
        'startDate': Studio._d(end.subtract(const Duration(days: 90))),
        'endDate': Studio._d(end),
        'dimensions': 'creatorContentType',
        'metrics': 'views',
      }))) {
        if (type == 'SHORTS') shorts += m['views'] ?? 0;
      }
    } catch (_) {}
    return (watchHours: ((hours.isEmpty ? 0 : hours.first['estimatedMinutesWatched'] ?? 0) / 60).toDouble(), shortsViews: shorts);
  }
}

class StudioVideo {
  StudioVideo(this.id, this.m, this.impressions, this.ctr);
  final String id;
  final Map<String, num> m;
  final num? impressions, ctr;
  num get views => m['views'] ?? 0;
  num get avgPercent => m['averageViewPercentage'] ?? 0;
  num get avgDuration => m['averageViewDuration'] ?? 0;
  num get subs => m['subscribersGained'] ?? 0;
}

class StudioReport {
  StudioReport({required this.days, required this.totals, required this.traffic, required this.videos, required this.countries});
  final int days;
  final Map<String, num> totals;
  final List<(String, Map<String, num>)> traffic, countries;
  final List<StudioVideo> videos;

  double get medianPercent => median(videos.map((v) => v.avgPercent));
  double get medianCtr => median(videos.where((v) => v.ctr != null).map((v) => v.ctr!));
  bool get hasCtr => videos.any((v) => v.ctr != null);
}

const trafficNames = {
  'RELATED_VIDEO': 'المقترحة جنب الفيديوهات',
  'SUBSCRIBER': 'الرئيسية والاشتراكات',
  'YT_SEARCH': 'بحث يوتيوب',
  'EXT_URL': 'روابط خارجية',
  'NO_LINK_OTHER': 'مباشر / غير معروف',
  'PLAYLIST': 'قوائم التشغيل',
  'SHORTS': 'خلاصة الشورتس',
  'YT_CHANNEL': 'صفحة القناة',
  'YT_OTHER_PAGE': 'صفحات يوتيوب ثانية',
  'NOTIFICATION': 'الإشعارات',
  'END_SCREEN': 'شاشة النهاية',
  'ANNOTATION': 'البطاقات',
  'HASHTAGS': 'الهاشتاكات',
  'SOUND_PAGE': 'صفحة الصوت',
  'CAMPAIGN_CARD': 'حملات',
  'ADVERTISING': 'إعلانات',
  'NO_LINK_EMBEDDED': 'مضمّن بمواقع',
  'YT_PLAYLIST_PAGE': 'صفحة قائمة التشغيل',
  'LIVE_REDIRECT': 'تحويل من بث',
  'PRODUCT_PAGE': 'صفحة منتج',
  'VIDEO_REMIXES': 'ريمكس',
  'IMMERSIVE_LIVE': 'بث',
};

/// Plain-language diagnosis of a retention curve against the lab's rules.
List<(bool, String)> diagnoseRetention(List<(double, double, double)> curve, int durationSec) {
  if (curve.isEmpty || durationSec <= 0) return [];
  double at(double sec) {
    final x = (sec / durationSec).clamp(0.0, 1.0);
    return curve.reduce((a, b) => (a.$1 - x).abs() < (b.$1 - x).abs() ? a : b).$2;
  }

  final out = <(bool, String)>[];
  final s5 = at(5), s30 = at(30), end = curve.last.$2;
  out.add((s5 >= 0.75, 'بالثانية 5 باقي ${(s5 * 100).round()}% من المشاهدين. ${s5 >= 0.75 ? 'البوابة نجحت.' : 'هواي طلعوا قبل البوابة، الخطاف يحتاج تقوية.'}'));
  out.add((s30 >= 0.55, 'بالثانية 30 باقي ${(s30 * 100).round()}%. ${s30 >= 0.55 ? 'البداية ماسكة.' : 'البداية تخسر الناس، قدّم الوعد أبكر.'}'));
  // Steepest drop after the first 30 s.
  var worst = (0.0, 0.0);
  for (var i = 1; i < curve.length; i++) {
    if (curve[i].$1 * durationSec < 30) continue;
    final drop = curve[i - 1].$2 - curve[i].$2;
    if (drop > worst.$2) worst = (curve[i].$1, drop);
  }
  if (worst.$2 > 0.03) {
    final t = (worst.$1 * durationSec).round();
    out.add((false, 'أكبر نزول عند ${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}. شوف شنو صار بهاي اللحظة واختصره.'));
  }
  final rel = median(curve.map((c) => c.$3));
  if (rel > 0) {
    out.add((rel >= 0.5, rel >= 0.6 ? 'الاحتفاظ أحسن من فيديوهات يوتيوب المشابهة بالطول.' : rel >= 0.4 ? 'الاحتفاظ قريب من المعدل لفيديوهات بنفس الطول.' : 'الاحتفاظ أضعف من فيديوهات يوتيوب المشابهة بالطول.'));
  }
  out.add((end >= 0.3, 'للنهاية وصل ${(end * 100).round()}%.'));
  return out;
}
