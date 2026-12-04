import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Big vermilion call to action.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final double height;
  final Color color;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 60,
    this.color = Palette.accent,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled ? color : Palette.surfaceHigh,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: Center(
              child: Text(
                label,
                style: TextStyles.button.copyWith(
                  color: enabled ? onColor(color) : Palette.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined secondary action.
class GhostButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final double height;

  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Palette.line, width: 2),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Center(
            child: Text(
              label,
              style: TextStyles.label.copyWith(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round outlined icon button, 44 px.
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(
          side: BorderSide(color: Palette.line, width: 2),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: Palette.text),
          ),
        ),
      ),
    );
  }
}

/// Dark rounded panel.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

/// Header used by the three set-up steps.
class StepHeader extends StatelessWidget {
  final int step;
  final int total;
  final String title;
  final VoidCallback? onBack;

  const StepHeader({
    super.key,
    required this.step,
    required this.total,
    required this.title,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Retour',
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Étape $step sur $total', style: TextStyles.small),
                    Text(title, style: TextStyles.title),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(total, (i) {
              return Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: i < step ? Palette.accent : Palette.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Two letters of the player's name, so that Léa and Léo stay apart.
String initialsOf(String name) {
  final clean = name.trim();
  if (clean.isEmpty) return '?';
  final words = clean.split(RegExp(r'\s+'));
  if (words.length > 1) {
    return (words[0].characters.first + words[1].characters.first).toUpperCase();
  }
  return clean.characters.take(2).toString().toUpperCase();
}

/// Round badge with the player's initials.
class Avatar extends StatelessWidget {
  final String name;
  final int color;
  final double size;

  const Avatar({
    super.key,
    required this.name,
    this.color = 0xFFD9CFC2,
    this.size = 58,
  });

  @override
  Widget build(BuildContext context) {
    final initial = initialsOf(name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Color(color), shape: BoxShape.circle),
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: Fonts.display,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.34,
          color: onColor(Color(color)),
        ),
      ),
    );
  }
}

/// Segmented control: one choice among a few.
class Segmented<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final Color rail;

  const Segmented({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.rail = Palette.ground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: rail,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: values.map((v) {
          final on = v == selected;
          return Expanded(
            child: Semantics(
              selected: on,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? Palette.paper : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    labelOf(v),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.label.copyWith(
                      color: on ? Palette.ink : Palette.text,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Row with a title, a hint and an on/off switch.
class ToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const ToggleRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: title,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: TextStyles.label.copyWith(fontSize: 15)),
                    Text(subtitle, style: TextStyles.small),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 50,
                height: 30,
                padding: const EdgeInsets.all(3),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: value ? Palette.accent : Palette.line,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Palette.paper,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom area holding the main action, padded for the home indicator.
class BottomAction extends StatelessWidget {
  final Widget child;

  const BottomAction({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        child: child,
      ),
    );
  }
}

OverlayEntry? _notice;
Timer? _noticeTimer;

void _hideNotice() {
  _noticeTimer?.cancel();
  _noticeTimer = null;
  final entry = _notice;
  _notice = null;
  try {
    entry?.remove();
  } catch (_) {
    // The overlay is already gone.
  }
}

/// Short message at the top of the screen, under the status bar, where it
/// cannot hide a button. [error] shows it with a warning sign.
void showSnack(BuildContext context, String message, {bool error = false}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _hideNotice();
  final entry = OverlayEntry(
    builder: (context) => _Notice(message: message, error: error, onClose: _hideNotice),
  );
  _notice = entry;
  overlay.insert(entry);
  _noticeTimer = Timer(Duration(milliseconds: error ? 4200 : 2800), _hideNotice);
}

class _Notice extends StatelessWidget {
  final String message;
  final bool error;
  final VoidCallback onClose;

  const _Notice({required this.message, required this.error, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Positioned(
      top: top + 8,
      left: 16,
      right: 16,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, -16 * (1 - t)), child: child),
        ),
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: Palette.paper,
            elevation: 8,
            shadowColor: const Color(0x99000000),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onClose,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Row(
                  children: [
                    Icon(
                      error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
                      color: error ? Palette.wine : Palette.cardClassic,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        message,
                        style: TextStyles.label.copyWith(color: Palette.ink, fontSize: 15, height: 1.3),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.close_rounded, size: 18, color: Palette.inkSoft),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "18+" badge: paper on dark surfaces, so it reads at a glance.
class Badge18 extends StatelessWidget {
  final bool onLight;

  const Badge18({super.key, this.onLight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: onLight ? Palette.wine : Palette.paper,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '18+',
        style: TextStyle(
          fontFamily: Fonts.display,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: onLight ? Palette.paper : Palette.wine,
        ),
      ),
    );
  }
}

/// Intensity, in words: Tranquille, Ça chauffe, Sans limite.
class IntensityTag extends StatelessWidget {
  final int level;

  const IntensityTag({super.key, required this.level});

  static String label(int level) {
    switch (level) {
      case 1:
        return 'Tranquille';
      case 2:
        return 'Ça chauffe';
      default:
        return 'Sans limite';
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (level <= 1) {
      bg = const Color(0xFF3A3439);
      fg = Palette.text;
    } else if (level == 2) {
      bg = Palette.sand;
      fg = Palette.ink;
    } else {
      bg = Palette.paper;
      fg = Palette.ink;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        label(level),
        style: TextStyle(
          fontFamily: Fonts.body,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// Chahut's mark: a thick "C" shouting three strokes.
class ChahutMark extends StatelessWidget {
  final double height;
  final Color cColor;
  final Color strokeColor;

  const ChahutMark({
    super.key,
    required this.height,
    this.cColor = Palette.paper,
    this.strokeColor = Palette.accent,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(height * 82 / 68, height),
      painter: _MarkPainter(cColor, strokeColor),
    );
  }
}

class _MarkPainter extends CustomPainter {
  final Color cColor;
  final Color strokeColor;

  _MarkPainter(this.cColor, this.strokeColor);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height / 68;
    canvas.save();
    canvas.scale(k);
    canvas.translate(-12, -18);
    final c = Paint()
      ..color = cColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(46, 52), radius: 24),
      40 * math.pi / 180,
      280 * math.pi / 180,
      false,
      c,
    );
    final s = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(76, 52), const Offset(88, 52), s);
    canvas.drawLine(const Offset(74, 39), const Offset(83, 32), s);
    canvas.drawLine(const Offset(74, 65), const Offset(83, 72), s);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.cColor != cColor || old.strokeColor != strokeColor;
}

/// The mark followed by the word "Chahut".
class ChahutLogo extends StatelessWidget {
  final double size;
  final Color color;

  const ChahutLogo({super.key, this.size = 26, this.color = Palette.text});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chahut',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChahutMark(height: size * 0.95, cColor: color),
          SizedBox(width: size * 0.22),
          Text(
            'Chahut',
            style: TextStyle(
              fontFamily: Fonts.display,
              fontWeight: FontWeight.w800,
              fontSize: size,
              height: 1,
              letterSpacing: -0.03 * size,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small rounded chip with an icon, used in headers ("En ligne").
class HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const HeaderChip({super.key, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const StadiumBorder(side: BorderSide(color: Palette.line, width: 2)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: Palette.text),
                const SizedBox(width: 6),
                Text(label, style: TextStyles.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks once whether every player is an adult, before 18+ content.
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
