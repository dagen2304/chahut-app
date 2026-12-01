import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'custom_screen.dart';
import 'game_screen.dart';
import 'online_game_screen.dart';
import 'online_home_screen.dart';
import 'packs_screen.dart';
import 'players_screen.dart';

/// Main screen with the bottom tab bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab,
          children: [
            _HomeTab(onSeePacks: () => setState(() => _tab = 1)),
            const PacksScreen(flow: false),
            const CustomScreen(),
            const PlayersScreen(flow: false),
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
    (Icons.style_outlined, 'Jouer'),
    (Icons.grid_view_rounded, 'Packs'),
    (Icons.edit_outlined, 'Mes cartes'),
    (Icons.group_outlined, 'Groupes'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0E0C0F),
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
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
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

class _HomeTab extends StatelessWidget {
  final VoidCallback onSeePacks;

  const _HomeTab({required this.onSeePacks});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final game = state.game;
    final newPacks = ['dilemmes', 'tribunal', 'chrono', 'afterwork', 'duo']
        .map(state.packById)
        .whereType<Pack>()
        .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontFamily: Fonts.display,
                    fontWeight: FontWeight.w700,
                    fontSize: 28,
                    letterSpacing: -0.8,
                    color: Palette.text,
                  ),
                  children: [
                    TextSpan(text: 'Chahut'),
                    TextSpan(text: '.', style: TextStyle(color: Palette.accent)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const SizedBox(height: 290, child: _HeroCards()),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ce soir,\non met le chahut.', style: TextStyles.hero),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Nouvelle partie',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PlayersScreen(flow: true),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              GhostButton(
                label: state.online != null ? 'Revenir à la partie en ligne' : 'Jouer en ligne, chacun son téléphone',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => state.online != null
                        ? const OnlineGameScreen()
                        : const OnlineHomeScreen(),
                  ),
                ),
              ),
              if (state.hasGameInProgress && game != null) ...[
                const SizedBox(height: 10),
                Material(
                  color: Palette.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const GameScreen()),
                    ),
                    child: SizedBox(
                      height: 56,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Reprendre la partie',
                                style: TextStyles.label.copyWith(fontSize: 16),
                              ),
                            ),
                            Text(
                              game.limit > 0
                                  ? '${game.drawn} / ${game.limit} · ${game.players.length} joueurs'
                                  : '${game.drawn} cartes · ${game.players.length} joueurs',
                              style: TextStyles.small,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
          child: Row(
            children: [
              const Expanded(child: Text('Nouveaux packs', style: TextStyles.section)),
              TextButton(
                onPressed: onSeePacks,
                child: Text(
                  'Tout voir',
                  style: TextStyles.label.copyWith(color: Palette.accent),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 84,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: newPacks.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final pack = newPacks[i];
              return Container(
                width: 150,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Palette.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Color(pack.color),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            pack.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.section.copyWith(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${pack.cards.length} cartes', style: TextStyles.small),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Three fanned cards, the front one showing a real card.
class _HeroCards extends StatelessWidget {
  const _HeroCards();

  @override
  Widget build(BuildContext context) {
    Widget back(Color color, double angle, Offset offset) {
      return Transform.translate(
        offset: offset,
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: 190,
            height: 250,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(22),
            ),
          ),
        ),
      );
    }

    return Center(
      child: SizedBox(
        width: 300,
        height: 290,
        child: Stack(
          alignment: Alignment.center,
          children: [
            back(const Color(0xFFE8452C), -12 * math.pi / 180, const Offset(-40, 10)),
            back(const Color(0xFF6F9FB0), 9 * math.pi / 180, const Offset(40, 0)),
            Transform.rotate(
              angle: -2 * math.pi / 180,
              child: Container(
                width: 200,
                height: 262,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Palette.paper,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(color: Color(0x8C000000), blurRadius: 60, offset: Offset(0, 24)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      color: Palette.champagne,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Text(
                        "Je n'ai jamais",
                        style: TextStyles.section.copyWith(color: Palette.ink, fontSize: 12),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          "Je n'ai jamais raté un train. Ceux qui l'ont fait boivent 1 gorgée.",
                          style: TextStyles.cardText.copyWith(fontSize: 18),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Text(
                        'Apéro',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Palette.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
