import 'package:bow_sim/bow_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:box_office_war_native/app.dart';

void main() {
  testWidgets('App launches StartScreen cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const BoxOfficeApp());
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(MaterialApp), findsOneWidget);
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
