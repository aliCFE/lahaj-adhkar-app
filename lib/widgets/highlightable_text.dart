import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

enum SpanKind { bold, honorific, quote, link }

/// Arabic diacritics (tashkeel) that may appear between the letters of a
/// phrase in the source text; a tolerant match allows any number of these
/// between every letter so e.g. "صلى الله عليه وسلم" still matches whether
/// or not it carries full tashkeel.
String _tashkeelTolerant(String phrase) {
  const diacritics = r'[ً-ٰٟ]*';
  return phrase.split('').map(RegExp.escape).join(diacritics);
}

final RegExp _honorificPattern = RegExp(
  [
    'صلى${_tashkeelTolerant(' الله عليه وسلم')}',
    'صلى${_tashkeelTolerant(' الله عليه وآله وسلم')}',
    'ﷺ', // ﷺ ligature
    'رضي${_tashkeelTolerant(' الله عنه')}',
    'رضي${_tashkeelTolerant(' الله عنها')}',
    'رضي${_tashkeelTolerant(' الله عنهما')}',
    'رضي${_tashkeelTolerant(' الله عنهم')}',
    'رحمه${_tashkeelTolerant(' الله')}',
    'رحمها${_tashkeelTolerant(' الله')}',
    'رحمهم${_tashkeelTolerant(' الله')}',
    'سبحانه${_tashkeelTolerant(' وتعالى')}',
    _tashkeelTolerant('عز وجل'),
    _tashkeelTolerant('جل جلاله'),
    'عليه${_tashkeelTolerant(' السلام')}',
    'عليها${_tashkeelTolerant(' السلام')}',
    'عليهما${_tashkeelTolerant(' السلام')}',
    'عليهم${_tashkeelTolerant(' السلام')}',
  ].join('|'),
);

final RegExp _quotePattern = RegExp('«[^»]+»');

/// Bare web links appearing in plain text (e.g. "www.mottoon.com"), with or
/// without a scheme, so they can be rendered as tappable text instead of
/// inert characters.
final RegExp _urlPattern = RegExp(
  r'(https?:\/\/)?(www\.)[a-zA-Z0-9\-]+(\.[a-zA-Z0-9\-]+)+(\/[^\s)»]*)?',
);

/// Opens [rawUrl] in an external browser, adding an `https://` scheme if the
/// source text omitted one (e.g. "www.mottoon.com").
Future<void> _openLink(String rawUrl) {
  final withScheme = rawUrl.startsWith('http') ? rawUrl : 'https://$rawUrl';
  return launchUrl(Uri.parse(withScheme), mode: LaunchMode.externalApplication);
}

/// Strips `**bold**` markers out of [raw] and returns the plain display
/// text alongside categorized sub-ranges (in display-text coordinates) for
/// bold spans, honorific phrases (صلى الله عليه وسلم، رضي الله عنه...), and
/// quoted hadith/matn text (داخل «»), so the rest of the pipeline (selection
/// offsets, saved highlights) always works against the text the user
/// actually sees.
(String, List<(int, int, SpanKind)>) parseInlineSpans(String raw) {
  final pattern = RegExp(r'\*\*(.+?)\*\*');
  final buffer = StringBuffer();
  final spans = <(int, int, SpanKind)>[];
  var last = 0;
  for (final m in pattern.allMatches(raw)) {
    buffer.write(raw.substring(last, m.start));
    final start = buffer.length;
    buffer.write(m.group(1));
    spans.add((start, buffer.length, SpanKind.bold));
    last = m.end;
  }
  buffer.write(raw.substring(last));
  final display = buffer.toString();

  for (final m in _quotePattern.allMatches(display)) {
    spans.add((m.start, m.end, SpanKind.quote));
  }
  for (final m in _honorificPattern.allMatches(display)) {
    spans.add((m.start, m.end, SpanKind.honorific));
  }
  for (final m in _urlPattern.allMatches(display)) {
    spans.add((m.start, m.end, SpanKind.link));
  }

  return (display, spans);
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
  // Parsing (regex over **bold**/honorific phrases/«quotes») is pure
  // function of widget.text, so it's done once per block instead of on
  // every rebuild — this list has hundreds of blocks, and re-running
  // several regexes per block on every unrelated AppState change (dark
  // mode, text-scale, a highlight in a *different* block, ...) was the
  // main cause of the reader feeling heavy.
  late (String, List<(int, int, SpanKind)>) _parsed;

  // One recognizer per detected link span (keyed by its start offset), kept
  // alive across rebuilds — SelectableText.rich needs the same recognizer
  // instance passed to the same text range, and each one must be disposed
  // explicitly since it isn't owned by any widget.
  final Map<int, TapGestureRecognizer> _linkRecognizers = {};

  @override
  void initState() {
    super.initState();
    _setParsed(parseInlineSpans(widget.text));
  }

  void _setParsed((String, List<(int, int, SpanKind)>) parsed) {
    for (final r in _linkRecognizers.values) {
      r.dispose();
    }
    _linkRecognizers.clear();
    _parsed = parsed;
    final (display, spans) = parsed;
    for (final s in spans) {
      if (s.$3 == SpanKind.link) {
        final url = display.substring(s.$1, s.$2);
        _linkRecognizers[s.$1] = TapGestureRecognizer()..onTap = () => _openLink(url);
      }
    }
  }

  // The range the toolbar should act on. While the toolbar is open, a
  // stray re-selection of a single word can land on the live text — a
  // mobile browser's "ghost click" synthesized after lifting the finger
  // that ended the drag, or (reproduced directly in a desktop browser)
  // right-clicking inside an existing selection re-triggering a
  // select-word-at-point. Either shrinks editableTextState's *live*
  // selection to one word after the user already dragged out a wider
  // range, so contextMenuBuilder keeps the widest non-collapsed selection
  // it has seen since the toolbar opened instead of trusting whatever is
  // live at the moment a color gets tapped.
  TextSelection? _toolbarSelection;

  @override
  void didUpdateWidget(covariant HighlightableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _setParsed(parseInlineSpans(widget.text));
    }
  }

  @override
  void dispose() {
    for (final r in _linkRecognizers.values) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Selector (not watch) + TextHighlight's value equality means this
    // widget only rebuilds when ITS OWN highlights actually change, not on
    // every AppState notification elsewhere in the app.
    final highlights = context.select<AppState, List<TextHighlight>>(
      (a) => a.highlightsFor(widget.blockKey),
    );
    final (display, inlineSpans) = _parsed;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alpha = isDark ? kHighlightTextAlphaDark : kHighlightTextAlphaLight;
    final honorificColor = kHonorificColor(context);
    final quoteColor = kQuoteColor(context);
    final primaryColor = Theme.of(context).colorScheme.primary;

    final boundaries = <int>{0, display.length};
    for (final s in inlineSpans) {
      boundaries.add(s.$1);
      boundaries.add(s.$2);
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
      final kinds = inlineSpans
          .where((s) => s.$1 <= start && s.$2 >= end)
          .map((s) => s.$3)
          .toSet();
      final isBold = kinds.contains(SpanKind.bold);
      final isLink = kinds.contains(SpanKind.link);
      // Priority when spans overlap (e.g. a صلى الله عليه وسلم inside a
      // quoted hadith): honorific > quote > link > bold's own accent color.
      Color? color;
      if (kinds.contains(SpanKind.honorific)) {
        color = honorificColor;
      } else if (kinds.contains(SpanKind.quote)) {
        color = quoteColor;
      } else if (isLink) {
        color = primaryColor;
      } else if (isBold) {
        color = primaryColor;
      }
      Color? bg;
      for (final h in highlights) {
        if (h.start <= start && h.end >= end) {
          bg = kHighlightColors[h.colorIndex].withValues(alpha: alpha);
          break;
        }
      }
      GestureRecognizer? recognizer;
      if (isLink) {
        for (final s in inlineSpans) {
          if (s.$3 == SpanKind.link && s.$1 <= start && s.$2 >= end) {
            recognizer = _linkRecognizers[s.$1];
            break;
          }
        }
      }
      spans.add(
        TextSpan(
          text: display.substring(start, end),
          style: widget.style.copyWith(
            fontWeight: isBold ? FontWeight.bold : widget.style.fontWeight,
            color: color ?? widget.style.color,
            decoration: isLink ? TextDecoration.underline : null,
            decorationColor: isLink ? primaryColor : null,
            backgroundColor: bg,
          ),
          recognizer: recognizer,
        ),
      );
    }

    return SelectableText.rich(
      TextSpan(children: spans),
      textAlign: widget.textAlign,
      textDirection: TextDirection.rtl,
      onSelectionChanged: (selection, cause) {
        context.read<AppState>().reportSelectionChange(widget.blockKey, selection);
      },
      contextMenuBuilder: (ctx, editableTextState) {
        final liveSelection = editableTextState.textEditingValue.selection;
        if (liveSelection.start < 0 || liveSelection.isCollapsed) {
          // A genuinely collapsed/cleared selection means the toolbar is
          // closed or about to be; drop whatever we'd frozen so the next
          // open starts fresh instead of reusing a stale range.
          _toolbarSelection = null;
          return AdaptiveTextSelectionToolbar.editableText(
            editableTextState: editableTextState,
          );
        }
        final frozen = _toolbarSelection;
        final selection =
            (frozen != null &&
                !frozen.isCollapsed &&
                (frozen.end - frozen.start) >= (liveSelection.end - liveSelection.start))
            ? frozen
            : liveSelection;
        _toolbarSelection = selection;
        return _HighlightToolbar(
          anchors: editableTextState.contextMenuAnchors,
          onPick: (colorIndex) {
            context.read<AppState>().addTextHighlight(
              widget.blockKey,
              selection.start,
              selection.end,
              colorIndex,
            );
            _toolbarSelection = null;
            context.read<AppState>().clearActiveHighlightSelection();
            editableTextState.hideToolbar();
          },
          onClear: () {
            context.read<AppState>().removeTextHighlight(
              widget.blockKey,
              selection.start,
              selection.end,
            );
            _toolbarSelection = null;
            context.read<AppState>().clearActiveHighlightSelection();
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
