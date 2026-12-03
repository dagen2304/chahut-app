import 'package:flutter/material.dart';

import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'game_screen.dart';
import 'online_game_screen.dart';
import 'packs_screen.dart';

/// Step 3 of the set-up: penalties, intensity, length, extras.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _start(BuildContext context, AppState state) {
    final online = state.host != null;
    final error = online ? state.startOnlineGame() : state.startGame();
    if (error != null) {
      showSnack(context, error);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => online ? const OnlineGameScreen() : const GameScreen(),
      ),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.settings;
    final adultSelected = state.activePacks.any((p) => p.adult);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const StepHeader(step: 3, total: 3, title: 'Les règles'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                children: [
                  Panel(
                    child: Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Color(state.mode.color),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Mode ${state.mode.name}', style: TextStyles.section),
                              Text(
                                '${state.activePacks.length} packs · ${state.selectedCardCount} cartes',
                                style: TextStyles.small,
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => _editPacks(context),
                          child: Text(
                            'Packs',
                            style: TextStyles.label.copyWith(color: Palette.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pénalités', style: TextStyles.section),
                        const SizedBox(height: 10),
                        Segmented<PenaltyMode>(
                          values: PenaltyMode.values,
                          selected: s.mode,
                          labelOf: (m) => PenaltyWords.of(m).label,
                          onChanged: (m) => state.updateSettings(s.copyWith(mode: m)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _modeHint(s.mode),
                          style: TextStyles.small,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(child: Text('Intensité', style: TextStyles.section)),
                            Text(
                              GameSettings.intensityLabel(s.intensity),
                              style: TextStyles.label.copyWith(color: Palette.accent),
                            ),
                          ],
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: Palette.accent,
                            inactiveTrackColor: Palette.line,
                            thumbColor: Palette.paper,
                            overlayColor: const Color(0x33FF5A36),
                            trackHeight: 6,
                          ),
                          child: Slider(
                            value: s.intensity.toDouble(),
                            min: 1,
                            max: 3,
                            divisions: 2,
                            label: GameSettings.intensityLabel(s.intensity),
                            onChanged: (v) => state.updateSettings(
                              s.copyWith(intensity: v.round()),
                            ),
                          ),
                        ),
                        const Row(
                          children: [
                            Expanded(child: Text('Tranquille', style: TextStyles.small)),
                            Text('Sans limite', style: TextStyles.small),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Durée', style: TextStyles.section),
                        const SizedBox(height: 10),
                        Segmented<int>(
                          values: const [30, 50, 0],
                          selected: s.length,
                          labelOf: (v) => v == 0 ? 'Sans fin' : '$v cartes',
                          onChanged: (v) => state.updateSettings(s.copyWith(length: v)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Panel(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Column(
                      children: [
                        ToggleRow(
                          title: 'Mini-jeu Bombe',
                          subtitle: 'Surgit au hasard entre deux cartes',
                          value: s.bomb,
                          onChanged: (v) => state.updateSettings(s.copyWith(bomb: v)),
                        ),
                        ToggleRow(
                          title: 'Règles durables',
                          subtitle: 'Des règles qui restent plusieurs tours',
                          value: s.rules,
                          onChanged: (v) => state.updateSettings(s.copyWith(rules: v)),
                        ),
                        ToggleRow(
                          title: 'Mes cartes',
                          subtitle: state.customCards.isEmpty
                              ? 'Aucune carte perso pour l\'instant'
                              : '${state.customCards.length} cartes perso mélangées au jeu',
                          value: s.custom && state.customCards.isNotEmpty,
                          onChanged: (v) => state.updateSettings(s.copyWith(custom: v)),
                        ),
                        if (adultSelected)
                          ToggleRow(
                            title: 'Défis physiques 18+',
                            subtitle: 'Bisous, slows, massages… Chacun peut toujours refuser.',
                            value: s.contact,
                            onChanged: (v) => state.updateSettings(s.copyWith(contact: v)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Jouez avec modération : le mode Squats ou Points remplace l\'alcool.',
                    style: TextStyles.small,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: PrimaryButton(
          label: "C'est parti",
          onPressed: () => _start(context, state),
        ),
      ),
    );
  }

  void _editPacks(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: const SafeArea(child: PacksScreen(flow: false)),
          bottomNavigationBar: BottomAction(
            child: PrimaryButton(
              label: 'Valider les packs',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    );
  }

  static String _modeHint(PenaltyMode mode) {
    switch (mode) {
      case PenaltyMode.gorgees:
        return 'Les pénalités se boivent. Chacun choisit sa boisson, avec ou sans alcool.';
      case PenaltyMode.squats:
        return 'Les pénalités se transforment en squats. Ça chauffe autrement.';
      case PenaltyMode.points:
        return 'Chaque pénalité rapporte des points. Le score final désigne le plus chahuté.';
    }
  }
}
