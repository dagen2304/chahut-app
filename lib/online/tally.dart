/// How players answer a card on their own phone, and what the answers mean.
/// Pure Dart: shared by the host and the tests.
library;

import '../game/engine.dart';
import '../game/models.dart';

class AnswerKind {
  /// Vote for a player.
  static const player = 'player';

  /// Guilty or not guilty (Tribunal).
  static const verdict = 'verdict';

  /// A or B (Tu préfères).
  static const ab = 'ab';

  /// Anonymous yes or no (Yeux fermés).
  static const secret = 'secret';

  /// "I did it" or not (Je n'ai jamais), names are shown.
  static const confess = 'confess';

  static const _byCardType = <String, String>{
    CardType.vote: player,
    CardType.trial: verdict,
    CardType.wouldRather: ab,
    CardType.eyesClosed: secret,
    CardType.neverHave: confess,
  };

  static String? of(String cardType) => _byCardType[cardType];

  static const _prompts = <String, String>{
    player: 'Vote en secret',
    verdict: 'Ton verdict',
    ab: 'A ou B ?',
    secret: 'Inutile de fermer les yeux : réponds en secret',
    confess: 'Et toi ?',
  };

  static String prompt(String kind) => _prompts[kind] ?? '';
}

class AnswerOption {
  final String value;
  final String label;

  const AnswerOption(this.value, this.label);
}

List<AnswerOption> answerOptions(String kind, List<String> players) {
  if (kind == AnswerKind.player) {
    return players.map((p) => AnswerOption(p, p)).toList();
  }
  if (kind == AnswerKind.verdict) {
    return const [AnswerOption('guilty', 'Coupable'), AnswerOption('innocent', 'Innocent')];
  }
  if (kind == AnswerKind.ab) {
    return const [AnswerOption('A', 'A'), AnswerOption('B', 'B')];
  }
  if (kind == AnswerKind.secret) {
    return const [AnswerOption('yes', 'Oui'), AnswerOption('no', 'Non')];
  }
  if (kind == AnswerKind.confess) {
    return const [AnswerOption('yes', "Je l'ai fait"), AnswerOption('no', 'Jamais')];
  }
  return const [];
}

class TallyResult {
  final List<String> lines;

  /// Penalties to add, by player name.
  final Map<String, int> penalties;

  const TallyResult(this.lines, this.penalties);
}

String _list(List<String> names) {
  if (names.length <= 1) return names.join();
  return '${names.sublist(0, names.length - 1).join(', ')} et ${names.last}';
}

String _verb(List<String> names, PenaltyWords words) =>
    names.length > 1 ? words.plural : words.third;

/// Turns the answers ([votes]: voter name -> value) into result lines and
/// penalties. Amounts match the footers the engine prints on the cards.
TallyResult tally(DrawnCard card, Map<String, String> votes, PenaltyWords words) {
  final kind = AnswerKind.of(card.type);
  if (kind == null) return const TallyResult([], {});
  if (votes.isEmpty) return const TallyResult(['Personne n’a répondu.'], {});

  if (kind == AnswerKind.player) {
    final counts = <String, int>{};
    for (final v in votes.values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final best = sorted.first.value;
    final top = sorted.where((e) => e.value == best).map((e) => e.key).toList();
    final lines = sorted
        .take(4)
        .map((e) => '${e.key} : ${e.value} vote${e.value > 1 ? 's' : ''}')
        .toList();
    lines.add('${_list(top)} ${_verb(top, words)} ${words.qty(2)}.');
    return TallyResult(lines, {for (final p in top) p: 2});
  }

  if (kind == AnswerKind.verdict) {
    final accused = card.names.isNotEmpty ? card.names.first : '';
    final accusers = votes.entries.where((e) => e.value == 'guilty').map((e) => e.key).toList();
    final guilty = accusers.length;
    final innocent = votes.length - guilty;
    if (guilty > innocent && accused.isNotEmpty) {
      return TallyResult(
        ['Coupable, à $guilty voix contre $innocent.', '$accused ${words.third} ${words.qty(3)}.'],
        {accused: 3},
      );
    }
    if (accusers.isEmpty) {
      return const TallyResult(['Acquitté à l’unanimité.'], {});
    }
    return TallyResult(
      [
        'Acquitté, à $innocent voix contre $guilty.',
        'Pour avoir accusé à tort, ${_list(accusers)} ${_verb(accusers, words)} ${words.qty(1)}.',
      ],
      {for (final p in accusers) p: 1},
    );
  }

  if (kind == AnswerKind.ab) {
    final a = votes.entries.where((e) => e.value == 'A').map((e) => e.key).toList();
    final b = votes.entries.where((e) => e.value == 'B').map((e) => e.key).toList();
    final lines = ['A : ${a.length} · B : ${b.length}'];
    if (a.isEmpty || b.isEmpty) {
      lines.add('Unanimité, personne ne prend rien.');
      return TallyResult(lines, const {});
    }
    if (a.length == b.length) {
      lines.add('Égalité, personne ne prend rien.');
      return TallyResult(lines, const {});
    }
    final minority = a.length < b.length ? a : b;
    final letter = a.length < b.length ? 'A' : 'B';
    lines.add('Minorité ($letter) : ${_list(minority)} ${_verb(minority, words)} ${words.qty(2)}.');
    return TallyResult(lines, {for (final p in minority) p: 2});
  }

  if (kind == AnswerKind.secret) {
    final yes = votes.values.where((v) => v == 'yes').length;
    return TallyResult(['$yes sur ${votes.length} ont répondu oui.'], const {});
  }

  // AnswerKind.confess
  final did = votes.entries.where((e) => e.value == 'yes').map((e) => e.key).toList();
  if (did.isEmpty) return const TallyResult(['Personne ne l’a fait. Bande de saints.'], {});
  return TallyResult(
    ['${_list(did)} ${_verb(did, words)} ${words.qty(1)}.'],
    {for (final p in did) p: 1},
  );
}
