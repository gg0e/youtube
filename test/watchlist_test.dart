import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_lab/services/watchlist.dart';
import 'package:youtube_lab/services/youtube_api.dart';

void main() {
  test('follows a channel and computes growth per day', () async {
    SharedPreferences.setMockInitialValues({});
    await Watchlist.add(ChannelInfo('UC1', 'قناة', DateTime(2026, 11, 20), 100, 5, 10000));
    expect(await Watchlist.contains('UC1'), isTrue);
    final w = (await Watchlist.load()).first;
    w.snaps.add(Snapshot(w.first.at.add(const Duration(days: 2)), 300, 50000, 7));
    expect(w.subsPerDay, closeTo(100, 0.5));
    expect(w.viewsPerDay, closeTo(20000, 50));
    expect(w.newVideos, 2);
    await Watchlist.remove('UC1');
    expect(await Watchlist.contains('UC1'), isFalse);
  });
}
