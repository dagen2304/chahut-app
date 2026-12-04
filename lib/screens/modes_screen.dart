import 'package:flutter/material.dart';

import '../game/modes.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'packs_screen.dart';
import 'settings_screen.dart';

/// Step 2 of the set-up: what kind of evening.
class ModesScreen extends StatelessWidget {
  const ModesScreen({super.key});

  int _playerCount(AppState state) => state.host?.players.length ?? state.players.length;

  Future<void> _pick(BuildContext context, AppState state, GameMode mode) async {
    if (!state.chooseMode(mode)) {
      final ok = await confirmAdult(context);
      if (!ok || !context.mounted) return;
      state.confirmAdult();
      state.chooseMode(mode);
    }
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => mode.custom ? const PacksScreen(flow: true) : const SettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final count = _playerCount(state);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const StepHeader(step: 2, total: 3, title: 'Quelle soirée ?'),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Text(
                'Chaque mode choisit les packs, l’intensité et les cartes adaptées. '
                'Tout reste modifiable à l’étape suivante.',
                style: TextStyles.small,
              ),
            ),
            for (final mode in GameMode.all)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: _ModeTile(
                  mode: mode,
                  selected: mode.id == state.modeId,
                  warning: mode.players != null && mode.players != count
                      ? 'Pensé pour ${mode.players} joueurs, vous êtes $count'
                      : null,
                  onTap: () => _pick(context, state, mode),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  final GameMode mode;
  final bool selected;
  final String? warning;
  final VoidCallback onTap;

  const _ModeTile({
    required this.mode,
    required this.selected,
    required this.warning,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(mode.color);
    return Semantics(
      button: true,
      selected: selected,
      label: '${mode.name}. ${mode.desc}. ${mode.meta}${mode.adult ? '. Réservé aux adultes' : ''}',
      excludeSemantics: true,
      child: Material(
        color: Palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: selected ? Palette.accent : const Color(0x0FFFFFFF), width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
                  child: Text(
                    mode.name.characters.first,
                    style: TextStyles.section.copyWith(color: onColor(color), fontSize: 18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(mode.name, style: TextStyles.section.copyWith(fontSize: 16))),
                          if (mode.adult) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0x66F2EDE7)),
                              ),
                              child: const Text(
                                '18+',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Palette.text),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(mode.desc, style: TextStyles.small),
                      Text(mode.meta, style: TextStyles.small.copyWith(fontSize: 12, color: const Color(0xFF8E868C))),
                      if (warning != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            warning!,
                            style: TextStyles.small.copyWith(fontSize: 12, color: Palette.accent),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                  color: selected ? Palette.accent : Palette.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks once whether every player is an adult.
Future<bool> confirmAdult(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Palette.surface,
      title: const Text('Réservé aux adultes', style: TextStyles.section),
      content: const Text(
        'Ce contenu parle ouvertement de sexe et peut proposer des défis physiques entre joueurs. '
        'Tous les joueurs ont-ils 18 ans ou plus, et sont-ils d’accord pour ce type de jeu ?',
        style: TextStyles.body,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Non', style: TextStyles.label),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('Oui, tous majeurs', style: TextStyles.label.copyWith(color: Palette.accent)),
        ),
      ],
    ),
  );
  return ok == true;
}
