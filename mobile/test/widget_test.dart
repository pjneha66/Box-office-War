import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:box_office_war_native/services/game_controller.dart';
import 'package:box_office_war_native/ui/app_shell.dart';
import 'package:box_office_war_native/ui/start/start_screen.dart';
import 'package:box_office_war_native/ui/theme/app_theme.dart';
import 'package:box_office_war_native/ui/visuals/artwork_engine.dart';

void main() {
  testWidgets('App launches StartScreen cleanly', (WidgetTester tester) async {
    // Render StartScreen directly: BoxOfficeApp kicks off GameController.init(),
    // whose real file I/O never settles inside flutter_test's fake-async zone.
    final c = GameController()..ready = true;
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(BowColors.dark), home: StartScreen(controller: c)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('BOX OFFICE WAR'), findsOneWidget);
  });

  testWidgets('All 5 tabs & OTT Storefront render across 320/360/390/412 portraits and 900x700 tablet', (WidgetTester tester) async {
    final c = GameController();
    await c.startNewCareer(
      companyName: 'Test Studio',
      origin: CareerOrigin.conglomerate,
      difficulty: DifficultyLevel.normal,
      startYear: 2025,
      primaryMarketId: 'us_ca',
      seed: 'UI521',
    );

    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final sz in const [Size(320, 640), Size(360, 800), Size(390, 844), Size(412, 915)]) {
      tester.view.physicalSize = sz;
      await tester.pumpWidget(MaterialApp(theme: buildAppTheme(BowColors.dark), home: AppShell(controller: c)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      for (final label in ['Movies', 'OTT', 'Market', 'Company', 'Home']) {
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    // Exercise V70 4-tab OTT Console (Home / Content / Business / Assistant) + Storefront at 360px
    tester.view.physicalSize = const Size(360, 800);
    await tester.tap(find.text('OTT'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Content'), findsWidgets);
    expect(find.text('Business'), findsWidgets);
    expect(find.text('Assistant'), findsWidgets);
    await tester.tap(find.text('Content').hitTestable().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    for (final chip in ['Create', 'Productions', 'Calendar', 'Acquire', 'Library']) {
      final f = find.text(chip).hitTestable();
      if (f.evaluate().isNotEmpty) {
        await tester.tap(f.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
      }
    }
    await tester.tap(find.text('Business').hitTestable().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    for (final chip in ['Plans', 'Ads & Live', 'Competition', 'Markets']) {
      final f = find.text(chip).hitTestable();
      if (f.evaluate().isNotEmpty) {
        await tester.tap(f.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
      }
    }
    await tester.tap(find.text('Assistant').hitTestable().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Quick Setup'), findsWidgets);
    expect(find.text('Structured Directive (Assistant 3.0)'), findsWidgets);
    await tester.tap(find.text('Storefront'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    // Toggle Battery Saver & Artwork Quality in Company -> Settings
    await tester.tap(find.text('Company'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final empire = find.text('Empire');
    if (empire.evaluate().isNotEmpty) {
      await tester.tap(empire.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      for (final sec in ['Assistants', 'Tasks+', 'Creative', 'Games', 'Social', 'Cinemas', 'Corporate', 'IP & Eras', 'Intel', 'Analytics', 'Overview']) {
        final sf = find.text(sec).hitTestable();
        if (sf.evaluate().isNotEmpty) {
          await tester.tap(sf.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 80));
        }
      }
    }
    final settings = find.text('Settings');
    if (settings.evaluate().isNotEmpty) {
      await tester.tap(settings.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }
    c.toggleBatterySaver();
    c.setArtworkQuality('cinematic');
    expect(c.batterySaver, isTrue);
    expect(c.artworkQuality, 'cinematic');

    // Light theme toggle
    c.toggleTheme();
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(BowColors.light), home: AppShell(controller: c)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    // Tablet / landscape (900x700) switches to NavigationRail
    tester.view.physicalSize = const Size(900, 700);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.byType(NavigationRail), findsOneWidget);
    c.dispose();
  });

  test('ArtworkEngine LRU eviction, celebrity identity consistency & sim RNG isolation', () {
    final cache = ArtworkCache(maxEntries: 3);
    for (var i = 0; i < 5; i++) {
      cache.put('k$i', ArtworkEngine.resolveRecipe(title: 'Film $i', genreId: 'scifi', explicitSeed: i + 10));
    }
    expect(cache.length, 3);
    expect(cache.evictions, 2);

    final idA = CelebrityIdentity.derive(id: 42, name: 'Maya Kapoor', age: 31, isElite: true);
    final idB = CelebrityIdentity.derive(id: 42, name: 'Maya Kapoor', age: 31, isElite: true);
    expect(idA.seed, idB.seed);
    expect(idA.hairStyle, idB.hairStyle);
    expect(idA.skinColor, idB.skinColor);

    // Regenerating artwork never mutates bow_sim SeededRng
    final w1 = WorldFactory.createWorld(companyName: 'DetA', origin: CareerOrigin.establishedStudio, seed: 'ISO521');
    final w2 = WorldFactory.createWorld(companyName: 'DetA', origin: CareerOrigin.establishedStudio, seed: 'ISO521');
    ArtworkEngine.cache.clear();
    ArtworkEngine.resolveRecipe(title: 'Starlight', genreId: 'action', explicitSeed: 99);
    ArtworkEngine.resolveRecipe(title: 'Starlight', genreId: 'horror', explicitSeed: 100);
    WorldSimulation(w1).advanceDays(30, respectAutoPause: false);
    WorldSimulation(w2).advanceDays(30, respectAutoPause: false);
    expect(w1.rng.toJson(), w2.rng.toJson());
    expect(w1.playerCompany.cashM, w2.playerCompany.cashM);
  });
}
