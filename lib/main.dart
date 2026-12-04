import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'screens/brain_screen.dart';
import 'screens/channel_screen.dart';
import 'screens/check_screen.dart';
import 'screens/compare_screen.dart';
import 'screens/radar_screen.dart';
import 'screens/settings_screen.dart';
import 'theme.dart';

void main() => runApp(const LabApp());

class LabApp extends StatelessWidget {
  const LabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مختبر',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  static const pages = [ChannelScreen(), BrainScreen(), RadarScreen(), CompareScreen(), CheckScreen()];

  @override
  void initState() {
    super.initState();
    openSettings = () => Navigator.of(context).push(
          CupertinoPageRoute(builder: (_) => const Scaffold(body: SettingsScreen())),
        );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: CupertinoTabBar(
        currentIndex: tab,
        onTap: (i) => setState(() => tab = i),
        activeColor: Brand.red,
        inactiveColor: p.secondary,
        backgroundColor: p.surface.withValues(alpha: 0.94),
        border: Border(top: BorderSide(color: p.separator, width: 0.5)),
        iconSize: 25,
        items: [
          _item(CupertinoIcons.star, CupertinoIcons.star_fill, 'قناتي'),
          _item(CupertinoIcons.lightbulb, CupertinoIcons.lightbulb_fill, 'الأسرار'),
          _item(CupertinoIcons.antenna_radiowaves_left_right, CupertinoIcons.antenna_radiowaves_left_right, 'الرادار'),
          _item(CupertinoIcons.arrow_right_arrow_left_square, CupertinoIcons.arrow_right_arrow_left_square_fill, 'المقارنة'),
          _item(CupertinoIcons.checkmark_seal, CupertinoIcons.checkmark_seal_fill, 'الفحص'),
        ],
      ),
    );
  }

  BottomNavigationBarItem _item(IconData icon, IconData active, String label) => BottomNavigationBarItem(
        icon: Icon(icon),
        activeIcon: Icon(active),
        label: label,
      );
}
