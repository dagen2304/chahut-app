import 'package:flutter/material.dart';

import '../game/modes.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'custom_screen.dart';
import 'game_screen.dart';
import 'modes_screen.dart';
import 'online_game_screen.dart';
import 'online_home_screen.dart';
import 'packs_screen.dart';
import 'players_screen.dart';
import 'settings_screen.dart';

/// Main screen with the bottom tab bar: Jouer, Packs, Mes cartes, Joueurs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const playersTab = 3;
  int _tab = 0;

  void _goTo(int tab) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    void needPlayers() => _goTo(playersTab);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab,
          children: [
            _HomeTab(onPlayers: needPlayers),
            PacksScreen(flow: false, onNeedPlayers: needPlayers),
            const CustomScreen(),
            PlayersScreen(onNeedPlayers: needPlayers),
          ],
        ),
      ),
      bottomNavigationBar: _TabBar(
        index: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;

  const _TabBar({required this.index, required this.onTap});

  static const _items = [
    (Icons.play_arrow_rounded, 'Jouer'),
    (Icons.grid_view_rounded, 'Packs'),
    (Icons.edit_outlined, 'Mes cartes'),
    (Icons.group_outlined, 'Joueurs'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0E0C0F),
        border: Border(top: BorderSide(color: Palette.surfaceHigh)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(_items.length, (i) {
              final (icon, label) = _items[i];
              final on = i == index;
              final color = on ? Palette.accent : Palette.muted;
              return Expanded(
                child: Semantics(
                  selected: on,
                  button: true,
                  label: label,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: color, size: 24),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          style: TextStyles.small.copyWith(
                            color: color,
                            fontSize: 12,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// "Jouer": pick the kind of evening, then play.
class _HomeTab extends StatelessWidget {
  final VoidCallback onPlayers;

  const _HomeTab({required this.onPlayers});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final game = state.game;
    final players = state.players;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Row(
          children: [
            const Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: ChahutLogo(size: 26),
              ),
            ),
            HeaderChip(
              icon: Icons.wifi_rounded,
              label: state.online != null ? 'Partie en ligne' : 'En ligne',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => state.online != null ? const OnlineGameScreen() : const OnlineHomeScreen(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleIconButton(
              icon: Icons.settings_outlined,
              tooltip: 'Réglages',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _PlayersChip(players: players, onTap: onPlayers),
        if (state.hasGameInProgress && game != null) ...[
          const SizedBox(height: 10),
          Material(
            color: Palette.paper,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const GameScreen()),
              ),
              child: SizedBox(
                height: 56,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.play_arrow_rounded, color: Palette.ink),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Reprendre la partie',
                          style: TextStyles.label.copyWith(fontSize: 16, color: Palette.ink),
                        ),
                      ),
                      Text(
                        game.limit > 0 ? 'carte ${game.drawn} sur ${game.limit}' : 'carte ${game.drawn}',
                        style: TextStyles.label.copyWith(color: Palette.inkSoft, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        const Text('Choisis ta soirée', style: TextStyles.title),
        const SizedBox(height: 12),
        for (final mode in GameMode.all)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ModeTile(
              mode: mode,
              selected: false,
              playerCount: players.length,
              onTap: () => launchMode(context, mode, onNeedPlayers: onPlayers),
            ),
          ),
      ],
    );
  }
}

/// "4 joueurs · Christelle, Boris, Larissa…" with the first avatars.
class _PlayersChip extends StatelessWidget {
  final List<String> players;
  final VoidCallback onTap;

  const _PlayersChip({required this.players, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final n = players.length;
    final names = players.take(3).join(', ') + (n > 3 ? '…' : '');
    final label = n == 0 ? 'Ajoute les joueurs' : '$n joueur${n > 1 ? 's' : ''} · $names';
    final shown = players.take(3).toList();
    return Material(
      color: Palette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (shown.isNotEmpty)
                  SizedBox(
                    width: 34.0 + (shown.length - 1) * 22,
                    height: 36,
                    child: Stack(
                      children: [
                        for (var i = 0; i < shown.length; i++)
                          Positioned(
                            left: i * 22.0,
                            top: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Palette.surface, width: 2),
                              ),
                              child: Avatar(name: shown[i], size: 30),
                            ),
                          ),
                      ],
                    ),
                  )
                else
                  const Icon(Icons.group_add_outlined, color: Palette.text),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.label.copyWith(fontSize: 15),
                  ),
                ),
                Text('Modifier', style: TextStyles.label.copyWith(color: Palette.accent)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
