import 'package:flutter/material.dart';

import 'screens/brain_screen.dart';
import 'screens/check_screen.dart';
import 'screens/compare_screen.dart';
import 'screens/map_screen.dart';
import 'screens/radar_screen.dart';
import 'screens/settings_screen.dart';
import 'theme.dart';

void main() => runApp(const YouTubeLabApp());

class YouTubeLabApp extends StatelessWidget {
  const YouTubeLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مختبر يوتيوب',
      debugShowCheckedModeBanner: false,
      theme: Lab.theme(),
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
  static const pages = [BrainScreen(), RadarScreen(), CompareScreen(), MapScreen(), CheckScreen()];

  @override
  Widget build(BuildContext context) {
    return LabBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('مختبر يوتيوب', style: Lab.title(22, Lab.accent)),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_rounded),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
            ),
          ],
        ),
        body: SafeArea(child: IndexedStack(index: tab, children: pages)),
        bottomNavigationBar: NavigationBar(
          backgroundColor: Lab.bg1.withValues(alpha: 0.85),
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(icon: Text('🧠', style: TextStyle(fontSize: 22)), label: 'العقل'),
            NavigationDestination(icon: Text('🚀', style: TextStyle(fontSize: 22)), label: 'الرادار'),
            NavigationDestination(icon: Text('⚔️', style: TextStyle(fontSize: 22)), label: 'المقارنة'),
            NavigationDestination(icon: Text('🗺️', style: TextStyle(fontSize: 22)), label: 'المجالات'),
            NavigationDestination(icon: Text('🎬', style: TextStyle(fontSize: 22)), label: 'الفحص'),
          ],
        ),
      ),
    );
  }
}
