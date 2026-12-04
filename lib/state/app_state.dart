import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/engine.dart';
import '../game/models.dart';
import '../game/modes.dart';
import '../online/connection.dart';
import '../online/sessions.dart';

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
    'brulant',
    'duocoquin',
  ];
  static const customPackId = 'mine';

  SharedPreferences? _prefs;

  List<Pack> packs = [];
  List<String> bombThemes = [];

  List<String> players = ['Christelle', 'Boris', 'Larissa', 'Junior'];
  List<PlayerGroup> groups = [];
  Set<String> selectedPacks = {'apero', 'filet', 'potins', 'dilemmes', 'chrono'};
  GameSettings settings = const GameSettings();
  List<CustomCard> customCards = [];
  bool adultConfirmed = false;

  /// Answered "J'ai 18 ans ou plus" on the first launch.
  bool ageOk = false;
  String modeId = 'amis';

  GameEngine? game;
  bool loaded = false;

  /// Server address baked in at build time (--dart-define=CHAHUT_SERVER=…).
  static const defaultServer = String.fromEnvironment('CHAHUT_SERVER');
  String serverOverride = '';
  String myName = '';
  String clientId = '';

  /// Online game this phone hosts or joined.
  OnlineSession? online;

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
    if (clientId.isEmpty) {
      clientId = randomId();
      _save();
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
    ageOk = json['age'] as bool? ?? false;
    modeId = json['mode'] as String? ?? 'amis';
    serverOverride = json['server'] as String? ?? '';
    myName = json['name'] as String? ?? '';
    clientId = json['clientId'] as String? ?? '';
  }

  Future<void> _save() async {
    final data = {
      'players': players,
      'groups': groups.map((g) => g.toJson()).toList(),
      'packs': selectedPacks.toList(),
      'settings': settings.toJson(),
      'custom': customCards.map((c) => c.toJson()).toList(),
      'adult': adultConfirmed,
      'age': ageOk,
      'mode': modeId,
      'server': serverOverride,
      'name': myName,
      'clientId': clientId,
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

  void passAgeGate() {
    ageOk = true;
    _changed();
  }

  /// Ticks every pack except the 18+ ones, or unticks them all.
  void selectAllPacks() {
    final all = packs.where((p) => !p.adult).map((p) => p.id).toSet();
    if (selectedPacks.containsAll(all)) {
      selectedPacks.removeAll(all);
    } else {
      selectedPacks.addAll(all);
    }
    _changed();
  }

  bool get allPacksSelected =>
      selectedPacks.containsAll(packs.where((p) => !p.adult).map((p) => p.id));

  List<Pack> get activePacks {
    final list = packs.where((p) => selectedPacks.contains(p.id)).toList();
    final mine = customPack;
    if (mine != null && settings.custom) list.add(mine);
    return list;
  }

  int get selectedCardCount =>
      activePacks.expand((p) => p.cards).where(settings.allows).length;

  // ---------- players ----------

  /// One neutral tone for every player: names, not colours, tell them apart.
  static const avatarColors = [0xFFD9CFC2];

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

  /// Changes the reading order.
  void movePlayer(int from, int to) {
    if (from < 0 || from >= players.length) return;
    final list = List<String>.from(players);
    final p = list.removeAt(from);
    var target = to > from ? to - 1 : to;
    target = target.clamp(0, list.length).toInt();
    list.insert(target, p);
    players = list;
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

  // ---------- modes ----------

  GameMode get mode => GameMode.byId(modeId);

  /// Applies a mode. Returns false when it needs the 18+ confirmation first.
  bool chooseMode(GameMode m) {
    if (m.adult && !adultConfirmed) return false;
    modeId = m.id;
    if (!m.custom) selectedPacks = Set<String>.from(m.packs);
    settings = m.apply(settings);
    _changed();
    return true;
  }

  // ---------- settings ----------

  void updateSettings(GameSettings value) {
    final g = game;
    if (g != null && !g.over) {
      g.updateSettings(value);
      settings = g.settings;
    } else {
      settings = value;
    }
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

  /// Applies a mode then starts a game with it.
  String? startWithMode(GameMode m) {
    if (!chooseMode(m)) return 'Ce mode est réservé aux adultes.';
    return startGame();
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

  // ---------- online ----------

  String get serverAddress => serverOverride.isNotEmpty ? serverOverride : defaultServer;

  Uri? get serverEndpoint => serverUri(serverAddress);

  bool get hasServer => serverEndpoint != null;

  void setServer(String value) {
    serverOverride = value.trim();
    _changed();
  }

  HostSession? get host {
    final s = online;
    return s is HostSession ? s : null;
  }

  String? _checkName(String raw) {
    final name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) return 'Écris ton prénom.';
    if (name.length > 18) return '18 caractères maximum.';
    if (myName != name) {
      myName = name;
      _changed();
    }
    return null;
  }

  /// Returns an error message, or null when the online game was created.
  String? hostOnline(String name) {
    final error = _checkName(name);
    if (error != null) return error;
    final uri = serverEndpoint;
    if (uri == null) return 'Indique d’abord l’adresse du serveur.';
    online?.dispose();
    online = HostSession(server: uri, hostName: myName, clientId: clientId);
    notifyListeners();
    return null;
  }

  /// Returns an error message, or null when this phone is joining.
  String? joinOnline(String rawCode, String name) {
    final error = _checkName(name);
    if (error != null) return error;
    final code = rawCode.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{4}$').hasMatch(code)) return 'Le code fait 4 lettres.';
    final uri = serverEndpoint;
    if (uri == null) return 'Indique d’abord l’adresse du serveur.';
    online?.dispose();
    online = GuestSession(server: uri, code: code, name: myName, clientId: clientId);
    notifyListeners();
    return null;
  }

  /// Starts the online game hosted by this phone.
  String? startOnlineGame() {
    final h = host;
    if (h == null) return 'Aucune partie en ligne.';
    final active = activePacks;
    if (active.isEmpty) return 'Choisis au moins un pack.';
    return h.start(packs: active, settings: settings, bombThemes: bombThemes);
  }

  Future<void> leaveOnline() async {
    final s = online;
    online = null;
    notifyListeners();
    if (s != null) {
      await s.leave();
      s.dispose();
    }
  }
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
