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
    final comingSoon = !level.hasText;
    final outline = Theme.of(context).colorScheme.outline;
    final statusIcon = comingSoon
        ? Icons.watch_later_rounded
        : (level.partialNote != null ? Icons.timelapse : Icons.check_circle);
    final statusColor = comingSoon
        ? outline
        : (level.partialNote != null
            ? Theme.of(context).colorScheme.tertiary
            : Theme.of(context).colorScheme.primary);

    final card = Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: comingSoon ? Theme.of(context).colorScheme.surfaceContainerLow : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: comingSoon
              ? outline.withValues(alpha: 0.15)
              : Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: comingSoon ? outline : null,
          child: Text('$order'),
        ),
        title: Text(
          level.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: comingSoon ? outline : null,
              ),
        ),
        subtitle: Text(
          level.subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: comingSoon ? TextStyle(color: outline) : null,
        ),
        trailing: comingSoon
            ? Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: outline.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(statusIcon, color: outline, size: 20),
              )
            : Icon(statusIcon, color: statusColor),
        onTap: () {
          if (comingSoon) {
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

    return comingSoon ? Opacity(opacity: 0.75, child: card) : card;
  }
}
