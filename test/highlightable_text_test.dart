import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lahaj/state/app_state.dart';
import 'package:lahaj/widgets/highlightable_text.dart';

void main() {
  const text = 'هذه جملة طويلة فيها عدة كلمات متتالية للاختبار';
  const blockKey = 'test_block';
  const selStart = 4;
  const selEnd = 32;

  Finder targetEditable() => find.byWidgetPredicate(
    (w) => w is EditableText && w.controller.text == text,
  );

  Future<AppState> pumpReader(
    WidgetTester tester, {
    required bool inList,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final appState = await AppState.create();
    const style = TextStyle(fontSize: 20, height: 1.9);
    const target = HighlightableText(
      text: text,
      blockKey: blockKey,
      style: style,
    );

    Widget filler(int i, String label) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: HighlightableText(
        text: 'نص $label رقم $i يملأ القائمة حول الفقرة المستهدفة بكلام إضافي',
        blockKey: 'filler_$i',
        style: style,
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: appState,
        child: MaterialApp(
          home: Scaffold(
            body: inList
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      for (var i = 0; i < 3; i++) filler(i, 'سابق'),
                      target,
                      for (var i = 3; i < 6; i++) filler(i, 'لاحق'),
                    ],
                  )
                : const Center(child: target),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return appState;
  }

  Future<void> dragSelectAndHighlight(WidgetTester tester) async {
    final renderEditable = tester
        .state<EditableTextState>(targetEditable())
        .renderEditable;

    // "طويلة" starts at index 4 and "متتالية" ends at index 32 in [text] —
    // a genuine multi-word span, not a single word.
    final startOffset = renderEditable
        .getLocalRectForCaret(const TextPosition(offset: selStart))
        .center;
    final endOffset = renderEditable
        .getLocalRectForCaret(const TextPosition(offset: selEnd))
        .center;
    final topLeft = renderEditable.localToGlobal(Offset.zero);
    final startGlobal = topLeft + startOffset + const Offset(0, 10);
    final endGlobal = topLeft + endOffset + const Offset(0, 10);

    // Simulate the real mobile gesture: long-press to start a selection,
    // then drag to extend it across several words, then release — exactly
    // how a user picks a range before tapping a highlight color.
    final gesture = await tester.startGesture(startGlobal);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(endGlobal);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final editableState = tester.state<EditableTextState>(targetEditable());
    final selection = editableState.textEditingValue.selection;

    expect(
      selection.end - selection.start,
      greaterThan(5),
      reason:
          'the drag itself only produced a narrow selection: "${text.substring(selection.start, selection.end)}"',
    );

    // Show the custom toolbar exactly like contextMenuBuilder does, and tap
    // the first color swatch — same as the app's real onPick flow.
    editableState.showToolbar();
    await tester.pumpAndSettle();

    final swatch = find
        .byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).shape == BoxShape.circle,
        )
        .first;
    await tester.tap(swatch, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'drag-selecting multiple words and picking a color highlights the whole range (single block)',
    (tester) async {
      final appState = await pumpReader(tester, inList: false);
      await dragSelectAndHighlight(tester);

      final saved = appState.highlightsFor(blockKey);
      expect(saved, isNotEmpty, reason: 'no highlight was saved at all');
      final h = saved.first;
      expect(
        h.end - h.start,
        greaterThan(5),
        reason:
            'highlight only covers "${text.substring(h.start, h.end)}" instead of the whole drag range',
      );
    },
  );

  testWidgets(
    'right-clicking inside an existing drag selection to open the menu does not shrink it',
    (tester) async {
      await pumpReader(tester, inList: false);
      final renderEditable = tester
          .state<EditableTextState>(targetEditable())
          .renderEditable;

      final startOffset = renderEditable
          .getLocalRectForCaret(const TextPosition(offset: selStart))
          .center;
      final endOffset = renderEditable
          .getLocalRectForCaret(const TextPosition(offset: selEnd))
          .center;
      final midOffset = renderEditable
          .getLocalRectForCaret(TextPosition(offset: (selStart + selEnd) ~/ 2))
          .center;
      final topLeft = renderEditable.localToGlobal(Offset.zero);
      final startGlobal = topLeft + startOffset + const Offset(0, 10);
      final endGlobal = topLeft + endOffset + const Offset(0, 10);
      final midGlobal = topLeft + midOffset + const Offset(0, 10);

      final gesture = await tester.startGesture(startGlobal);
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.moveTo(endGlobal);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      final editableState = tester.state<EditableTextState>(targetEditable());
      final beforeRightClick = editableState.textEditingValue.selection;

      // Right-click (secondary tap) in the middle of the already-selected
      // range, the way a desktop user opens the highlight menu.
      final secondaryGesture = await tester.startGesture(
        midGlobal,
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await secondaryGesture.up();
      await tester.pumpAndSettle();

      final afterRightClick = editableState.textEditingValue.selection;
      expect(
        afterRightClick.start,
        beforeRightClick.start,
        reason: 'right-clicking inside the selection moved its start',
      );
      expect(
        afterRightClick.end,
        beforeRightClick.end,
        reason:
            'right-clicking inside the selection shrank it to "${text.substring(afterRightClick.start, afterRightClick.end)}"',
      );
    },
  );

  testWidgets(
    'drag-selecting multiple words inside a scrolling list of blocks still highlights the whole range',
    (tester) async {
      final appState = await pumpReader(tester, inList: true);
      await dragSelectAndHighlight(tester);

      final saved = appState.highlightsFor(blockKey);
      expect(saved, isNotEmpty, reason: 'no highlight was saved at all');
      final h = saved.first;
      expect(
        h.end - h.start,
        greaterThan(5),
        reason:
            'highlight only covers "${text.substring(h.start, h.end)}" instead of the whole drag range',
      );
      for (var i = 0; i < 6; i++) {
        expect(
          appState.highlightsFor('filler_$i'),
          isEmpty,
          reason: 'a neighboring block got highlighted instead',
        );
      }
    },
  );
}
