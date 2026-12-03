import 'package:chahut/main.dart';
import 'package:chahut/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('from the home screen to a few cards', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    // The bomb animates forever, which would keep pumpAndSettle busy.
    state.updateSettings(state.settings.copyWith(bomb: false));

    await tester.pumpWidget(ChahutApp(state: state));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle partie'), findsOneWidget);

    await tester.tap(find.text('Nouvelle partie'));
    await tester.pumpAndSettle();
    expect(find.text('Qui joue ?'), findsOneWidget);

    await tester.tap(find.text('Choisir le mode'));
    await tester.pumpAndSettle();
    expect(find.text('Quelle soirée ?'), findsOneWidget);

    await tester.tap(find.text('Entre amis'));
    await tester.pumpAndSettle();
    expect(find.text('Les règles'), findsOneWidget);
    expect(find.text('Mode Entre amis'), findsOneWidget);
    // The mode turns the bomb on; its endless animation would block pumpAndSettle.
    state.updateSettings(state.settings.copyWith(bomb: false));
    await tester.pumpAndSettle();

    await tester.tap(find.text("C'est parti"));
    await tester.pumpAndSettle();
    expect(find.text('Carte suivante'), findsOneWidget);
    expect(state.game, isNotNull);

    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Carte suivante'));
      await tester.pumpAndSettle();
    }
    expect(state.game!.drawn, greaterThanOrEqualTo(5));
    expect(tester.takeException(), isNull);
  });
}
