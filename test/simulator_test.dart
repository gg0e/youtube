import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_lab/services/simulator.dart';

SimResult run(double ctr, double avp) => simulate(SimInput(
      ctr: ctr, avgViewPct: avp, minutes: 12, likeRate: 4, baseCtr: 4.5, baseAvgViewPct: 40, baseMinutes: 12));

void main() {
  test('baseline video keeps a steady reach', () {
    final r = run(4.5, 40);
    expect(r.score, closeTo(1, 0.01));
  });
  test('better click rate grows the reach, worse one stops it', () {
    expect(run(6, 40).totalViews, greaterThan(run(4.5, 40).totalViews * 3));
    expect(run(3, 30).waves.length, lessThan(10));
  });
}
