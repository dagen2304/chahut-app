/// Pure Dart models shared by the game engine, the app state and the UI.
/// No Flutter import here, so the engine can be unit-tested in isolation.
library;

/// Card types, as stored in the pack JSON files.
class CardType {
  static const question = 'q';
  static const neverHave = 'j';
  static const vote = 'v';
  static const dare = 'd';
  static const rule = 'r';
  static const duel = 'u';
  static const category = 'c';
  static const eyesClosed = 'y';
  static const wouldRather = 'p';
  static const trial = 't';
  static const timed = 'k';

  /// Not stored in JSON: produced by the engine.
  static const ruleEnd = 'fin';
  static const bomb = 'b';

  static const labels = <String, String>{
    question: 'Question',
    neverHave: "Je n'ai jamais",
    vote: 'Vote',
    dare: 'Défi',
    rule: 'Nouvelle règle',
    duel: 'Duel',
    category: 'Catégorie',
    eyesClosed: 'Yeux fermés',
    wouldRather: 'Tu préfères',
    trial: 'Tribunal',
    timed: 'Chrono',
    ruleEnd: 'Fin de règle',
    bomb: 'Bombe',
  };

  /// Types a player can pick when writing a custom card.
  static const customChoices = [dare, question, vote, neverHave, rule];

  /// Mini-games: timed or played out loud between players.
  static const games = {timed, category, duel, bomb};

  static String label(String type) => labels[type] ?? 'Carte';
}

class CardDef {
  final String packId;
  final String type;
  final String text;
  final int level;
  final Map<String, dynamic> extra;

  const CardDef({
    required this.packId,
    required this.type,
    required this.text,
    this.level = 1,
    this.extra = const {},
  });

  /// Cards are stored as `[type, text, level, {extra}]`.
  factory CardDef.fromList(String packId, List<dynamic> raw) {
    return CardDef(
      packId: packId,
      type: raw[0] as String,
      text: raw[1] as String,
      level: raw.length > 2 ? (raw[2] as num).toInt() : 1,
      extra: raw.length > 3 ? Map<String, dynamic>.from(raw[3] as Map) : const {},
    );
  }

  int get ruleDuration => (extra['d'] as num?)?.toInt() ?? 8;
  String get ruleEndText => (extra['e'] as String?) ?? 'Fin de la règle.';
  String get optionA => (extra['a'] as String?) ?? '';
  String get optionB => (extra['b'] as String?) ?? '';
  int get seconds => (extra['s'] as num?)?.toInt() ?? 30;

  /// Physical contact between players: only drawn when the host allows it.
  bool get contact => (extra['x'] as num?)?.toInt() == 1;

  static const groupTypes = {CardType.vote, CardType.eyesClosed, CardType.trial};

  /// Playable by exactly two people.
  bool get fitsTwo {
    if (groupTypes.contains(type)) return false;
    final all = [text, ...extra.values.whereType<String>()].join(' ');
    return !all.contains('{p3}');
  }
}

class Pack {
  final String id;
  final String name;
  final String desc;
  final int color;
  final bool adult;
  final List<CardDef> cards;

  const Pack({
    required this.id,
    required this.name,
    required this.desc,
    required this.color,
    required this.adult,
    required this.cards,
  });

  factory Pack.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final hex = (json['color'] as String).replaceFirst('#', '');
    return Pack(
      id: id,
      name: json['name'] as String,
      desc: json['desc'] as String,
      color: int.parse('FF$hex', radix: 16),
      adult: json['adult'] as bool? ?? false,
      cards: (json['cards'] as List)
          .map((c) => CardDef.fromList(id, c as List<dynamic>))
          .toList(growable: false),
    );
  }
}

/// A card written by the players themselves.
class CustomCard {
  final String type;
  final String text;

  const CustomCard({required this.type, required this.text});

  Map<String, dynamic> toJson() => {'t': type, 'x': text};

  factory CustomCard.fromJson(Map<String, dynamic> json) =>
      CustomCard(type: json['t'] as String, text: json['x'] as String);
}

class PlayerGroup {
  final String name;
  final List<String> players;

  const PlayerGroup({required this.name, required this.players});

  Map<String, dynamic> toJson() => {'name': name, 'players': players};

  factory PlayerGroup.fromJson(Map<String, dynamic> json) => PlayerGroup(
        name: json['name'] as String,
        players: List<String>.from(json['players'] as List),
      );
}

enum PenaltyMode { gorgees, squats, points }

/// The words used to phrase a penalty in the current mode.
class PenaltyWords {
  /// Third person singular: "le perdant boit".
  final String third;

  /// Imperative, addressed to one player: "Refus : bois".
  final String imperative;

  /// Third person plural: "ceux qui l'ont fait boivent".
  final String plural;

  /// Second person plural: "vous buvez".
  final String youPlural;
  final String unitSingular;
  final String unitPlural;
  final String label;

  const PenaltyWords({
    required this.third,
    required this.imperative,
    required this.plural,
    required this.youPlural,
    required this.unitSingular,
    required this.unitPlural,
    required this.label,
  });

  String qty(int n) => '$n ${n > 1 ? unitPlural : unitSingular}';

  static const gorgees = PenaltyWords(
    third: 'boit',
    imperative: 'bois',
    plural: 'boivent',
    youPlural: 'buvez',
    unitSingular: 'gorgée',
    unitPlural: 'gorgées',
    label: 'Gorgées',
  );

  static const squats = PenaltyWords(
    third: 'fait',
    imperative: 'fais',
    plural: 'font',
    youPlural: 'faites',
    unitSingular: 'squat',
    unitPlural: 'squats',
    label: 'Squats',
  );

  static const points = PenaltyWords(
    third: 'prend',
    imperative: 'prends',
    plural: 'prennent',
    youPlural: 'prenez',
    unitSingular: 'point',
    unitPlural: 'points',
    label: 'Points',
  );

  static PenaltyWords of(PenaltyMode mode) {
    switch (mode) {
      case PenaltyMode.gorgees:
        return gorgees;
      case PenaltyMode.squats:
        return squats;
      case PenaltyMode.points:
        return points;
    }
  }
}

class GameSettings {
  final PenaltyMode mode;

  /// 1 = tranquille, 2 = ça chauffe, 3 = sans limite.
  final int intensity;

  /// Number of cards; 0 means endless.
  final int length;
  final bool bomb;
  final bool rules;
  final bool custom;

  /// Allows 18+ cards with physical contact between players.
  final bool contact;

  /// Couple modes: drop cards that need a group (votes, Tribunal…).
  final bool twoPlayers;

  const GameSettings({
    this.mode = PenaltyMode.gorgees,
    this.intensity = 2,
    this.length = 50,
    this.bomb = true,
    this.rules = true,
    this.custom = true,
    this.contact = false,
    this.twoPlayers = false,
  });

  GameSettings copyWith({
    PenaltyMode? mode,
    int? intensity,
    int? length,
    bool? bomb,
    bool? rules,
    bool? custom,
    bool? contact,
    bool? twoPlayers,
  }) {
    return GameSettings(
      mode: mode ?? this.mode,
      intensity: intensity ?? this.intensity,
      length: length ?? this.length,
      bomb: bomb ?? this.bomb,
      rules: rules ?? this.rules,
      custom: custom ?? this.custom,
      contact: contact ?? this.contact,
      twoPlayers: twoPlayers ?? this.twoPlayers,
    );
  }

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'intensity': intensity,
        'length': length,
        'bomb': bomb,
        'rules': rules,
        'custom': custom,
        'contact': contact,
        'twoPlayers': twoPlayers,
      };

  factory GameSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['mode'] as String? ?? 'gorgees';
    return GameSettings(
      mode: PenaltyMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => PenaltyMode.gorgees,
      ),
      intensity: ((json['intensity'] as num?)?.toInt() ?? 2).clamp(1, 3).toInt(),
      length: (json['length'] as num?)?.toInt() ?? 50,
      bomb: json['bomb'] as bool? ?? true,
      rules: json['rules'] as bool? ?? true,
      custom: json['custom'] as bool? ?? true,
      contact: json['contact'] as bool? ?? false,
      twoPlayers: json['twoPlayers'] as bool? ?? false,
    );
  }

  /// Whether a card can be drawn with these settings.
  bool allows(CardDef c) {
    if (c.level > intensity) return false;
    if (!rules && c.type == CardType.rule) return false;
    if (c.contact && !contact) return false;
    if (twoPlayers && !c.fitsTwo) return false;
    return true;
  }

  static String intensityLabel(int level) {
    switch (level) {
      case 1:
        return 'Tranquille';
      case 2:
        return 'Ça chauffe';
      default:
        return 'Sans limite';
    }
  }
}
