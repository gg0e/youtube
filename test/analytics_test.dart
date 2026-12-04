import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_lab/services/analytics.dart';
import 'package:youtube_lab/services/studio.dart';
import 'package:youtube_lab/services/youtube_api.dart';

VideoInfo vid(String id, int views, int daysAgo, {int dur = 600, int likes = 0, String title = 'عنوان فيديو عادي للتجربة هنا'}) => VideoInfo(
      id: id,
      title: title,
      channelId: 'c',
      channelTitle: 'ch',
      publishedAt: DateTime.now().toUtc().subtract(Duration(days: daysAgo)),
      views: views,
      likes: likes,
      comments: 0,
      durationSec: dur,
      thumb: '',
    );

void main() {
  test('parses channel input', () {
    expect(parseChannelInput('https://www.youtube.com/@jismakysolf'), {'forHandle': '@jismakysolf'});
    expect(parseChannelInput('@askkado'), {'forHandle': '@askkado'});
    expect(parseChannelInput('https://youtube.com/channel/UCrRuYBdjOUUpaiyrwhqWOwg'), {'id': 'UCrRuYBdjOUUpaiyrwhqWOwg'});
  });

  test('judges videos against the channel median', () {
    final ch = ChannelInfo('c', 'ch', DateTime(2025), 100, 6, 10000);
    final videos = [
      vid('new', 50, 2),
      vid('hit', 5000, 10, likes: 300),
      vid('a', 1000, 20, likes: 30),
      vid('b', 900, 30, likes: 30),
      vid('c', 1100, 40, likes: 30),
      vid('weak', 100, 60, likes: 1),
    ];
    final a = analyseChannel(ChannelReport(ch, '', videos));
    Verdict of(String id) => a.videos.firstWhere((x) => x.v.id == id).verdict;
    expect(of('new'), Verdict.tooNew);
    expect(of('hit'), Verdict.hit);
    expect(of('weak'), Verdict.weak);
    expect(of('a'), Verdict.normal);
    expect(a.videos.firstWhere((x) => x.v.id == 'hit').reasons.any((r) => r.positive), isTrue);
    expect(a.insights, isNotEmpty);
  });

  test('reads a retention curve', () {
    final curve = [for (var i = 0; i <= 100; i++) (i / 100, i < 3 ? 1.0 - i * 0.1 : (i == 50 ? 0.3 : 0.6 - i * 0.002), 0.5)];
    final dx = diagnoseRetention(curve, 600);
    expect(dx, isNotEmpty);
    expect(dx.any((d) => d.$2.contains('الثانية 5')), isTrue);
    expect(dx.any((d) => d.$2.contains('أكبر نزول')), isTrue);
  });
}
