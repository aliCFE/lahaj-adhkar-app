import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Strips `**bold**` markers out of [raw] and returns the plain display
/// text alongside the bold sub-ranges (in display-text coordinates), so the
/// rest of the pipeline (selection offsets, saved highlights) always works
/// against the text the user actually sees.
(String, List<(int, int)>) parseInlineBold(String raw) {
  final pattern = RegExp(r'\*\*(.+?)\*\*');
  final buffer = StringBuffer();
  final bold = <(int, int)>[];
  var last = 0;
  for (final m in pattern.allMatches(raw)) {
    buffer.write(raw.substring(last, m.start));
    final start = buffer.length;
    buffer.write(m.group(1));
    bold.add((start, buffer.length));
    last = m.end;
  }
  buffer.write(raw.substring(last));
  return (buffer.toString(), bold);
}

/// A selectable block of mutoon text that supports free-form, persisted,
/// 5-color highlighting (like a Kindle-style reader), plus inline
/// `**bold**` emphasis spans. [blockKey] must be unique and stable for this
/// exact piece of text (e.g. `"<levelId>_<blockIndex>"`) since highlights
/// are stored keyed by it.
class HighlightableText extends StatefulWidget {
  const HighlightableText({
    super.key,
    required this.text,
    required this.blockKey,
    required this.style,
    this.textAlign = TextAlign.right,
  });

  final String text;
  final String blockKey;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  State<HighlightableText> createState() => _HighlightableTextState();
}

class _HighlightableTextState extends State<HighlightableText> {
  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final highlights = appState.highlightsFor(widget.blockKey);
    final (display, boldRanges) = parseInlineBold(widget.text);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alpha = isDark ? kHighlightTextAlphaDark : kHighlightTextAlphaLight;

    final boundaries = <int>{0, display.length};
    for (final b in boldRanges) {
      boundaries.add(b.$1);
      boundaries.add(b.$2);
    }
    for (final h in highlights) {
      boundaries.add(h.start.clamp(0, display.length));
      boundaries.add(h.end.clamp(0, display.length));
    }
    final points = boundaries.toList()..sort();

    final spans = <TextSpan>[];
    for (var i = 0; i < points.length - 1; i++) {
      final start = points[i];
      final end = points[i + 1];
      if (start >= end) continue;
      final isBold = boldRanges.any((b) => b.$1 <= start && b.$2 >= end);
      Color? bg;
      for (final h in highlights) {
        if (h.start <= start && h.end >= end) {
          bg = kHighlightColors[h.colorIndex].withValues(alpha: alpha);
          break;
        }
      }
      spans.add(
        TextSpan(
          text: display.substring(start, end),
          style: widget.style.copyWith(
            fontWeight: isBold ? FontWeight.bold : widget.style.fontWeight,
            color: isBold
                ? Theme.of(context).colorScheme.primary
                : widget.style.color,
            backgroundColor: bg,
          ),
        ),
      );
    }

    return SelectableText.rich(
      TextSpan(children: spans),
      textAlign: widget.textAlign,
      textDirection: TextDirection.rtl,
      contextMenuBuilder: (ctx, editableTextState) {
        final selection = editableTextState.textEditingValue.selection;
        if (selection.start < 0 || selection.isCollapsed) {
          return AdaptiveTextSelectionToolbar.editableText(
            editableTextState: editableTextState,
          );
        }
        return _HighlightToolbar(
          anchors: editableTextState.contextMenuAnchors,
          onPick: (colorIndex) {
            context.read<AppState>().addTextHighlight(
              widget.blockKey,
              selection.start,
              selection.end,
              colorIndex,
            );
            editableTextState.hideToolbar();
          },
          onClear: () {
            context.read<AppState>().removeTextHighlight(
              widget.blockKey,
              selection.start,
              selection.end,
            );
            editableTextState.hideToolbar();
          },
        );
      },
    );
  }
}

class _HighlightToolbar extends StatelessWidget {
  const _HighlightToolbar({
    required this.anchors,
    required this.onPick,
    required this.onClear,
  });

  final TextSelectionToolbarAnchors anchors;
  final void Function(int colorIndex) onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return AdaptiveTextSelectionToolbar(
      anchors: anchors,
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          elevation: 4,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < kHighlightColors.length; i++)
                    GestureDetector(
                      onTap: () => onPick(i),
                      child: Container(
                        width: 24,
                        height: 24,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: kHighlightColors[i],
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black12),
                        ),
                      ),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'إزالة التظليل',
                    icon: const Icon(Icons.format_color_reset, size: 20),
                    visualDensity: VisualDensity.compact,
                    onPressed: onClear,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
