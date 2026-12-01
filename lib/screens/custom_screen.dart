import 'package:flutter/material.dart';

import '../game/engine.dart';
import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Write your own cards, with a live preview.
class CustomScreen extends StatefulWidget {
  const CustomScreen({super.key});

  @override
  State<CustomScreen> createState() => _CustomScreenState();
}

class _CustomScreenState extends State<CustomScreen> {
  final _controller = TextEditingController();
  String _type = CardType.dare;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _insert(String token) {
    final value = _controller.value;
    final sel = value.selection;
    final start = sel.isValid ? sel.start : value.text.length;
    final end = sel.isValid ? sel.end : value.text.length;
    final text = value.text.replaceRange(start, end, token);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + token.length),
    );
  }

  String _preview(AppState state) {
    final names = state.players.length >= 2
        ? state.players.take(3).toList()
        : const ['Sofia', 'Karim', 'Léa'];
    var raw = _controller.text.trim();
    if (raw.isEmpty) raw = '{p1}, imite {p2} au réveil. Refus : {T} {2}.';
    if (_type == CardType.neverHave) raw = "$raw Ceux qui l'ont déjà fait {BP} {1}.";
    if (_type == CardType.vote) raw = '$raw Le plus désigné {B} {2}.';
    return fillTemplate(raw, names, PenaltyWords.of(state.settings.mode));
  }

  void _add(AppState state) {
    final text = _controller.text.trim();
    if (text.length < 5) {
      showSnack(context, 'Ta carte est un peu courte.');
      return;
    }
    state.addCustomCard(CustomCard(type: _type, text: text));
    _controller.clear();
    FocusScope.of(context).unfocus();
    showSnack(context, 'Carte ajoutée au pack « Mes cartes ».');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cards = state.customCards;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Mes cartes', style: TextStyles.title)),
                  Text(
                    '${cards.length} carte${cards.length > 1 ? 's' : ''}',
                    style: TextStyles.label,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: CardType.customChoices.map((t) {
                        final on = t == _type;
                        return ChoiceChip(
                          label: Text(CardType.label(t)),
                          selected: on,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _type = t),
                          labelStyle: TextStyles.label.copyWith(
                            fontSize: 13,
                            color: on ? Palette.ink : Palette.text,
                          ),
                          selectedColor: Palette.paper,
                          backgroundColor: Palette.ground,
                          side: BorderSide(color: on ? Palette.paper : Palette.line),
                          shape: const StadiumBorder(),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    const Text('Texte de la carte', style: TextStyles.label),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _controller,
                      minLines: 3,
                      maxLines: 5,
                      maxLength: 220,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyles.body.copyWith(color: Palette.ink),
                      decoration: InputDecoration(
                        hintText: 'Ex. : {p1}, imite {p2} au réveil. Refus : {T} {2}.',
                        hintStyle: TextStyles.body.copyWith(color: Palette.inkSoft),
                        filled: true,
                        fillColor: Palette.paper,
                        counterStyle: TextStyles.small,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _TokenButton(
                          label: '+ Joueur',
                          color: const Color(0xFF6F9FB0),
                          onTap: () => _insert('{p1}'),
                        ),
                        _TokenButton(
                          label: '+ 2e joueur',
                          color: const Color(0xFFD98A9B),
                          onTap: () => _insert('{p2}'),
                        ),
                        _TokenButton(
                          label: '+ Pénalité',
                          color: Palette.champagne,
                          onTap: () => _insert('{T} {2}'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '{p1} et {p2} deviennent des prénoms tirés au hasard. '
                      '{T} {2} devient « bois 2 gorgées », « fais 2 squats » ou « prends 2 points ».',
                      style: TextStyles.small,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text('Aperçu', style: TextStyles.small),
              const SizedBox(height: 6),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Palette.paper,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      color: Palette.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Text(
                        '${CardType.label(_type)} · Mes cartes',
                        style: TextStyles.section.copyWith(color: Palette.ink, fontSize: 12),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        _preview(state),
                        style: TextStyles.cardText.copyWith(fontSize: 17),
                      ),
                    ),
                  ],
                ),
              ),
              if (cards.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text('Déjà créées', style: TextStyles.section),
                const SizedBox(height: 8),
                for (final c in cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                      decoration: BoxDecoration(
                        color: Palette.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(CardType.label(c.type), style: TextStyles.small.copyWith(fontSize: 12)),
                                Text(
                                  c.text,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyles.body.copyWith(fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Supprimer la carte',
                            onPressed: () => state.removeCustomCard(c),
                            icon: const Icon(Icons.delete_outline_rounded, color: Palette.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: PrimaryButton(
            label: 'Ajouter la carte',
            height: 56,
            onPressed: () => _add(state),
          ),
        ),
      ],
    );
  }
}

class _TokenButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _TokenButton({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(label, style: TextStyles.label.copyWith(color: Palette.ink, fontSize: 13)),
        ),
      ),
    );
  }
}
