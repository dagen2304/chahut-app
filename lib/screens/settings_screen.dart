import 'package:flutter/material.dart';

import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Penalty words, intensity and extras, shared by the settings page and
/// the in-game pause sheet.
class _SettingsControls extends StatelessWidget {
  final bool inGame;

  const _SettingsControls({required this.inGame});

  Future<void> _setContact(BuildContext context, AppState state, bool value) async {
    if (value && !state.adultConfirmed) {
      final ok = await confirmAdult(context);
      if (!ok) return;
      state.confirmAdult();
    }
    state.updateSettings(state.settings.copyWith(contact: value));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.settings;
    final rail = inGame ? Palette.surface : Palette.ground;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Pénalités', style: TextStyles.label),
        const SizedBox(height: 6),
        Segmented<PenaltyMode>(
          values: PenaltyMode.values,
          selected: s.mode,
          rail: rail,
          labelOf: (m) => PenaltyWords.of(m).label,
          onChanged: (m) => state.updateSettings(s.copyWith(mode: m)),
        ),
        if (!inGame) ...[
          const SizedBox(height: 6),
          Text(_modeHint(s.mode), style: TextStyles.small),
        ],
        const SizedBox(height: 14),
        const Text('Intensité', style: TextStyles.label),
        const SizedBox(height: 6),
        Segmented<int>(
          values: const [1, 2, 3],
          selected: s.intensity,
          rail: rail,
          labelOf: IntensityTag.label,
          onChanged: (v) => state.updateSettings(s.copyWith(intensity: v)),
        ),
        if (!inGame) ...[
          const SizedBox(height: 14),
          const Text('Durée', style: TextStyles.label),
          const SizedBox(height: 6),
          Segmented<int>(
            values: const [30, 50, 0],
            selected: s.length,
            rail: rail,
            labelOf: (v) => v == 0 ? 'Sans fin' : '$v cartes',
            onChanged: (v) => state.updateSettings(s.copyWith(length: v)),
          ),
        ],
        const SizedBox(height: 8),
        ToggleRow(
          title: 'Mini-jeu Bombe',
          subtitle: 'Surgit entre deux cartes',
          value: s.bomb,
          onChanged: (v) => state.updateSettings(s.copyWith(bomb: v)),
        ),
        ToggleRow(
          title: 'Règles durables',
          subtitle: 'Des règles qui restent plusieurs cartes',
          value: s.rules,
          onChanged: (v) => state.updateSettings(s.copyWith(rules: v)),
        ),
        if (!inGame)
          ToggleRow(
            title: 'Mes cartes',
            subtitle: state.customCards.isEmpty
                ? 'Aucune carte perso pour l’instant'
                : '${state.customCards.length} cartes perso mélangées au jeu',
            value: s.custom && state.customCards.isNotEmpty,
            onChanged: (v) => state.updateSettings(s.copyWith(custom: v)),
          ),
        ToggleRow(
          title: 'Contact physique (18+)',
          subtitle: 'Bisous, slows, massages. Refuser reste gratuit.',
          value: s.contact,
          onChanged: (v) => _setContact(context, state, v),
        ),
      ],
    );
  }

  static String _modeHint(PenaltyMode mode) {
    switch (mode) {
      case PenaltyMode.gorgees:
        return 'Les gages se boivent. Chacun choisit sa boisson, avec ou sans alcool.';
      case PenaltyMode.squats:
        return 'Les gages se transforment en squats. Ça chauffe autrement.';
      case PenaltyMode.points:
        return 'Chaque gage rapporte des points. Le score final désigne le plus chahuté.';
    }
  }
}

/// "Réglages", opened from the gear on the home screen.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Row(
              children: [
                CircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Retour',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 12),
                const Expanded(child: Text('Réglages', style: TextStyles.title)),
              ],
            ),
            const SizedBox(height: 18),
            const _SettingsControls(inGame: false),
            const SizedBox(height: 14),
            const Text(
              'Les modes appliquent leur propre intensité au lancement. '
              'Pendant la partie, tout reste modifiable depuis le bouton pause.',
              style: TextStyles.small,
            ),
            const SizedBox(height: 8),
            const Text(
              'Jouez avec modération : les squats ou les points remplacent l’alcool.',
              style: TextStyles.small,
            ),
          ],
        ),
      ),
    );
  }
}

/// In-game pause: settings, "Reprendre" and "Quitter la partie…".
Future<void> showPauseSheet(
  BuildContext context, {
  required String subtitle,
  required VoidCallback onQuit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Palette.ground,
    barrierColor: const Color(0x8C080709),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: Palette.line, borderRadius: BorderRadius.circular(3)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Text('Partie en pause', style: TextStyles.title),
                ),
                Text(subtitle, style: TextStyles.small),
              ],
            ),
            const SizedBox(height: 16),
            const _SettingsControls(inGame: true),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Reprendre',
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
            const SizedBox(height: 10),
            GhostButton(
              label: 'Quitter la partie…',
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: sheetContext,
                  builder: (context) => AlertDialog(
                    backgroundColor: Palette.surface,
                    title: const Text('Quitter la partie ?', style: TextStyles.section),
                    content: const Text('La partie en cours sera perdue.', style: TextStyles.body),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('Rester', style: TextStyles.label),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: Text('Quitter', style: TextStyles.label.copyWith(color: Palette.accent)),
                      ),
                    ],
                  ),
                );
                if (ok == true && sheetContext.mounted) {
                  Navigator.of(sheetContext).pop();
                  onQuit();
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}
