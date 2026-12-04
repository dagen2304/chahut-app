import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// First launch: Chahut is a party game for adults.
class AgeGateScreen extends StatefulWidget {
  const AgeGateScreen({super.key});

  @override
  State<AgeGateScreen> createState() => _AgeGateScreenState();
}

class _AgeGateScreenState extends State<AgeGateScreen> {
  bool _minor = false;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ChahutLogo(size: 28),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: _minor ? const _Minor() : const _Intro(),
                ),
              ),
              if (_minor)
                GhostButton(label: 'Retour', onPressed: () => setState(() => _minor = false))
              else ...[
                PrimaryButton(label: 'J’ai 18 ans ou plus', onPressed: state.passAgeGate),
                const SizedBox(height: 10),
                GhostButton(label: 'J’ai moins de 18 ans', onPressed: () => setState(() => _minor = true)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    Widget point(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_rounded, size: 20, color: Palette.accent),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: TextStyles.body.copyWith(fontSize: 15))),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: Palette.wine, borderRadius: BorderRadius.circular(10)),
          child: const Text(
            '18+',
            style: TextStyle(fontFamily: Fonts.display, fontWeight: FontWeight.w800, fontSize: 20, color: Palette.paper),
          ),
        ),
        const SizedBox(height: 18),
        const Text('Un jeu de soirée pour adultes', style: TextStyles.hero),
        const SizedBox(height: 14),
        Text(
          'Certaines cartes parlent d’alcool, de séduction et de sexe. '
          'Chaque mode 18+ demande une seconde confirmation avant de commencer.',
          style: TextStyles.body.copyWith(color: Palette.muted),
        ),
        const SizedBox(height: 18),
        point('Les pénalités peuvent se faire en squats ou en points, sans alcool.'),
        point('Personne n’est obligé : refuser un défi physique ne coûte rien.'),
        point('Joue avec modération et rentre en sécurité.'),
      ],
    );
  }
}

class _Minor extends StatelessWidget {
  const _Minor();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Chahut est réservé aux adultes', style: TextStyles.hero),
        const SizedBox(height: 14),
        Text(
          'Les cartes parlent d’alcool et de sexe : l’appli n’est pas faite pour les moins de 18 ans. '
          'Reviens quand tu seras majeur.',
          style: TextStyles.body.copyWith(color: Palette.muted),
        ),
      ],
    );
  }
}
