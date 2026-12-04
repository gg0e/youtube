import 'dart:math';

/// A teaching model of how YouTube widens (or stops) a new video's reach.
///
/// Built from the published design: ranking predicts expected watch time per impression
/// (Covington 2016) plus satisfaction (Zhao 2019), and new videos are tested on small
/// audiences first (exploration, Chen 2021). It is NOT YouTube's real code: the numbers
/// only show the direction and size of each lever.
class SimInput {
  const SimInput({
    required this.ctr,
    required this.avgViewPct,
    required this.minutes,
    required this.likeRate,
    required this.baseCtr,
    required this.baseAvgViewPct,
    required this.baseMinutes,
  });

  /// click rate on impressions, %.
  final double ctr;

  /// average percentage of the video watched, %.
  final double avgViewPct;
  final double minutes;

  /// likes per view, %.
  final double likeRate;

  /// what similar videos in the niche get.
  final double baseCtr, baseAvgViewPct, baseMinutes;
}

class Wave {
  Wave(this.index, this.impressions, this.views);
  final int index;
  final double impressions, views;
}

class SimResult {
  SimResult(this.waves, this.score, this.watchPerImpression, this.baseWatchPerImpression);
  final List<Wave> waves;

  /// expected watch time per impression ÷ niche baseline.
  final double score;
  final double watchPerImpression, baseWatchPerImpression;
  double get totalViews => waves.fold(0, (s, w) => s + w.views);
  double get totalImpressions => waves.fold(0, (s, w) => s + w.impressions);
}

SimResult simulate(SimInput i, {double seed = 500, int waves = 10}) {
  // Expected minutes watched for every time the thumbnail is shown.
  final watch = (i.ctr / 100) * (i.avgViewPct / 100) * i.minutes;
  final base = (i.baseCtr / 100) * (i.baseAvgViewPct / 100) * i.baseMinutes;
  // Satisfaction nudges the score a little (likes ~4% is typical).
  final satisfaction = 1 + 0.15 * ((i.likeRate - 4) / 4).clamp(-1, 1);
  final score = base == 0 ? 0.0 : (watch / base) * satisfaction;

  final out = <Wave>[];
  var imp = seed;
  for (var w = 1; w <= waves; w++) {
    out.add(Wave(w, imp, imp * i.ctr / 100));
    // Above baseline → the next, bigger audience; below → reach shrinks fast.
    final growth = score >= 1 ? 1 + 1.6 * min(score - 1, 2.5) : pow(score, 2).toDouble();
    imp = (imp * growth).clamp(0, 5e7).toDouble();
    if (imp < 20) break;
  }
  return SimResult(out, score, watch, base);
}
