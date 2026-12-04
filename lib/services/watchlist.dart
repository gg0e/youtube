import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'youtube_api.dart';

/// Live tracking: channels the user follows, with a snapshot of their numbers on every refresh.
class Snapshot {
  Snapshot(this.at, this.subs, this.views, this.videos);
  final DateTime at;
  final int subs, views, videos;

  Map<String, dynamic> toJson() => {'t': at.toIso8601String(), 's': subs, 'v': views, 'n': videos};
  factory Snapshot.fromJson(Map<String, dynamic> j) => Snapshot(DateTime.parse(j['t']), j['s'], j['v'], j['n']);
}

class Watched {
  Watched(this.id, this.title, this.createdAt, this.snaps);
  final String id, title;
  final DateTime createdAt;
  final List<Snapshot> snaps;

  Snapshot get last => snaps.last;
  Snapshot get first => snaps.first;
  double get days => last.at.difference(first.at).inMinutes / 1440;
  double get subsPerDay => days < 0.04 ? 0 : (last.subs - first.subs) / days;
  double get viewsPerDay => days < 0.04 ? 0 : (last.views - first.views) / days;
  int get newVideos => last.videos - first.videos;
  int get ageDays => DateTime.now().difference(createdAt).inDays;

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'c': createdAt.toIso8601String(), 'snaps': snaps.map((s) => s.toJson()).toList()};
  factory Watched.fromJson(Map<String, dynamic> j) => Watched(
        j['id'],
        j['title'],
        DateTime.parse(j['c']),
        [for (final s in j['snaps'] as List) Snapshot.fromJson(s)],
      );
}

class Watchlist {
  static const _pref = 'watchlist';

  static Future<List<Watched>> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_pref);
    if (raw == null) return [];
    return [for (final j in jsonDecode(raw) as List) Watched.fromJson(j)];
  }

  static Future<void> _save(List<Watched> l) async =>
      (await SharedPreferences.getInstance()).setString(_pref, jsonEncode(l.map((w) => w.toJson()).toList()));

  static Future<bool> contains(String id) async => (await load()).any((w) => w.id == id);

  static Future<void> add(ChannelInfo c) async {
    final l = await load();
    if (l.any((w) => w.id == c.id)) return;
    l.add(Watched(c.id, c.title, c.createdAt, [Snapshot(DateTime.now(), c.subs, c.totalViews, c.videoCount)]));
    await _save(l);
  }

  static Future<void> remove(String id) async {
    final l = await load()..removeWhere((w) => w.id == id);
    await _save(l);
  }

  /// Takes a new snapshot of every followed channel (keeps the last 60).
  static Future<List<Watched>> refresh() async {
    final l = await load();
    if (l.isEmpty) return l;
    final now = await YouTubeApi().channelsByIds(l.map((w) => w.id).toList());
    for (final w in l) {
      final c = now[w.id];
      if (c == null) continue;
      w.snaps.add(Snapshot(DateTime.now(), c.subs, c.totalViews, c.videoCount));
      if (w.snaps.length > 60) w.snaps.removeAt(1);
    }
    await _save(l);
    return l;
  }
}
