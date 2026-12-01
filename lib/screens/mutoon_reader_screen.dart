import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/mutoon_repository.dart';
import '../models/mutoon.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/dark_mode_toggle.dart';
import '../widgets/highlightable_text.dart';
import 'mutoon_pdf_screen.dart';

class MutoonReaderScreen extends StatefulWidget {
  const MutoonReaderScreen({super.key, required this.level});

  final MutoonLevel level;

  @override
  State<MutoonReaderScreen> createState() => _MutoonReaderScreenState();
}

class _MutoonReaderScreenState extends State<MutoonReaderScreen> {
  late final Future<List<MutoonBlock>> _future =
      MutoonRepository.instance.loadBlocks(widget.level.textAsset!);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.level.title),
        actions: [
          const DarkModeToggle(),
          IconButton(
            tooltip: 'عرض PDF الأصلي',
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MutoonPdfScreen(level: widget.level),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<MutoonBlock>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final blocks = snapshot.data!;
          final scale = context.select<AppState, double>((a) => a.textScale);
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: blocks.length + (widget.level.continuesAtPdfPage != null ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == blocks.length) {
                    return _ContinueOnPdfCard(level: widget.level);
                  }
                  return _MutoonBlockView(
                    block: blocks[index],
                    blockKey: '${widget.level.id}_$index',
                    scale: scale,
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MutoonBlockView extends StatelessWidget {
  const _MutoonBlockView({required this.block, required this.blockKey, required this.scale});

  final MutoonBlock block;
  final String blockKey;
  final double scale;

  TextStyle _bodyStyle(BuildContext context) => GoogleFonts.amiri(
        fontSize: 20 * scale,
        height: 1.9,
        color: Theme.of(context).colorScheme.onSurface,
      );

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    switch (block) {
      case MutoonHeading(:final text):
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: HighlightableText(
            text: text,
            blockKey: blockKey,
            textAlign: TextAlign.right,
            style: _bodyStyle(context).copyWith(
              fontWeight: FontWeight.bold,
              color: accent,
              fontSize: 22 * scale,
            ),
          ),
        );

      case MutoonEmphasis(:final text):
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: HighlightableText(
            text: text,
            blockKey: blockKey,
            textAlign: TextAlign.center,
            style: _bodyStyle(context).copyWith(fontWeight: FontWeight.bold, color: accent),
          ),
        );

      case MutoonParagraph(:final text):
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: HighlightableText(
            text: text,
            blockKey: blockKey,
            textAlign: TextAlign.right,
            style: _bodyStyle(context),
          ),
        );

      case MutoonFootnote(:final number, :final text):
        return Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 2, right: 8),
          child: HighlightableText(
            text: '($number) $text',
            blockKey: blockKey,
            textAlign: TextAlign.right,
            style: GoogleFonts.amiri(
              fontSize: 14 * scale,
              height: 1.6,
              fontStyle: FontStyle.italic,
              color: kFootnoteColor(context),
            ),
          ),
        );

      case MutoonDivider(:final style):
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Center(
            child: Text(
              style == 'matn' ? '❋ ❋ ❋' : '❖ ❖ ❖',
              style: TextStyle(color: accent.withValues(alpha: 0.7), fontSize: 18),
            ),
          ),
        );

      case MutoonBullets(:final items):
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: HighlightableText(
                    text: 'ـ ${items[i]}',
                    blockKey: '${blockKey}_b$i',
                    textAlign: TextAlign.right,
                    style: GoogleFonts.amiri(
                      fontSize: 15 * scale,
                      height: 1.7,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        );

      case MutoonSectionNumber(:final number):
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '[$number]',
                style: TextStyle(color: accent, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        );
    }
  }
}

class _ContinueOnPdfCard extends StatelessWidget {
  const _ContinueOnPdfCard({required this.level});

  final MutoonLevel level;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 16),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'هذا ما تمَّ تنسيقه إلى الآن. باقي هذا المستوى غير منسَّق بعد.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('متابعة القراءة من ملف PDF'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MutoonPdfScreen(
                    level: level,
                    initialPage: level.continuesAtPdfPage,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
