import 'dart:convert';

import 'package:chahut/game/engine.dart';
import 'package:chahut/game/models.dart';
import 'package:chahut/online/connection.dart';
import 'package:chahut/online/table.dart';
import 'package:chahut/online/tally.dart';
import 'package:flutter_test/flutter_test.dart';

DrawnCard card(String type, {List<String> names = const ['Léa', 'Tom']}) => DrawnCard(
      type: type,
      packId: 'apero',
      text: 'Carte de test',
      number: 1,
      reader: 'Léa',
      names: names,
    );

const words = PenaltyWords.gorgees;

void main() {
  group('tally', () {
    test('vote: the most designated takes 2', () {
      final r = tally(card(CardType.vote), {'Léa': 'Tom', 'Tom': 'Karim', 'Karim': 'Tom'}, words);
      expect(r.penalties, {'Tom': 2});
      expect(r.lines.last, 'Tom boit 2 gorgées.');
    });

    test('vote: a tie punishes both', () {
      final r = tally(card(CardType.vote), {'Léa': 'Tom', 'Tom': 'Léa'}, words);
      expect(r.penalties, {'Tom': 2, 'Léa': 2});
      expect(r.lines.last, contains('boivent 2 gorgées'));
    });

    test('tribunal: guilty majority punishes the accused', () {
      final r = tally(card(CardType.trial), {'A': 'guilty', 'B': 'guilty', 'C': 'innocent'}, words);
      expect(r.penalties, {'Léa': 3});
    });

    test('tribunal: acquittal punishes the accusers', () {
      final r = tally(card(CardType.trial), {'A': 'guilty', 'B': 'innocent', 'C': 'innocent'}, words);
      expect(r.penalties, {'A': 1});
    });

    test('would rather: the minority takes 2, ties and unanimity spare everyone', () {
      expect(
        tally(card(CardType.wouldRather), {'A1': 'A', 'B1': 'B', 'B2': 'B'}, words).penalties,
        {'A1': 2},
      );
      expect(tally(card(CardType.wouldRather), {'x': 'A', 'y': 'B'}, words).penalties, isEmpty);
      expect(tally(card(CardType.wouldRather), {'x': 'A', 'y': 'A'}, words).penalties, isEmpty);
    });

    test('eyes closed stays anonymous', () {
      final r = tally(card(CardType.eyesClosed), {'Léa': 'yes', 'Tom': 'no', 'Karim': 'yes'}, words);
      expect(r.penalties, isEmpty);
      expect(r.lines.single, '2 sur 3 ont répondu oui.');
      expect(r.lines.single.contains('Léa'), isFalse);
    });

    test('never have I ever: confessions take 1', () {
      final r = tally(card(CardType.neverHave), {'Léa': 'yes', 'Tom': 'no'}, PenaltyWords.squats);
      expect(r.penalties, {'Léa': 1});
      expect(r.lines.single, 'Léa fait 1 squat.');
    });

    test('other cards need no answer', () {
      expect(AnswerKind.of(CardType.dare), isNull);
      expect(tally(card(CardType.dare), {'Léa': 'yes'}, words).lines, isEmpty);
    });

    test('options match the kinds', () {
      expect(answerOptions(AnswerKind.player, ['Léa', 'Tom']).map((o) => o.value), ['Léa', 'Tom']);
      expect(answerOptions(AnswerKind.ab, const []).map((o) => o.value), ['A', 'B']);
      expect(answerOptions(AnswerKind.verdict, const []).map((o) => o.value), ['guilty', 'innocent']);
    });
  });

  test('table state survives a JSON round trip', () {
    final table = TableState(
      phase: TablePhase.play,
      code: 'KXQM',
      hostName: 'Inès',
      players: const [
        TablePlayer(name: 'Inès', host: true),
        TablePlayer(name: 'Tom', online: false),
        TablePlayer(name: 'Sofia', phone: false, online: false),
      ],
      mode: PenaltyMode.points,
      seq: 12,
      card: card(CardType.wouldRather),
      drawn: 11,
      limit: 50,
      rules: const [TableRule('Interdit de dire oui', 3)],
      answered: const ['Inès'],
      revealed: true,
      result: const ['A : 1 · B : 0'],
      scores: const {'Inès': 2, 'Tom': 0},
      bomb: const BombState(holder: 'Tom', lit: true),
    );
    final back = TableState.fromJson(jsonDecode(jsonEncode(table.toJson())) as Map<String, dynamic>);
    expect(back.phase, TablePhase.play);
    expect(back.code, 'KXQM');
    expect(back.players.map((p) => p.name), ['Inès', 'Tom', 'Sofia']);
    expect(back.voters, ['Inès', 'Tom']);
    expect(back.mode, PenaltyMode.points);
    expect(back.seq, 12);
    expect(back.card?.type, CardType.wouldRather);
    expect(back.rules.single.left, 3);
    expect(back.revealed, isTrue);
    expect(back.scores, {'Inès': 2, 'Tom': 0});
    expect(back.bomb.holder, 'Tom');
    expect(back.bomb.lit, isTrue);
  });

  test('server addresses are normalised', () {
    expect(serverUri('chahut.example.com').toString(), 'wss://chahut.example.com/ws');
    expect(serverUri('https://chahut.example.com').toString(), 'wss://chahut.example.com/ws');
    expect(serverUri('http://192.168.1.10:8080').toString(), 'ws://192.168.1.10:8080/ws');
    expect(serverUri('wss://x.fr/ws').toString(), 'wss://x.fr/ws');
    expect(serverUri(''), isNull);
  });
}
