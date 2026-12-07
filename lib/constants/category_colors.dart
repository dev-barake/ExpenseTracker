import 'package:flutter/material.dart';

const _categoryColorPalette = <Color>[
  Color(0xff007c91),
  Color(0xff6a42c2),
  Color(0xffc13770),
  Color(0xffc45100),
  Color(0xff2f7a3f),
  Color(0xff315db5),
  Color(0xffa33e90),
  Color(0xff766900),
  Color(0xff00778a),
  Color(0xffb8353b),
  Color(0xff4e55a3),
  Color(0xff9b4a0c),
  Color(0xff007a6c),
  Color(0xff824a9e),
  Color(0xff527d22),
  Color(0xffb84b2a),
  Color(0xff276991),
  Color(0xff9e3f72),
  Color(0xff8a5e16),
  Color(0xff3d6f59),
  Color(0xffac347a),
  Color(0xff326f6e),
  Color(0xff8e5226),
  Color(0xff4d4a84),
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
