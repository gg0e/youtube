import 'package:flutter/material.dart';

import '../data/brain.dart';
import '../theme.dart';

class BrainScreen extends StatefulWidget {
  const BrainScreen({super.key});
  @override
  State<BrainScreen> createState() => _BrainScreenState();
}

class _BrainScreenState extends State<BrainScreen> {
  Source? filter;

  @override
  Widget build(BuildContext context) {
    final list = filter == null ? rules : rules.where((r) => r.source == filter).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      ScreenTitle('🧠 العقل', '${rules.length} سر عن خوارزمية يوتيوب، وكل سر وياه مصدره'),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          _chip('الكل', null),
          for (final s in Source.values) _chip(s.label, s),
        ]),
      ),
      const SizedBox(height: 12),
      for (final r in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Glass(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.icon, style: const TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.title, style: Lab.title(20)),
                  const SizedBox(height: 4),
                  Text(r.detail, style: Lab.body(15)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    Pill(r.source.label),
                    Pill(r.ref, color: Lab.muted),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
    ]);
  }

  Widget _chip(String label, Source? s) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(
          label: Text(label, style: Lab.body(13)),
          selected: filter == s,
          onSelected: (_) => setState(() => filter = s),
        ),
      );
}
