import 'package:flutter/material.dart';

import '../data/mutoon_levels.dart';
import '../models/mutoon.dart';
import '../widgets/dark_mode_toggle.dart';
import 'mutoon_reader_screen.dart';

class MutoonLevelsScreen extends StatelessWidget {
  const MutoonLevelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('متون طالب العلم'),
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
    final statusIcon = !level.hasText
        ? Icons.hourglass_empty
        : (level.partialNote != null ? Icons.timelapse : Icons.check_circle);
    final statusColor = !level.hasText
        ? Theme.of(context).colorScheme.outline
        : (level.partialNote != null
            ? Theme.of(context).colorScheme.tertiary
            : Theme.of(context).colorScheme.primary);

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
          if (!level.hasText) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('سيتوفر هذا المستوى قريبًا بإذن الله')),
            );
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => MutoonReaderScreen(level: level)),
          );
        },
      ),
    );
  }
}
