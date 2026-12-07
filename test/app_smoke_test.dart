import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:multipos/app/app.dart';
import 'package:multipos/core/data/app_store.dart';
import 'package:provider/provider.dart';

void main() {
  late Directory directory;
  late AppStore store;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('multipos_smoke_test');
    Hive.init(directory.path);
  });

  setUp(() async {
    store = await AppStore.open(initializeHive: false);
    await store.resetAll();
  });

  tearDown(() async {
    await Hive.close();
  });

  tearDownAll(() async {
    await Hive.deleteFromDisk();
    await directory.delete(recursive: true);
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    required Size size,
    ThemeMode mode = ThemeMode.light,
  }) async {
    await tester.runAsync(() => store.setThemeMode(mode));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppStore>.value(
        value: store,
        child: const MultiPosApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> visitBranches(WidgetTester tester) async {
    expect(find.text('Quick actions'), findsOneWidget);

    final navigation = find.byWidgetPredicate(
      (widget) => widget is NavigationBar || widget is NavigationRail,
    );
    final markers = <String, Finder>{
      'Register': find.textContaining('Tap a product to add it to the order'),
      'Products': find.text('Search the catalogue'),
      'Reports': find.byTooltip('Export PDF'),
      'More': find.textContaining('Store setup, data and app info'),
    };

    for (final entry in markers.entries) {
      await tester.tap(
        find.descendant(of: navigation, matching: find.text(entry.key)),
      );
      await tester.pumpAndSettle();
      expect(
        entry.value,
        findsWidgets,
        reason: 'Expected the ${entry.key} branch to render.',
      );
    }
  }

  testWidgets('all branches open on a phone in light mode', (tester) async {
    await pumpApp(tester, size: const Size(420, 900));
    await visitBranches(tester);
  });

  testWidgets('all branches open on a phone in dark mode', (tester) async {
    await pumpApp(
      tester,
      size: const Size(360, 800),
      mode: ThemeMode.dark,
    );
    await visitBranches(tester);
  });

  testWidgets('all branches open on a desktop width', (tester) async {
    await pumpApp(tester, size: const Size(1280, 900));
    await visitBranches(tester);
  });

  testWidgets('sample data lays out on a small phone', (tester) async {
    await pumpApp(tester, size: const Size(360, 780));
    await tester.runAsync(() => store.loadSampleData());
    await tester.pumpAndSettle();
    await visitBranches(tester);
  });
}
