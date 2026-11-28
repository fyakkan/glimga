import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glimga/features/suggestions/suggestions_controller.dart';
import 'package:glimga/features/suggestions/widgets/swipe_deck.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app_harness.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> pumpDeck(WidgetTester tester, List<(int, SwipeDirection)> swiped, {Widget? below}) async {
    final controller = SwipeDeckController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              SizedBox(
                width: 400,
                height: 500,
                child: SwipeDeck(
                  controller: controller,
                  count: 5,
                  onSwipe: (i, d) => swiped.add((i, d)),
                  builder: (_, i, _) => ColoredBox(key: Key('card-$i'), color: Colors.teal),
                ),
              ),
              below ?? const SizedBox(height: 1200),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('a short drag (25 % of the width) springs back', (tester) async {
    final swiped = <(int, SwipeDirection)>[];
    await pumpDeck(tester, swiped);
    // Slow drag (no fling): 0.25 * 800 px card width.
    await tester.timedDrag(find.byKey(const Key('card-0')), const Offset(200, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(swiped, isEmpty);
    expect(tester.getTopLeft(find.byKey(const Key('card-0'))).dx, 0);
  });

  testWidgets('dragging past ~40 % of the width swipes the card', (tester) async {
    final swiped = <(int, SwipeDirection)>[];
    await pumpDeck(tester, swiped);
    await tester.timedDrag(find.byKey(const Key('card-0')), const Offset(-340, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(swiped, [(0, SwipeDirection.left)]);
  });

  testWidgets('a fast short fling swipes the card', (tester) async {
    final swiped = <(int, SwipeDirection)>[];
    await pumpDeck(tester, swiped);
    await tester.fling(find.byKey(const Key('card-0')), const Offset(120, 0), 1500);
    await tester.pumpAndSettle();
    expect(swiped, [(0, SwipeDirection.right)]);
  });

  testWidgets('a mostly vertical drag on the card scrolls the page, not the card', (tester) async {
    final swiped = <(int, SwipeDirection)>[];
    await pumpDeck(tester, swiped);
    final before = tester.getTopLeft(find.byKey(const Key('card-0')));
    // 30 degrees off vertical.
    await tester.drag(find.byKey(const Key('card-0')), const Offset(-120, -210));
    await tester.pumpAndSettle();
    final after = tester.getTopLeft(find.byKey(const Key('card-0')));
    expect(swiped, isEmpty);
    expect(after.dx, before.dx, reason: 'card must not move sideways');
    expect(after.dy, lessThan(before.dy), reason: 'page scrolled');
  });

  testWidgets('a slightly diagonal swipe moves only the card, never the page', (tester) async {
    final swiped = <(int, SwipeDirection)>[];
    await pumpDeck(tester, swiped);
    final before = tester.getTopLeft(find.byKey(const Key('card-0')));
    // 25 degrees off horizontal.
    await tester.timedDrag(find.byKey(const Key('card-0')), const Offset(-380, 177), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(swiped, [(0, SwipeDirection.left)]);
    final next = tester.getTopLeft(find.byKey(const Key('card-1')));
    expect(next.dy, before.dy, reason: 'page did not scroll');
    expect(next.dx, 0, reason: 'next card sits centred');
  });

  testWidgets('Today: the Skip button swipes left; the drag label is plain text', (tester) async {
    final container = await pumpGlimga(tester, size: const Size(390, 844));
    final first = container.read(suggestionsProvider).value?.suggestions.first.id;
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    // No arrow icon on Skip.
    expect(find.descendant(of: find.byKey(const Key('deck-skip')), matching: find.byType(Icon)), findsNothing);

    final gesture = await tester.startGesture(tester.getCenter(find.byKey(Key('card-photo-$first'))));
    await gesture.moveBy(const Offset(-40, 0));
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    final label = find.byKey(const Key('card-swipe-label'));
    expect(label, findsOneWidget);
    expect(tester.widget<Text>(label).data, 'Skip');
    // Nothing box-like between the label and its centring: no background,
    // border or shadow box.
    final centre = find.ancestor(of: label, matching: find.byType(Center)).first;
    expect(find.descendant(of: centre, matching: find.byType(DecoratedBox)), findsNothing);
    expect(find.descendant(of: centre, matching: find.byType(Container)), findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('deck-skip')));
    await tester.pumpAndSettle();
    expect(container.read(savedProvider), isNot(contains(first)));
    expect(find.byKey(Key('card-photo-$first')), findsNothing);
  });
}
