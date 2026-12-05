import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'youtube_api.dart';

/// A snapshot of how a fixed benchmark search looks right now — a fingerprint of
/// the algorithm's current behaviour. Comparing snapshots over time reveals drift.
class DriftSnap {
  DriftSnap(this.date, this.query, this.n, this.medianViews, this.freshPct, this.smallPct, this.medianMin);
  final DateTime date;
  final String query;
  final int n, medianViews, freshPct, smallPct, medianMin;

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(), 'query': query, 'n': n, 'mv': medianViews,
        'fresh': freshPct, 'small': smallPct, 'min': medianMin,
      };
  factory DriftSnap.fromJson(Map<String, dynamic> j) => DriftSnap(
        DateTime.parse(j['date']),
        '${j['query'] ?? ''}',
        (j['n'] ?? 0) as int,
        (j['mv'] ?? 0) as int,
        (j['fresh'] ?? 0) as int,
        (j['small'] ?? 0) as int,
        (j['min'] ?? 0) as int,
      );
}

/// Takes and stores benchmark snapshots on-device, so you can watch the algorithm shift.
class DriftMonitor {
  static const _pref = 'drift_snaps';
  final _yt = YouTubeApi();

  static Future<List<DriftSnap>> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_pref);
    if (raw == null || raw.isEmpty) return [];
    final list = [for (final j in jsonDecode(raw) as List) DriftSnap.fromJson(j as Map<String, dynamic>)];
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  static Future<void> _save(List<DriftSnap> s) async =>
      (await SharedPreferences.getInstance()).setString(_pref, jsonEncode([for (final x in s) x.toJson()]));

  Future<List<DriftSnap>> snapshot({required String query, bool ar = true}) async {
    final vids = await _yt.searchVideos(q: query, order: 'relevance', limit: 30, ar: ar, withChannels: true);
    int med(List<num> xs) {
      if (xs.isEmpty) return 0;
      final s = [...xs]..sort();
      return s[s.length ~/ 2].round();
    }

    final snap = DriftSnap(
      DateTime.now(),
      query,
      vids.length,
      med([for (final v in vids) v.views]),
      vids.isEmpty ? 0 : (100 * vids.where((v) => v.hoursSince <= 720).length / vids.length).round(),
      vids.isEmpty ? 0 : (100 * vids.where((v) => (v.channel?.subs ?? 1 << 30) < 100000).length / vids.length).round(),
      med([for (final v in vids) v.durationSec / 60]),
    );
    final all = await load()..insert(0, snap);
    final trimmed = all.take(20).toList();
    await _save(trimmed);
    return trimmed;
  }
}
