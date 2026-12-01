import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'game_screen.dart';
import 'packs_screen.dart';

class EndScreen extends StatelessWidget {
  const EndScreen({super.key});

  String _duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '$h h ${m.toString().padLeft(2, '0')}';
    return '${d.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final game = state.game;
    if (game == null) {
      return Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text("Retour à l'accueil", style: TextStyles.label),
          ),
        ),
      );
    }

    final words = game.words;
    final ranking = game.ranking;
    final top = ranking.first;
    final calm = ranking.last;
    final maxScore = top.value == 0 ? 1 : top.value;
    final anyScore = top.value > 0;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text(
              '${game.drawn} cartes · ${_duration(game.elapsed)} · ${game.players.length} joueurs',
              style: TextStyles.small,
            ),
            const SizedBox(height: 4),
            const Text('Partie terminée', style: TextStyles.hero),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Palette.paper,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(color: Color(0x8C000000), blurRadius: 40, offset: Offset(0, 16)),
                ],
              ),
              child: Row(
                children: [
                  Avatar(name: top.key, color: state.colorFor(top.key), size: 72),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          anyScore ? 'Le plus chahuté de la soirée' : 'Personne n\'a rien compté',
                          style: TextStyles.label.copyWith(color: Palette.inkSoft, fontSize: 13),
                        ),
                        Text(
                          anyScore ? top.key : 'Tout le monde est innocent',
                          style: TextStyles.title.copyWith(color: Palette.ink, fontSize: 24),
                        ),
                        if (anyScore)
                          Text(
                            words.qty(top.value),
                            style: TextStyles.label.copyWith(color: Palette.ink),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (anyScore) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Le plus sage',
                      value: calm.key,
                      detail: calm.value == 0 ? 'aucune pénalité' : words.qty(calm.value),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Stat(
                      label: 'Total du groupe',
                      value: '${ranking.fold<int>(0, (a, e) => a + e.value)}',
                      detail: words.unitPlural,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('${words.label} par joueur', style: TextStyles.section),
              const SizedBox(height: 10),
              for (final e in ranking)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 72,
                        child: Text(
                          e.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.label,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 22,
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: Palette.surface,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: FractionallySizedBox(
                            widthFactor: e.value == 0 ? 0.02 : e.value / maxScore,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Color(state.colorFor(e.key)),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 36,
                        child: Text(
                          '${e.value}',
                          textAlign: TextAlign.right,
                          style: TextStyles.label,
                        ),
                      ),
                    ],
                  ),
                ),
            ] else ...[
              const SizedBox(height: 14),
              const Text(
                'Astuce : pendant la partie, touchez l\'avatar d\'un joueur sous la carte '
                'chaque fois qu\'il prend une pénalité. Le classement apparaîtra ici.',
                style: TextStyles.small,
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(
              label: 'Rejouer avec les mêmes',
              onPressed: () {
                final error = state.startGame();
                if (error != null) {
                  showSnack(context, error);
                  return;
                }
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(builder: (_) => const GameScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            GhostButton(
              label: 'Changer les packs',
              onPressed: () {
                state.endGame();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(builder: (_) => const PacksScreen(flow: true)),
                  (route) => route.isFirst,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final String detail;

  const _Stat({required this.label, required this.value, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyles.small.copyWith(fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.section.copyWith(fontSize: 17),
          ),
          Text(detail, style: TextStyles.small),
        ],
      ),
    );
  }
}
