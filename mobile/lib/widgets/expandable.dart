import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_motion.dart';
import '../app/theme/app_radius.dart';
import '../app/theme/app_typography.dart';
import 'app_icon.dart';
import 'surface_card.dart';

/// A card that opens to show [body] when its title is tapped.
class ExpandableCard extends StatefulWidget {
  const ExpandableCard({
    super.key,
    required this.title,
    required this.body,
    this.open = false,
  });

  final String title;
  final Widget body;

  /// Whether it starts open.
  final bool open;

  @override
  State<ExpandableCard> createState() => _ExpandableCardState();
}

class _ExpandableCardState extends State<ExpandableCard> {
  late bool _open = widget.open;

  @override
  Widget build(BuildContext context) => Semantics(
    expanded: _open,
    child: SurfaceCard(
      radius: AppRadius.sm,
      padding: const EdgeInsets.all(14),
      onTap: () => setState(() => _open = !_open),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(widget.title, style: AppTypography.sora(13)),
              ),
              Chevron(open: _open),
            ],
          ),
          ExpandArea(
            open: _open,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: widget.body,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Points down, and up while what it belongs to is [open].
class Chevron extends StatelessWidget {
  const Chevron({super.key, required this.open});

  final bool open;

  @override
  Widget build(BuildContext context) => AnimatedRotation(
    turns: open ? .5 : 0,
    duration: AppMotion.of(context, AppMotion.medium),
    curve: AppMotion.curve,
    child: AppIcon('arrow_down', size: 10, color: AppColors.textMuted),
  );
}

/// Grows to the height of [child] while [open].
class ExpandArea extends StatelessWidget {
  const ExpandArea({super.key, required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedAlign(
      alignment: Alignment.topCenter,
      heightFactor: open ? 1 : 0,
      duration: AppMotion.of(context, AppMotion.medium),
      curve: AppMotion.curve,
      child: AnimatedOpacity(
        opacity: open ? 1 : 0,
        duration: AppMotion.of(context, AppMotion.medium),
        child: ExcludeSemantics(excluding: !open, child: child),
      ),
    ),
  );
}

/// Text that shows [lines] lines, and all of them after a tap.
class ExpandableText extends StatefulWidget {
  const ExpandableText(
    this.text, {
    super.key,
    required this.style,
    this.lines = 3,
  });

  final String text;
  final TextStyle style;
  final int lines;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: widget.text, style: widget.style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: widget.lines,
      )..layout(maxWidth: constraints.maxWidth);
      final long = painter.didExceedMaxLines;
      painter.dispose();
      final text = Text(
        widget.text,
        maxLines: _open ? null : widget.lines,
        overflow: _open ? null : TextOverflow.ellipsis,
        style: widget.style,
      );
      if (!long) return text;
      return Semantics(
        button: true,
        expanded: _open,
        child: InkWell(
          onTap: () => setState(() => _open = !_open),
          child: AnimatedSize(
            duration: AppMotion.of(context, AppMotion.medium),
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                text,
                Align(
                  alignment: Alignment.centerRight,
                  child: Chevron(open: _open),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
