import 'package:flutter/material.dart';

import '../data/mutoon_levels.dart';
import '../models/mutoon.dart';
import '../widgets/dark_mode_toggle.dart';
import 'mutoon_pdf_screen.dart';
import 'mutoon_reader_screen.dart';

class MutoonLevelsScreen extends StatelessWidget {
  const MutoonLevelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(kMutoonContentAvailable ? 'متون طالب العلم' : 'متون طالب العلم (قريبًا)'),
        actions: const [DarkModeToggle()],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: kMutoonLevels.length,
            itemBuilder: (context, index) {
              final level = kMutoonLevels[index];
              return _LevelCard(level: level, order: index + 1);
            },
          ),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level, required this.order});

  final MutoonLevel level;
  final int order;

  @override
  Widget build(BuildContext context) {
    final statusIcon = level.hasText
        ? (level.continuesAtPdfPage != null ? Icons.timelapse : Icons.check_circle)
        : Icons.picture_as_pdf_outlined;
    final statusColor = level.hasText
        ? (level.continuesAtPdfPage != null
            ? Theme.of(context).colorScheme.tertiary
            : Theme.of(context).colorScheme.primary)
        : Theme.of(context).colorScheme.outline;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text('$order'),
        ),
        title: Text(level.title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(level.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Icon(statusIcon, color: statusColor),
        onTap: () {
          if (!kMutoonContentAvailable) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('سيتوفر هذا القسم قريبًا بإذن الله')),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => level.hasText
                  ? MutoonReaderScreen(level: level)
                  : MutoonPdfScreen(level: level),
            ),
          );
        },
      ),
    );
  }
}
