import 'package:flutter/material.dart';

import '../game/engine.dart';
import '../game/models.dart';
import '../theme.dart';

/// The four kinds of card, each with its own colour during the game.
enum CardKind { classic, rule, adult, game }

extension CardKindLook on CardKind {
  Color get color {
    switch (this) {
      case CardKind.classic:
        return Palette.cardClassic;
      case CardKind.rule:
        return Palette.cardRule;
      case CardKind.adult:
        return Palette.cardAdult;
      case CardKind.game:
        return Palette.cardGame;
    }
  }

  /// Text colour on the card.
  Color get ink => (this == CardKind.rule || this == CardKind.game) ? Palette.ink : Palette.paper;

  /// Translucent fill for chips and the progress track.
  Color get soft => ink == Palette.ink ? const Color(0x1F141215) : const Color(0x29F6F2EC);

  /// Thin separators on the card.
  Color get hairline => ink == Palette.ink ? const Color(0x4D141215) : const Color(0x59F6F2EC);

  String get title {
    switch (this) {
      case CardKind.classic:
        return 'Classique';
      case CardKind.rule:
        return 'Règle';
      case CardKind.adult:
        return '18+';
      case CardKind.game:
        return 'Mini-jeu';
    }
  }

  IconData get icon {
    switch (this) {
      case CardKind.classic:
        return Icons.chat_bubble_outline_rounded;
      case CardKind.rule:
        return Icons.schedule_rounded;
      case CardKind.adult:
        return Icons.local_fire_department_outlined;
      case CardKind.game:
        return Icons.bolt_rounded;
    }
  }
}

CardKind kindOf(String type, {bool adultPack = false}) {
  if (type == CardType.rule || type == CardType.ruleEnd) return CardKind.rule;
  if (adultPack) return CardKind.adult;
  if (CardType.games.contains(type)) return CardKind.game;
  return CardKind.classic;
}

/// "Classique · Tu préfères", "Règle · pendant 8 cartes", "18+ · Contact physique"…
String pillText(DrawnCard card, CardKind kind) {
  switch (kind) {
    case CardKind.rule:
      if (card.isRuleEnd) return 'Règle · terminée';
      final d = card.ruleDuration;
      return d == null ? 'Règle' : 'Règle · pendant $d cartes';
    case CardKind.adult:
      return card.contact ? '18+ · Contact physique' : '18+ · ${CardType.label(card.type)}';
    case CardKind.game:
      return 'Mini-jeu · ${CardType.label(card.type)}';
    case CardKind.classic:
      return 'Classique · ${CardType.label(card.type)}';
  }
}

/// Rounded chip with the kind's icon and a short text.
class KindPill extends StatelessWidget {
  final CardKind kind;
  final String text;

  const KindPill({super.key, required this.kind, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: kind.soft, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(kind.icon, size: 16, color: kind.ink),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.label.copyWith(color: kind.ink),
            ),
          ),
        ],
      ),
    );
  }
}
