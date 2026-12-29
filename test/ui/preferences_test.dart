import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:todo_app/data/db.dart';
import 'package:todo_app/main.dart';
import 'package:todo_app/state/providers.dart';
import 'package:todo_app/ui/widgets/label_filter_bar.dart';

import 'harness.dart';

/// Starts the app on [db] with [prefs], as main does after a restart.
Future<void> launch(
  WidgetTester tester,
  AppDatabase db,
  SharedPreferences prefs,
) async {
  tester.view.physicalSize = compactSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      // A new scope each launch, as after restarting the app.
      key: UniqueKey(),
      overrides: [
        databaseProvider.overrideWithValue(db),
        preferencesProvider.overrideWithValue(prefs),
      ],
      child: const TodoApp(),
    ),
  );
  await settle(tester);
}

void main() {
  testWidgets('hiding completed tasks is remembered after a restart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
    final db = memoryDb();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await db.close();
    });
    await tester.runAsync(() async {
      final today = await groupId(db, 'Today');
      final id = await db.tasksDao.createTask(title: 'Done', groupId: today);
      await db.tasksDao.setCompleted(id, true);
      await db.tasksDao.createTask(title: 'Open', groupId: today);
    });

    await launch(tester, db, prefs);
    expect(find.text('Done'), findsOneWidget);
    await tester.tap(find.byTooltip('Menu'));
    await settle(tester);
    await tester.tap(
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Show completed'),
    );
    await settle(tester);
    expect(find.text('Done'), findsNothing);

    await launch(tester, db, prefs);
    expect(find.text('Done'), findsNothing);
    expect(find.text('Open'), findsOneWidget);
    expect(prefs.getBool('show_completed'), isFalse);
  });

  testWidgets('label filter chips wrap instead of scrolling off screen', (
    tester,
  ) async {
    final ids = <String>[];
    await pumpApp(
      tester,
      compactSize,
      seed: (db) async {
        for (final name in ['Garden', 'Car', 'Kids', 'Bills', 'Gym', 'Shop']) {
          ids.add(await db.labelsDao.createLabel(name, 0xFF00897B));
        }
      },
    );
    final rects = [
      for (final id in ids) tester.getRect(find.byKey(ValueKey('filter-$id'))),
    ];
    for (final r in rects) {
      expect(r.right, lessThanOrEqualTo(compactSize.width));
    }
    expect(rects.map((r) => r.top).toSet().length, greaterThan(1));
  });

  testWidgets('many labels never crowd out the task list', (tester) async {
    await pumpApp(
      tester,
      compactSize,
      seed: (db) async {
        for (var i = 0; i < 30; i++) {
          await db.labelsDao.createLabel('Label number $i', 0xFF00897B);
        }
      },
    );
    final bar = tester.getRect(find.byType(LabelFilterBar));
    expect(bar.height, lessThanOrEqualTo(compactSize.height / 4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape with the keyboard up does not overflow', (
    tester,
  ) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    addTearDown(tester.view.resetViewInsets);
    await pumpApp(
      tester,
      const Size(760, 360),
      seed: (db) async {
        for (var i = 0; i < 12; i++) {
          await db.labelsDao.createLabel('Label $i', 0xFF00897B);
        }
      },
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('quick-add')), findsOneWidget);
    // Filtering stays as it was; only the chips and list bar step aside.
    expect(find.byType(LabelFilterBar), findsNothing);
  });
}
