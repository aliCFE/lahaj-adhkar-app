# -*- coding: utf-8 -*-
"""Convert a content_*.md file (either dialect used across sessions: plain
'#'/'##'/'###' Markdown headers with '(1)'/blockquote footnotes, or the
tamhidi-style '**bold**' whole-line headers with plain '(١) text' footnote
lines) into a canonical list of typed blocks, written as JSON for the
Flutter app to render directly (no markdown parsing at runtime).

Block shapes:
  {"type": "heading", "text": str}            -- structural title/label
  {"type": "bold", "text": str}                -- whole-line emphasis (quote/title)
  {"type": "paragraph", "text": str}           -- normal flowing body text
  {"type": "footnote", "number": str, "text": str}
  {"type": "divider", "style": "section"|"matn"}
  {"type": "bullets", "items": [str, ...]}
  {"type": "section_number", "number": str}
"""
import json
import re
import sys

ARABIC_DIGITS = "٠١٢٣٤٥٦٧٨٩"
DIGIT_CLASS = "0-9" + ARABIC_DIGITS

RE_HEADER = re.compile(r"^(#{1,3})\s*(.+?)\s*$")
RE_BOLD_LINE = re.compile(r"^\*\*(.+)\*\*$")
RE_SECTION_NUM = re.compile(r"^\[([%s]+)\]$" % DIGIT_CLASS)
RE_BLOCKQUOTE = re.compile(r"^\s*>\s*(.+?)\s*$")
RE_FOOTNOTE = re.compile(r"^\(\s*([%s]+)\s*\)\s*(.*)$" % DIGIT_CLASS)
RE_BULLET = re.compile(r"^ـ\s+(.+?)\s*$")
RE_LABEL_LINE = re.compile(r"^([❖❋])\s+(.+?)\s*$")


def is_divider_only(line: str) -> str | None:
    stripped = line.strip()
    if not stripped:
        return None
    compact = stripped.replace(" ", "")
    if compact and set(compact) == {"❖"}:
        return "section"
    if compact and set(compact) == {"❋"}:
        return "matn"
    return None


def convert(text: str) -> list[dict]:
    lines = text.split("\n")
    blocks: list[dict] = []
    i = 0
    n = len(lines)
    while i < n:
        raw = lines[i]
        line = raw.strip()

        if not line:
            i += 1
            continue

        divider_style = is_divider_only(line)
        if divider_style:
            blocks.append({"type": "divider", "style": divider_style})
            i += 1
            continue

        m = RE_HEADER.match(line)
        if m:
            blocks.append({"type": "heading", "text": m.group(2)})
            i += 1
            continue

        m = RE_BOLD_LINE.match(line)
        if m:
            inner = m.group(1)
            sm = RE_SECTION_NUM.match(inner)
            if sm:
                blocks.append({"type": "section_number", "number": sm.group(1)})
            else:
                blocks.append({"type": "bold", "text": inner})
            i += 1
            continue

        m = RE_LABEL_LINE.match(line)
        if m:
            blocks.append({"type": "heading", "text": line})
            i += 1
            continue

        # Footnote group: one or more footnote-shaped lines (direct or via
        # blockquote), allowing blank lines between them, until a
        # non-footnote non-blank line appears.
        candidate = line
        bq = RE_BLOCKQUOTE.match(line)
        if bq:
            candidate = bq.group(1)
        fm = RE_FOOTNOTE.match(candidate)
        if fm:
            j = i
            while j < n:
                cur = lines[j].strip()
                if not cur:
                    j += 1
                    continue
                cur_candidate = cur
                cur_bq = RE_BLOCKQUOTE.match(cur)
                if cur_bq:
                    cur_candidate = cur_bq.group(1)
                cur_fm = RE_FOOTNOTE.match(cur_candidate)
                if not cur_fm:
                    break
                blocks.append({
                    "type": "footnote",
                    "number": cur_fm.group(1),
                    "text": cur_fm.group(2).strip(),
                })
                j += 1
            i = j
            continue

        # Bullet group: one or more "ـ text" lines, allowing blank lines
        # between them, until a non-bullet non-blank line appears.
        bm = RE_BULLET.match(line)
        if bm:
            items = []
            j = i
            while j < n:
                cur = lines[j].strip()
                if not cur:
                    j += 1
                    continue
                cur_bm = RE_BULLET.match(cur)
                if not cur_bm:
                    break
                items.append(cur_bm.group(1))
                j += 1
            blocks.append({"type": "bullets", "items": items})
            i = j
            continue

        # Default: plain paragraph. Strip stray leading '# '-less markdown
        # artifacts are not expected here; keep text as-is.
        blocks.append({"type": "paragraph", "text": line})
        i += 1

    return blocks


if __name__ == "__main__":
    src_path = sys.argv[1]
    out_path = sys.argv[2]
    with open(src_path, "r", encoding="utf-8") as f:
        content = f.read()
    result = convert(content)
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(result, f, ensure_ascii=False, indent=1)
    print(f"{src_path}: {len(result)} blocks -> {out_path}")
