import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:box_office_war_native/app.dart';
import 'package:box_office_war_native/services/game_controller.dart';
import 'package:box_office_war_native/ui/app_shell.dart';
import 'package:box_office_war_native/ui/theme/app_theme.dart';

void main() {
  testWidgets('App launches StartScreen cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const BoxOfficeApp());
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('All 5 tabs render cleanly across 320/360/390/412 portraits and 900x700 tablet', (WidgetTester tester) async {
    final c = GameController();
    await c.startNewCareer(
      companyName: 'Test Studio',
      origin: CareerOrigin.conglomerate,
      difficulty: DifficultyLevel.normal,
      startYear: 2025,
      primaryMarketId: 'us_ca',
      seed: 'UI52',
    );

    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Check every required Android portrait resolution (§38)
    for (final sz in const [Size(320, 640), Size(360, 800), Size(390, 844), Size(412, 915)]) {
      tester.view.physicalSize = sz;
      await tester.pumpWidget(MaterialApp(theme: buildAppTheme(BowColors.dark), home: AppShell(controller: c)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      for (final label in ['Movies', 'OTT', 'Market', 'Company', 'Home']) {
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
      }
    }

    // Exercise redesigned OTT Console sub-tabs + Storefront at 360px
    tester.view.physicalSize = const Size(360, 800);
    await tester.tap(find.text('OTT'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    for (final sub in ['Content Studio', 'Productions', 'Programming', 'Library', 'Analytics', 'Finances']) {
      final f = find.text(sub);
      if (f.evaluate().isNotEmpty) {
        await tester.tap(f.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await tester.tap(find.text('Storefront'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Light theme toggle
    c.toggleTheme();
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(BowColors.light), home: AppShell(controller: c)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Tablet / landscape (900x700) switches to NavigationRail
    tester.view.physicalSize = const Size(900, 700);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(NavigationRail), findsOneWidget);
    c.dispose();
  });

  test('bow_sim package links and executes deterministically', () {
    final w = WorldFactory.createWorld(
      companyName: 'WidgetTest Pictures',
      origin: CareerOrigin.conglomerate,
      seed: 'CI50',
    );
    final sim = WorldSimulation(w);
    sim.advanceDays(30, respectAutoPause: false);
    expect(SaveValidator.isValid(w), isTrue);
    expect(w.playerPrimaryPlatform!.monthlyHistory, isNotEmpty);
  });
}
