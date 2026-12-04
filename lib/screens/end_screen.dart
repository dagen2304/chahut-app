import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  if (h > 0) return '$h h ${m.toString().padLeft(2, '0')}';
  return '${d.inMinutes} min';
}

class EndScreen extends StatelessWidget {
  const EndScreen({super.key});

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
    final total = ranking.fold<int>(0, (a, e) => a + e.value);
    final duration = formatDuration(game.elapsed);
    final meta = '${state.mode.name} · ${game.drawn} cartes · $duration · ${game.players.length} joueurs';

    String summary() {
      final lines = [
        'Chahut · $meta',
        if (top.value > 0) 'Le plus de gages : ${top.key} (${top.value})',
        for (final e in ranking) '${e.key} : ${e.value}',
      ];
      return lines.join('\n');
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text(meta, style: TextStyles.label.copyWith(color: Palette.muted)),
            const SizedBox(height: 4),
            const Text('Partie terminée', style: TextStyles.hero),
            const SizedBox(height: 16),
            GagesHero(
              name: top.value > 0 ? top.key : null,
              detail: top.value > 0
                  ? '${top.value} gage${top.value > 1 ? 's' : ''}, payés en ${words.unitPlural}'
                  : 'Personne n’a compté de gage',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _Stat(label: 'Gages au total', value: '$total', detail: 'en ${words.unitPlural}')),
                const SizedBox(width: 10),
                Expanded(child: _Stat(label: 'Cartes jouées', value: '${game.drawn}', detail: 'en $duration')),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Gages par joueur', style: TextStyles.section),
            const SizedBox(height: 10),
            if (total == 0)
              const Text(
                'Astuce : pendant la partie, touche le prénom d’un joueur sous la carte '
                'chaque fois qu’il prend un gage. Le classement apparaîtra ici.',
                style: TextStyles.small,
              )
            else
              GagesBars(ranking: ranking),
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
                  showSnack(context, error, error: true);
                  return;
                }
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(builder: (_) => const GameScreen()),
                );
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    label: 'Changer de mode',
                    onPressed: () {
                      state.endGame();
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GhostButton(
                    label: 'Copier le résumé',
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: summary()));
                      if (context.mounted) showSnack(context, 'Résumé copié : colle-le dans ta conversation.');
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Pensez à boire de l’eau et à rentrer en sécurité.',
              textAlign: TextAlign.center,
              style: TextStyles.small,
            ),
          ],
        ),
      ),
    );
  }
}

/// Paper card naming the player with the most gages.
class GagesHero extends StatelessWidget {
  final String? name;
  final String detail;

  const GagesHero({super.key, required this.name, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          Avatar(name: name ?? '?', color: 0xFFFF5A36, size: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Le plus de gages', style: TextStyles.label.copyWith(color: Palette.inkSoft)),
                Text(
                  name ?? 'Tout le monde est innocent',
                  style: TextStyles.title.copyWith(color: Palette.ink, fontSize: 24),
                ),
                Text(detail, style: TextStyles.label.copyWith(color: Palette.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One bar per player, the leader in vermilion.
class GagesBars extends StatelessWidget {
  final List<MapEntry<String, int>> ranking;

  const GagesBars({super.key, required this.ranking});

  @override
  Widget build(BuildContext context) {
    final maxScore = ranking.isEmpty || ranking.first.value == 0 ? 1 : ranking.first.value;
    return Column(
      children: [
        for (var i = 0; i < ranking.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 84,
                  child: Text(
                    ranking[i].key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.label.copyWith(fontSize: 15),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 22,
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(color: Palette.surface, borderRadius: BorderRadius.circular(6)),
                    child: FractionallySizedBox(
                      widthFactor: ranking[i].value == 0 ? 0.02 : ranking[i].value / maxScore,
                      child: Container(
                        decoration: BoxDecoration(
                          color: i == 0 && ranking[i].value > 0 ? Palette.accent : Palette.sand,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Text('${ranking[i].value}', textAlign: TextAlign.right, style: TextStyles.label.copyWith(fontSize: 15)),
                ),
              ],
            ),
          ),
      ],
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
          Text(label, style: TextStyles.small),
          const SizedBox(height: 2),
          Text(value, style: TextStyles.title.copyWith(fontSize: 22)),
          Text(detail, style: TextStyles.small),
        ],
      ),
    );
  }
}
