import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One of your own published videos, tagged with its traits + its real outcome.
/// Everything stays on the phone.
class LabEntry {
  LabEntry({
    required this.id,
    required this.title,
    required this.hook,
    required this.thumb,
    required this.lengthMin,
    required this.postHour,
    required this.viewsPerHour,
    required this.likeRate,
    required this.views,
  });
  final String id, title, hook, thumb;
  final int lengthMin, postHour, views;
  final double viewsPerHour, likeRate;

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'hook': hook, 'thumb': thumb, 'lengthMin': lengthMin,
        'postHour': postHour, 'vph': viewsPerHour, 'likeRate': likeRate, 'views': views,
      };
  factory LabEntry.fromJson(Map<String, dynamic> j) => LabEntry(
        id: '${j['id']}',
        title: '${j['title'] ?? ''}',
        hook: '${j['hook'] ?? ''}',
        thumb: '${j['thumb'] ?? ''}',
        lengthMin: (j['lengthMin'] ?? 0) as int,
        postHour: (j['postHour'] ?? 0) as int,
        viewsPerHour: (j['vph'] as num?)?.toDouble() ?? 0,
        likeRate: (j['likeRate'] as num?)?.toDouble() ?? 0,
        views: (j['views'] ?? 0) as int,
      );
}

/// What, on YOUR channel, tends to go with more views per hour.
class LabInsight {
  LabInsight(this.factor, this.best, this.liftPct, this.n);
  final String factor, best;
  final int liftPct; // +% vs your overall average
  final int n;
}

/// The hook/thumbnail option lists shown in the UI.
const hookOptions = ['سؤال', 'صدمة', 'وعد', 'قصة', 'رقم', 'قبل/بعد'];
const thumbOptions = ['وجه', 'نص كبير', 'لقطة', 'قبل/بعد', 'كائن'];

/// On-device A/B lab: log your videos, then learn YOUR channel's own weights.
class PersonalLab {
  static const _pref = 'ab_lab_entries';

  static Future<List<LabEntry>> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_pref);
    if (raw == null || raw.isEmpty) return [];
    return [for (final j in jsonDecode(raw) as List) LabEntry.fromJson(j as Map<String, dynamic>)];
  }

  static Future<void> _save(List<LabEntry> es) async =>
      (await SharedPreferences.getInstance()).setString(_pref, jsonEncode([for (final e in es) e.toJson()]));

  static Future<List<LabEntry>> add(LabEntry e) async {
    final es = await load()..removeWhere((x) => x.id == e.id);
    es.add(e);
    await _save(es);
    return es;
  }

  static Future<List<LabEntry>> remove(String id) async {
    final es = await load()..removeWhere((x) => x.id == id);
    await _save(es);
    return es;
  }

  /// Compare average views-per-hour across the traits you logged.
  static List<LabInsight> analyze(List<LabEntry> es) {
    if (es.length < 4) return [];
    final overall = es.map((e) => e.viewsPerHour).reduce((a, b) => a + b) / es.length;
    if (overall <= 0) return [];
    final out = <LabInsight>[];

    void categorical(String factor, String Function(LabEntry) pick) {
      final groups = <String, List<double>>{};
      for (final e in es) {
        final v = pick(e);
        if (v.isEmpty) continue;
        groups.putIfAbsent(v, () => []).add(e.viewsPerHour);
      }
      String? best;
      double bestMean = 0;
      var bestN = 0;
      groups.forEach((k, v) {
        if (v.length < 2) return;
        final m = v.reduce((a, b) => a + b) / v.length;
        if (m > bestMean) {
          bestMean = m;
          best = k;
          bestN = v.length;
        }
      });
      if (best != null) {
        final lift = ((bestMean / overall) - 1) * 100;
        if (lift.abs() >= 10) out.add(LabInsight(factor, best!, lift.round(), bestN));
      }
    }

    categorical('أقوى نوع خطّاف', (e) => e.hook);
    categorical('أقوى نوع صورة', (e) => e.thumb);
    categorical('أفضل طول', (e) => e.lengthMin <= 0 ? '' : e.lengthMin < 8 ? 'أقل من 8 دقائق' : e.lengthMin <= 20 ? '8–20 دقيقة' : 'أطول من 20 دقيقة');
    categorical('أفضل وقت نشر', (e) => e.postHour < 6 ? 'ليل' : e.postHour < 12 ? 'صباح' : e.postHour < 18 ? 'ظهر' : 'مساء');

    out.sort((a, b) => b.liftPct.abs().compareTo(a.liftPct.abs()));
    return out;
  }
}
