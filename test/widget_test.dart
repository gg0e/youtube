import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_lab/data/brain.dart';
import 'package:youtube_lab/services/scoring.dart';
import 'package:youtube_lab/services/youtube_api.dart';

void main() {
  test('parses ISO durations', () {
    expect(parseIsoDuration('PT1H2M3S'), 3723);
    expect(parseIsoDuration('PT45S'), 45);
    expect(parseIsoDuration('P1DT1M'), 86460);
  });

  test('extracts video ids from links', () {
    expect(extractVideoId('https://www.youtube.com/watch?v=jNQXAC9IVRw&t=3'), 'jNQXAC9IVRw');
    expect(extractVideoId('https://youtu.be/jNQXAC9IVRw'), 'jNQXAC9IVRw');
    expect(extractVideoId('https://youtube.com/shorts/jNQXAC9IVRw'), 'jNQXAC9IVRw');
    expect(extractVideoId('bad'), isNull);
  });

  test('check score stays within 0..100 and rewards a strong video', () {
    CheckResult score(bool good) => checkVideo(CheckInput(
          title: 'عنوان تجريبي متوسط الطول للفيديو',
          minutes: niches.first.medianMinutes.toDouble(),
          niche: niches.first,
          hook5s: good,
          payoffIn30s: good,
          thumbOneIdea: good,
          titleMatchesThumb: good,
          perWeek: 1.5,
        ));
    final strong = score(true), weak = score(false);
    expect(strong.score, inInclusiveRange(0, 100));
    expect(strong.score, greaterThan(weak.score + 50));
  });
}
