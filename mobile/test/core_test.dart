import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:box_office_war_native/core/data.dart';
import 'package:box_office_war_native/core/engine.dart';
import 'package:box_office_war_native/core/models.dart';
import 'package:box_office_war_native/core/rules.dart';

void main() {
  group('GameRules', () {
    test('clamp and round1 behave at the edges', () {
      expect(GameRules.clamp(-5, 0, 10), 0);
      expect(GameRules.clamp(15, 0, 10), 10);
      expect(GameRules.clamp(4.5, 0, 10), 4.5);
      expect(GameRules.round1(12.345), 12.3);
      expect(GameRules.round1(-0.06), -0.1);
    });

    test('studio rentals use the 53% domestic share', () {
      expect(GameRules.rentals(100), 53.0);
      expect(GameRules.rentals(100, 1.1), closeTo(58.3, 0.001));
      expect(GameRules.rentals(0), 0);
      expect(GameRules.rentals(double.nan), 0);
    });

    test('breakeven divides total cost by worldwide share', () {
      expect(GameRules.breakeven(30, 15), closeTo(93.75, 0.0001));
      expect(GameRules.breakeven(20, 5, 0.5), 50);
    });

    test('opening and legs stay inside their guard rails', () {
      expect(GameRules.openingClamp(0.01), GameRules.openingMin);
      expect(GameRules.openingClamp(9999), GameRules.openingMax);
      expect(GameRules.openingClamp(42), 42);
      final legs = GameRules.legs(const LegsInput(qualityOverall: 80, audienceScore: 85));
      expect(legs, inInclusiveRange(GameRules.legsMin, GameRules.legsMax));
      final weak = GameRules.legs(const LegsInput(qualityOverall: 20, audienceScore: 25));
      expect(weak, inInclusiveRange(GameRules.legsMin, GameRules.legsMax));
      expect(legs, greaterThan(weak));
    });

    test('ledger excludes financing by default', () {
      final tx = {'tickets': 40.0, 'marketing': -5.0, 'financing': 20.0};
      expect(GameRules.netLedger(tx), 35.0);
      expect(GameRules.netLedger(tx, exclude: {}), 55.0);
      expect(GameRules.netLedger({'tickets': double.infinity}), 0);
    });

    test('holiday lift and piracy damage are applied to gross', () {
      expect(GameRules.holidayGross(20, true), closeTo(23.6, 0.0001));
      expect(GameRules.holidayGross(20, false), 20);
      expect(GameRules.piracyGross(100, 20, 0.15), closeTo(97.0, 0.0001));
    });
  });

  group('GameEngine', () {
    test('a new studio bootstraps talent, scripts, rivals and a board', () {
      final g = GameEngine.createGame(name: 'Test Pictures', rng: Random(7));
      expect(g.studioName, 'Test Pictures');
      expect(g.ideas, isNotEmpty);
      expect(g.talent.where((t) => t.role == 'director'), isNotEmpty);
      expect(g.talent.where((t) => t.role == 'actor').length, greaterThanOrEqualTo(2));
      expect(g.rivals, hasLength(3));
      expect(g.board, hasLength(3));
      expect(g.cash, greaterThan(0));
    });

    test('greenlight, produce, release and serialize a picture', () {
      final g = GameEngine.createGame(name: 'Test Pictures', rng: Random(7));
      final e = GameEngine(g, rng: Random(11));
      final idea = g.ideas.firstWhere((i) => i.scale == 'indie', orElse: () => g.ideas.first);
      final scale = GameData.scale(idea.scale);
      if (!idea.owned) {
        expect(e.optionIdea(idea.id), '');
      }
      final director = g.talent.firstWhere((t) => t.role == 'director');
      final writer = g.talent.firstWhere((t) => t.role == 'writer');
      final producer = g.talent.firstWhere((t) => t.role == 'producer');
      final actors = g.talent.where((t) => t.role == 'actor').take(2).map((t) => t.id).toList();
      final budget = scale.bDefault;
      final req = GreenlightRequest(
        ideaId: idea.id,
        title: 'Test Feature',
        budget: budget,
        marketing: e.recommendedMarketing(budget, idea.scale),
        directorId: director.id,
        writerId: writer.id,
        producerId: producer.id,
        castIds: actors,
      );
      final err = e.greenlight(req);
      expect(err, '', reason: 'greenlight refused: $err');
      expect(g.projects, hasLength(1));
      final p = g.projects.first;
      expect(p.budget0, closeTo(budget, 0.05));
      expect(p.awareness, 0);

      // Advance until the picture is finished, then date and release it.
      var guard = 0;
      while (!p.isReady && guard < 40) {
        e.advanceWeeks(1);
        guard++;
      }
      expect(p.isReady, isTrue, reason: 'picture did not finish in 40 weeks');
      final dateErr = e.scheduleRelease(p.id, g.week + 1);
      expect(dateErr, '', reason: 'schedule refused: $dateErr');
      e.advanceWeeks(2);
      expect(g.films, isNotEmpty, reason: 'scheduled picture did not reach theatres');
      final film = g.films.last;
      expect(film.title, 'Test Feature');
      expect(film.weeksOut, greaterThanOrEqualTo(1));

      // Live save round trip keeps the new fields and the whole state.
      final raw = g.toJsonString();
      final restored = GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      expect(restored.studioName, g.studioName);
      expect(restored.week, g.week);
      expect(restored.cash, closeTo(g.cash, 0.0001));
      expect(restored.films.length, g.films.length);
      expect(restored.films.last.awardsCampaign, isFalse);
      expect(restored.activeProjects.length, g.activeProjects.length);
    });

    test('a 30 week run keeps cash finite and records history', () {
      final g = GameEngine.createGame(name: 'Long Run', rng: Random(3));
      final e = GameEngine(g, rng: Random(5));
      e.advanceWeeks(30);
      expect(g.week, 31);
      expect(g.cash.isFinite, isTrue);
      expect(g.debt.isFinite, isTrue);
      expect(g.txHistory, isNotEmpty);
      expect(g.news, isNotEmpty);
      expect(e.cashForecast(12).length, greaterThanOrEqualTo(12));
    });
  });
}
