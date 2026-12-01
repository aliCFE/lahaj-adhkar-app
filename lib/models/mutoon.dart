/// Content model for the "متون طالب العلم" reader: a [MutoonBlock] is one
/// typed unit of a book's content (heading, emphasised quote, paragraph,
/// footnote, divider, bullet list or section-number badge), as produced by
/// `mutoon_source/convert_to_blocks.py` from the manually-transcribed
/// source text and shipped as `assets/mutoon/text/<id>.json`.
library;

sealed class MutoonBlock {
  const MutoonBlock();

  factory MutoonBlock.fromJson(Map<String, dynamic> json) {
    switch (json['type'] as String) {
      case 'heading':
        return MutoonHeading(json['text'] as String);
      case 'bold':
        return MutoonEmphasis(json['text'] as String);
      case 'footnote':
        return MutoonFootnote(
          number: json['number'] as String,
          text: json['text'] as String,
        );
      case 'divider':
        return MutoonDivider(json['style'] as String);
      case 'bullets':
        return MutoonBullets((json['items'] as List).cast<String>());
      case 'section_number':
        return MutoonSectionNumber(json['number'] as String);
      case 'paragraph':
      default:
        return MutoonParagraph(json['text'] as String);
    }
  }
}

/// A structural title/label line (from `#`/`##`/`###`, or a `❖`/`❋`-labelled
/// line). Rendered right-aligned, bold, in the accent color.
class MutoonHeading extends MutoonBlock {
  final String text;
  const MutoonHeading(this.text);
}

/// A whole-line `**...**` emphasis — typically a matn/book title or a
/// quoted hadith/dua. Rendered centered, bold, in the accent color.
class MutoonEmphasis extends MutoonBlock {
  final String text;
  const MutoonEmphasis(this.text);
}

/// Normal flowing body text. May contain inline `**bold**` spans.
class MutoonParagraph extends MutoonBlock {
  final String text;
  const MutoonParagraph(this.text);
}

/// A small-print footnote line, numbered independently per source page.
class MutoonFootnote extends MutoonBlock {
  final String number;
  final String text;
  const MutoonFootnote({required this.number, required this.text});
}

/// `style` is `"section"` for a `❖ ❖ ❖` subsection break or `"matn"` for a
/// `❋ ❋ ❋` matn/book boundary.
class MutoonDivider extends MutoonBlock {
  final String style;
  const MutoonDivider(this.style);
}

/// A manuscript-citation list ("❋ النسخ المعتمَدة...") rendered as bullets.
class MutoonBullets extends MutoonBlock {
  final List<String> items;
  const MutoonBullets(this.items);
}

/// The `**[١]**`-style numbered-section badge used in تمهيدي.
class MutoonSectionNumber extends MutoonBlock {
  final String number;
  const MutoonSectionNumber(this.number);
}

/// Metadata for one of the 6 مستوى levels, in reading order.
class MutoonLevel {
  final String id;
  final String title;
  final String subtitle;
  final String pdfAsset;
  /// Asset path for the converted block JSON, or null if nothing has been
  /// transcribed for this level yet (PDF-only).
  final String? textAsset;
  /// For a partially-transcribed level: the PDF page to jump to right after
  /// the formatted text ends, and a short note shown there.
  final int? continuesAtPdfPage;

  const MutoonLevel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.pdfAsset,
    this.textAsset,
    this.continuesAtPdfPage,
  });

  bool get hasText => textAsset != null;
}
