import 'dart:math';

import 'package:flutter/material.dart';

import 'motion.dart';

/// Lays [children] out in equal columns, as many as fit. Tiles in one row
/// share their height.
class TileGrid extends StatelessWidget {
  const TileGrid({
    super.key,
    required this.children,
    required this.minTileWidth,
    this.minColumns = 1,
    this.spacing = 14,
  });

  final List<Widget> children;
  final double minTileWidth;
  final int minColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = max(
        minColumns,
        (constraints.maxWidth + spacing) ~/ (minTileWidth + spacing),
      );
      return Column(
        spacing: spacing,
        children: [
          for (var row = 0; row < children.length; row += columns)
            IntrinsicHeight(
              child: Row(
                spacing: spacing,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = row; i < row + columns; i++)
                    Expanded(
                      child: i < children.length
                          ? Reveal(
                              key: children[i].key,
                              index: i,
                              child: children[i],
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
