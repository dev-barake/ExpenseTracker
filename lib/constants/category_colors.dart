import 'package:flutter/material.dart';

const _categoryColorPalette = <Color>[
  Color(0xff6252ff),
  Color(0xff0bb7c8),
  Color(0xffff6b7a),
  Color(0xff77b82a),
  Color(0xff8a68d8),
  Color(0xff2aa9ff),
  Color(0xffff9f43),
  Color(0xff24c875),
  Color(0xff4778ff),
  Color(0xffef4f91),
  Color(0xff16b8a6),
  Color(0xffb79a00),
  Color(0xff9a63ff),
  Color(0xff00a3c7),
  Color(0xffff7186),
  Color(0xff70c000),
  Color(0xff4e86ed),
  Color(0xffca5aab),
  Color(0xff00c38e),
  Color(0xfff0a21b),
  Color(0xff6d63d8),
  Color(0xff168fa1),
  Color(0xffd95a56),
  Color(0xff8caf32),
];

List<Color> categoryChartColorsForCount(int count) {
  final colors = <Color>[];
  final usedColors = <Color>{};
  var candidateIndex = 0;

  while (colors.length < count) {
    final color = candidateIndex < _categoryColorPalette.length
        ? _categoryColorPalette[candidateIndex]
        : _generatedCategoryColor(
            candidateIndex - _categoryColorPalette.length);
    candidateIndex++;
    if (usedColors.add(color)) colors.add(color);
  }

  return colors;
}

Color _generatedCategoryColor(int index) {
  final hue = (index * 137.50776405003785) % 360;
  final lightness = hue >= 48 && hue <= 70 ? 0.36 : 0.44;
  return HSLColor.fromAHSL(1, hue, 0.78, lightness).toColor();
}
