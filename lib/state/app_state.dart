import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/engine.dart';
import '../game/models.dart';

/// Everything the app remembers, plus the game in progress.
class AppState extends ChangeNotifier {
  static const _storageKey = 'chahut.v1';
  static const packIds = [
    'apero',
    'filet',
    'potins',
    'aveux',
    'dilemmes',
    'tribunal',
    'chrono',
    'afterwork',
    'duo',
    'piment',
  ];
  static const customPackId = 'mine';

  SharedPreferences? _prefs;

  List<Pack> packs = [];
  List<String> bombThemes = [];

  List<String> players = ['Inès', 'Karim', 'Léa', 'Tom'];
  List<PlayerGroup> groups = [];
  Set<String> selectedPacks = {'apero', 'filet', 'potins', 'dilemmes', 'chrono'};
  GameSettings settings = const GameSettings();
  List<CustomCard> customCards = [];
  bool adultConfirmed = false;

  GameEngine? game;
  bool loaded = false;

  Future<void> load() async {
    final loadedPacks = <Pack>[];
    for (final id in packIds) {
      final raw = await rootBundle.loadString('assets/packs/$id.json');
      loadedPacks.add(Pack.fromJson(jsonDecode(raw) as Map<String, dynamic>));
    }
    packs = loadedPacks;
    final bombRaw = await rootBundle.loadString('assets/packs/bombe.json');
    bombThemes = List<String>.from(
      (jsonDecode(bombRaw) as Map<String, dynamic>)['themes'] as List,
    );

    try {
      _prefs = await SharedPreferences.getInstance();
      final saved = _prefs?.getString(_storageKey);
      if (saved != null) _restore(jsonDecode(saved) as Map<String, dynamic>);
    } catch (_) {
      // A corrupt or missing save just means default settings.
    }
    loaded = true;
    notifyListeners();
  }

  void _restore(Map<String, dynamic> json) {
    if (json['players'] is List) {
      players = List<String>.from(json['players'] as List);
    }
    if (json['groups'] is List) {
      groups = (json['groups'] as List)
          .map((g) => PlayerGroup.fromJson(Map<String, dynamic>.from(g as Map)))
          .toList();
    }
    if (json['packs'] is List) {
      selectedPacks = Set<String>.from(json['packs'] as List);
    }
    if (json['settings'] is Map) {
      settings = GameSettings.fromJson(
        Map<String, dynamic>.from(json['settings'] as Map),
      );
    }
    if (json['custom'] is List) {
      customCards = (json['custom'] as List)
          .map((c) => CustomCard.fromJson(Map<String, dynamic>.from(c as Map)))
          .toList();
    }
    adultConfirmed = json['adult'] as bool? ?? false;
  }

  Future<void> _save() async {
    final data = {
      'players': players,
      'groups': groups.map((g) => g.toJson()).toList(),
      'packs': selectedPacks.toList(),
      'settings': settings.toJson(),
      'custom': customCards.map((c) => c.toJson()).toList(),
      'adult': adultConfirmed,
    };
    try {
      await _prefs?.setString(_storageKey, jsonEncode(data));
    } catch (_) {
      // Saving is a convenience; the game works without it.
    }
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  // ---------- packs ----------

  Pack? packById(String id) {
    if (id == customPackId) return customPack;
    for (final p in packs) {
      if (p.id == id) return p;
    }
    return null;
  }

  Pack? get customPack {
    if (customCards.isEmpty) return null;
    return Pack(
      id: customPackId,
      name: 'Mes cartes',
      desc: 'Écrites par vous',
      color: 0xFFF2EDE7,
      adult: false,
      cards: customCards
          .map((c) => CardDef(packId: customPackId, type: c.type, text: c.text))
          .toList(),
    );
  }

  bool isSelected(String id) => selectedPacks.contains(id);

  /// Returns false when the pack needs the 18+ confirmation first.
  bool togglePack(Pack pack) {
    if (selectedPacks.contains(pack.id)) {
      selectedPacks.remove(pack.id);
    } else {
      if (pack.adult && !adultConfirmed) return false;
      selectedPacks.add(pack.id);
    }
    _changed();
    return true;
  }

  void confirmAdult() {
    adultConfirmed = true;
    _changed();
  }

  void selectAllPacks() {
    final all = packs.where((p) => !p.adult || adultConfirmed).map((p) => p.id);
    if (selectedPacks.containsAll(all)) {
      selectedPacks.clear();
    } else {
      selectedPacks.addAll(all);
    }
    _changed();
  }

  List<Pack> get activePacks {
    final list = packs.where((p) => selectedPacks.contains(p.id)).toList();
    final mine = customPack;
    if (mine != null && settings.custom) list.add(mine);
    return list;
  }

  int get selectedCardCount => activePacks
      .expand((p) => p.cards)
      .where((c) => c.level <= settings.intensity)
      .length;

  // ---------- players ----------

  static const avatarColors = [
    0xFFE3C58F,
    0xFFE8452C,
    0xFF6F9FB0,
    0xFFD98A9B,
    0xFFB9854A,
    0xFF7E8CCB,
    0xFFC2477A,
    0xFFA9A9B3,
    0xFF8D6AA3,
  ];

  int colorFor(String player) {
    final i = players.indexOf(player);
    final index = i >= 0 ? i : player.codeUnits.fold<int>(0, (a, b) => a + b);
    return avatarColors[index % avatarColors.length];
  }

  /// Returns an error message, or null when the player was added.
  String? addPlayer(String raw) {
    final name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) return 'Écris un prénom.';
    if (name.length > 18) return '18 caractères maximum.';
    if (players.any((p) => p.toLowerCase() == name.toLowerCase())) {
      return '$name joue déjà.';
    }
    if (players.length >= 20) return '20 joueurs maximum.';
    players = [...players, name];
    _changed();
    return null;
  }

  void removePlayer(String name) {
    players = players.where((p) => p != name).toList();
    _changed();
  }

  void saveGroup(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty || players.isEmpty) return;
    groups = [
      PlayerGroup(name: name, players: List<String>.from(players)),
      ...groups.where((g) => g.name.toLowerCase() != name.toLowerCase()),
    ];
    _changed();
  }

  void loadGroup(PlayerGroup group) {
    players = List<String>.from(group.players);
    _changed();
  }

  void deleteGroup(PlayerGroup group) {
    groups = groups.where((g) => g != group).toList();
    _changed();
  }

  // ---------- settings ----------

  void updateSettings(GameSettings value) {
    settings = value;
    _changed();
  }

  // ---------- custom cards ----------

  void addCustomCard(CustomCard card) {
    customCards = [card, ...customCards];
    _changed();
  }

  void removeCustomCard(CustomCard card) {
    customCards = customCards.where((c) => c != card).toList();
    _changed();
  }

  // ---------- game ----------

  /// Returns an error message, or null when the game started.
  String? startGame() {
    if (players.length < 2) return 'Ajoute au moins deux joueurs.';
    final active = activePacks;
    if (active.isEmpty) return 'Choisis au moins un pack.';
    try {
      game = GameEngine(
        packs: active,
        players: List<String>.from(players),
        settings: settings,
        bombThemes: bombThemes,
        random: Random(),
      );
    } on StateError {
      return 'Aucune carte à cette intensité : monte le curseur ou ajoute des packs.';
    }
    game!.next();
    notifyListeners();
    return null;
  }

  void nextCard() {
    game?.next();
    notifyListeners();
  }

  void addPenalty(String player, int delta) {
    game?.addPenalty(player, delta);
    notifyListeners();
  }

  void endGame() {
    game = null;
    notifyListeners();
  }

  bool get hasGameInProgress => game != null && !(game!.over);
}

/// Gives every widget below access to [AppState].
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope introuvable');
    return scope!.notifier!;
  }
}
