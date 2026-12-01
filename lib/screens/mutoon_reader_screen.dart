import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../data/mutoon_repository.dart';
import '../models/mutoon.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/dark_mode_toggle.dart';
import '../widgets/highlightable_text.dart';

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
  void dispose() {
    // Leaving the reader shouldn't leave a stale selection that could pop
    // the highlight bar back up on some unrelated screen.
    context.read<AppState>().clearActiveHighlightSelection();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.level.title),
        actions: const [DarkModeToggle()],
      ),
      bottomNavigationBar: const _HighlightBar(),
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
                itemCount: blocks.length + (widget.level.partialNote != null ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == blocks.length) {
                    return _PartialNoteCard(note: widget.level.partialNote!);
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

/// A persistent color bar docked at the bottom of the reader, shown only
/// while some block reports a non-collapsed selection. This — not the
/// platform text-selection toolbar — is the reliable way to offer a color
/// picker: on a real phone, selecting text is native browser selection, so
/// the browser shows its own floating menu (e.g. a "Translate" bubble) over
/// the selection instead of anything Flutter paints there.
class _HighlightBar extends StatelessWidget {
  const _HighlightBar();

  @override
  Widget build(BuildContext context) {
    final blockKey = context.select<AppState, String?>((a) => a.activeHighlightBlockKey);
    final selection = context.select<AppState, TextSelection?>((a) => a.activeHighlightSelection);
    if (blockKey == null || selection == null) return const SizedBox.shrink();

    return SafeArea(
      top: false,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('تظليل:', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(width: 12),
              for (var i = 0; i < kHighlightColors.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () {
                      final appState = context.read<AppState>();
                      appState.addTextHighlight(blockKey, selection.start, selection.end, i);
                      appState.clearActiveHighlightSelection();
                    },
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: kHighlightColors[i],
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black12),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'إزالة التظليل',
                icon: const Icon(Icons.format_color_reset),
                onPressed: () {
                  final appState = context.read<AppState>();
                  appState.removeTextHighlight(blockKey, selection.start, selection.end);
                  appState.clearActiveHighlightSelection();
                },
              ),
              IconButton(
                tooltip: 'إلغاء',
                icon: const Icon(Icons.close),
                onPressed: () => context.read<AppState>().clearActiveHighlightSelection(),
              ),
            ],
          ),
        ),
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

class _PartialNoteCard extends StatelessWidget {
  const _PartialNoteCard({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 16),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          note,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}
