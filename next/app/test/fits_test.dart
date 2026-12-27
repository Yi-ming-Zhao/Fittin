// Every main page on a small and a common phone, with text as it is and at 1.3 times, in
// both languages, looked at from top to bottom: nothing overflows (Flutter reports that as an
// error), every button is at least 48 px, and no button or heading is cut. The keys of the
// session, which are 56 px, are in `session_card_test.dart`.
@TestOn('vm')
library;

import 'package:fittin/app/state.dart';
import 'package:fittin/design/design.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// What says what a tap does, and what a part of a page is.
bool _says(Widget widget) =>
    widget is PrimaryButton ||
    widget is SecondaryButton ||
    widget is TextAction ||
    widget is SectionLabel ||
    widget is FittinSegmented ||
    widget is FittinTabBar;

void _expectWhole(WidgetTester tester, String where) {
  final words = find.descendant(of: find.byWidgetPredicate(_says), matching: find.byType(RichText));
  for (final element in words.evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '$where: “${paragraph.text.toPlainText()}” is cut',
    );
  }
}

void main() {
  setUpAll(loadFonts);

  for (final language in ['en', 'zh']) {
    for (final MapEntry(key: phone, value: size) in phones.entries) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('every main page fits: $language, $phone, text ×$scale', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final app = await Harness.start(tester, language: language, size: size);

          Future<void> look(String where) async {
            final lists = find
                .byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical)
                .hitTestable();
            final list = lists.evaluate().isEmpty
                ? null
                : tester.stateList<ScrollableState>(lists).first.position;
            for (var i = 0; i < 20; i++) {
              expectTargets(tester, where);
              _expectWhole(tester, where);
              if (list == null || list.pixels >= list.maxScrollExtent) break;
              list.jumpTo((list.pixels + size.height / 2).clamp(0, list.maxScrollExtent));
              await tester.pump();
            }
          }

          Future<void> back() async {
            app.state.navigator.currentState!.pop();
            await app.settle(frames: const Duration(milliseconds: 800));
          }

          /// The page behind [key] on the page that shows.
          Future<void> page(String key, {Future<void> Function()? then}) async {
            await app.show(find.byKey(Key(key)));
            await app.tap(find.byKey(Key(key)).first);
            await app.settle(frames: const Duration(milliseconds: 600));
            await look(key);
            await then?.call();
            await back();
          }

          const tabs = ['today', 'plans', 'ai', 'pr', 'body', 'me'];
          for (final tab in tabs) {
            await app.openTab(tab);
            await look('$tab, new');
          }
          await app.openTab('today');
          await app.startProgram();
          await app.finishDay();
          final home = await app.finishDay();
          for (final tab in tabs) {
            await app.openTab(tab);
            await look(tab);
          }

          await app.openTab('today');
          await page('recent-${home.id}');
          await app.openHistory();
          await app.settle(frames: const Duration(milliseconds: 600));
          await look('history');
          await back();
          await page('start-day');
          // The choice of exercises lies over the page.
          await page('free-training', then: back);

          await app.openTab('plans');
          final programs = (await tester.runAsync(app.core.programs))!;
          await page('plan-${programs.firstWhere((p) => p.active).id}');

          await app.openTab('pr');
          for (final key in [
            'lift-details',
            'open-volume',
            'open-muscles',
            'open-review',
            'open-days',
          ]) {
            await page(key);
          }

          app.state.openBodyPage(BodyTabPage.cardio);
          await app.openTab('body');
          await look('cardio');
          await page('cardio-import');
          await page('cardio-routes');

          await app.openTab('me');
          for (final key in [
            'me-gym',
            'me-exercises',
            'me-milestones',
            'me-look',
            'me-cardio',
            'me-guide',
          ]) {
            await page(key);
          }
          for (final key in ['me-assistant', 'me-backups', 'me-account', 'me-about']) {
            await page(key);
          }
          await page('me-data', then: () => page('import-tables'));
        });
      }
    }
  }
}
