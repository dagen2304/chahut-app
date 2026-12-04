import 'dart:math';

import 'models.dart';

/// A card ready to be shown: player names and penalty words are filled in.
class DrawnCard {
  final String type;
  final String packId;
  final String text;

  /// 1-based position in the game; 0 for engine cards (rule ends, bomb).
  final int number;

  /// Who reads the card aloud.
  final String reader;

  /// "Tu préfères" options.
  final String? optionA;
  final String? optionB;

  /// Extra line shown at the bottom of the card (penalty for votes, chrono…).
  final String? footer;

  /// Chrono cards: seconds on the clock.
  final int? seconds;

  /// Rule cards: how many cards the rule lasts.
  final int? ruleDuration;

  /// Bomb mini-game: the theme to answer.
  final String? bombTheme;

  /// Players named on the card, in order ({p1}, {p2}, {p3}).
  final List<String> names;

  /// Physical contact between players: anyone may refuse, at no cost.
  final bool contact;

  const DrawnCard({
    required this.type,
    required this.packId,
    required this.text,
    required this.number,
    required this.reader,
    this.optionA,
    this.optionB,
    this.footer,
    this.seconds,
    this.ruleDuration,
    this.bombTheme,
    this.names = const [],
    this.contact = false,
  });

  bool get isBomb => type == CardType.bomb;
  bool get isRuleEnd => type == CardType.ruleEnd;

  Map<String, dynamic> toJson() => {
        'type': type,
        'pack': packId,
        'text': text,
        'n': number,
        'reader': reader,
        if (optionA != null) 'a': optionA,
        if (optionB != null) 'b': optionB,
        if (footer != null) 'footer': footer,
        if (seconds != null) 's': seconds,
        if (ruleDuration != null) 'd': ruleDuration,
        if (bombTheme != null) 'bomb': bombTheme,
        'names': names,
        if (contact) 'x': true,
      };

  factory DrawnCard.fromJson(Map<String, dynamic> json) => DrawnCard(
        type: json['type'] as String? ?? CardType.question,
        packId: json['pack'] as String? ?? '',
        text: json['text'] as String? ?? '',
        number: (json['n'] as num?)?.toInt() ?? 0,
        reader: json['reader'] as String? ?? '',
        optionA: json['a'] as String?,
        optionB: json['b'] as String?,
        footer: json['footer'] as String?,
        seconds: (json['s'] as num?)?.toInt(),
        ruleDuration: (json['d'] as num?)?.toInt(),
        bombTheme: json['bomb'] as String?,
        names: json['names'] is List ? List<String>.from(json['names'] as List) : const [],
        contact: json['x'] == true,
      );
}

class ActiveRule {
  final String text;
  final String endText;
  final String packId;
  int left;

  ActiveRule({
    required this.text,
    required this.endText,
    required this.packId,
    required this.left,
  });
}

/// Replaces `{p1}`, `{B}`, `{2}`… in a card template.
String fillTemplate(String template, List<String> names, PenaltyWords words) {
  var out = template.replaceAllMapped(RegExp(r'\{p(\d)\}'), (m) {
    final i = int.parse(m.group(1)!) - 1;
    if (names.isEmpty) return '';
    return i < names.length ? names[i] : names[0];
  });
  out = out
      .replaceAll('{BP}', words.plural)
      .replaceAll('{BV}', words.youPlural)
      .replaceAll('{T}', words.imperative)
      .replaceAll('{B}', words.third);
  out = out.replaceAllMapped(
    RegExp(r'\{(\d)\}'),
    (m) => words.qty(int.parse(m.group(1)!)),
  );
  return out;
}

/// The rules of one game: deck, rules in play, bomb timing, scores.
class GameEngine {
  final List<Pack> packs;
  final List<String> players;
  GameSettings settings;
  final List<String> bombThemes;
  final Random _rng;

  final List<CardDef> _deck = [];
  int _index = 0;
  int _drawn = 0;
  int _readerIndex = -1;
  int _cardsUntilBomb = 0;
  final Map<String, int> _usage = {};
  final List<ActiveRule> rules = [];

  /// Penalties tallied by the players during the game.
  final Map<String, int> scores = {};
  final DateTime startedAt = DateTime.now();

  DrawnCard? current;
  bool over = false;

  GameEngine({
    required this.packs,
    required this.players,
    required this.settings,
    this.bombThemes = const [],
    Random? random,
  }) : _rng = random ?? Random() {
    if (players.length < 2) {
      throw ArgumentError('Il faut au moins deux joueurs.');
    }
    for (final p in players) {
      scores[p] = 0;
    }
    _buildDeck();
    if (_deck.isEmpty) {
      throw StateError('Aucune carte ne correspond à ces réglages.');
    }
    _resetBombCountdown();
  }

  PenaltyWords get words => PenaltyWords.of(settings.mode);
  int get drawn => _drawn;
  int get limit => settings.length;
  int get deckSize => _deck.length;

  Pack? packById(String id) {
    for (final p in packs) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _buildDeck() {
    _deck
      ..clear()
      ..addAll(packs.expand((p) => p.cards).where(settings.allows))
      ..shuffle(_rng);
    _index = 0;
  }

  void _resetBombCountdown() {
    _cardsUntilBomb = 7 + _rng.nextInt(6);
  }

  /// Players ordered from least to most used, ties broken at random.
  List<String> _pickNames() {
    final order = List<String>.from(players)..shuffle(_rng);
    order.sort((a, b) => (_usage[a] ?? 0).compareTo(_usage[b] ?? 0));
    final first = order.first;
    _usage[first] = (_usage[first] ?? 0) + 1;
    return order.take(3).toList();
  }

  String _nextReader() {
    _readerIndex = (_readerIndex + 1) % players.length;
    return players[_readerIndex];
  }

  /// Moves to the next card. Returns null when the game is over.
  DrawnCard? next() {
    if (over) return null;

    // A rule that ran out is announced before anything else.
    final ended = rules.where((r) => r.left <= 0).toList();
    if (ended.isNotEmpty) {
      final r = ended.first;
      rules.remove(r);
      current = DrawnCard(
        type: CardType.ruleEnd,
        packId: r.packId,
        text: r.endText,
        number: 0,
        reader: current?.reader ?? players.first,
      );
      return current;
    }

    if (limit > 0 && _drawn >= limit) {
      over = true;
      current = null;
      return null;
    }

    if (settings.bomb && bombThemes.isNotEmpty && _drawn > 0) {
      _cardsUntilBomb--;
      if (_cardsUntilBomb <= 0 && current?.isBomb != true) {
        _resetBombCountdown();
        current = DrawnCard(
          type: CardType.bomb,
          packId: '',
          text: '',
          number: 0,
          reader: _nextReader(),
          bombTheme: bombThemes[_rng.nextInt(bombThemes.length)],
        );
        return current;
      }
    }

    if (_index >= _deck.length) {
      _buildDeck();
    }
    final def = _deck[_index++];

    for (final r in rules) {
      r.left--;
    }

    final names = _pickNames();
    final w = words;
    String fill(String s) => fillTemplate(s, names, w);

    _drawn++;
    final reader = _nextReader();
    var text = def.text;
    String? footer;
    switch (def.type) {
      case CardType.neverHave:
        footer = "Ceux qui l'ont déjà fait {BP} {1}.";
        break;
      case CardType.vote:
        footer = "Comptez jusqu'à trois et pointez. Le plus désigné {B} {2}.";
        break;
      case CardType.wouldRather:
        footer = 'Tout le monde choisit en même temps. La minorité {BP} {2}.';
        break;
      case CardType.trial:
        text = '$text {p1} plaide sa cause en 20 secondes, puis le groupe vote.';
        footer = 'Coupable : {p1} {B} {3}. Acquitté : ceux qui ont voté coupable {BP} {1}.';
        break;
      case CardType.timed:
        footer = 'Réussi : tu distribues {2}. Raté : {T} {2}.';
        break;
    }
    if (def.contact) {
      const consent = 'Chacun reste libre de refuser, sans aucune pénalité.';
      footer = footer == null ? consent : '$footer $consent';
    }

    current = DrawnCard(
      type: def.type,
      packId: def.packId,
      text: fill(text),
      number: _drawn,
      reader: reader,
      optionA: def.type == CardType.wouldRather ? fill(def.optionA) : null,
      optionB: def.type == CardType.wouldRather ? fill(def.optionB) : null,
      footer: footer == null ? null : fill(footer),
      seconds: def.type == CardType.timed ? def.seconds : null,
      ruleDuration: def.type == CardType.rule ? def.ruleDuration : null,
      names: names,
      contact: def.contact,
    );

    if (def.type == CardType.rule) {
      rules.add(ActiveRule(
        text: fill(def.text),
        endText: fill(def.ruleEndText),
        packId: def.packId,
        left: def.ruleDuration,
      ));
    }
    return current;
  }

  /// Changes the settings mid-game. Cards already drawn stay as they are;
  /// the rest of the deck is rebuilt when the card filter changed.
  void updateSettings(GameSettings value) {
    final old = settings;
    settings = value;
    final filterChanged = old.intensity != value.intensity ||
        old.rules != value.rules ||
        old.contact != value.contact ||
        old.twoPlayers != value.twoPlayers;
    if (filterChanged) {
      final previous = List<CardDef>.from(_deck);
      final previousIndex = _index;
      _buildDeck();
      if (_deck.isEmpty) {
        // Nothing matches: keep the old deck rather than stop the game.
        settings = value.copyWith(
          intensity: old.intensity,
          rules: old.rules,
          contact: old.contact,
          twoPlayers: old.twoPlayers,
        );
        _deck
          ..clear()
          ..addAll(previous);
        _index = previousIndex;
      }
    }
  }

  /// Rules shown in the banner: the one just drawn is already on the card.
  List<ActiveRule> get visibleRules {
    final c = current;
    if (c == null || c.type != CardType.rule) return rules;
    return rules.where((r) => r.text != c.text).toList();
  }

  void addPenalty(String player, [int delta = 1]) {
    final v = (scores[player] ?? 0) + delta;
    scores[player] = v < 0 ? 0 : v;
  }

  /// Players sorted by penalties, highest first.
  List<MapEntry<String, int>> get ranking {
    final list = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  Duration get elapsed => DateTime.now().difference(startedAt);
}
