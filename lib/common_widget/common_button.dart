// ignore_for_file: avoid_unnecessary_containers

import 'package:flutter/material.dart';

import '../common/colors.dart';

// ignore: camel_case_types
class commonButton extends StatelessWidget {
  const commonButton(
      {super.key,
      required this.title,
      required this.onPressed,
      this.fontSize = 14,
      this.fontWeight = FontWeight.w600});

  final String title;
  final VoidCallback onPressed;
  final double fontSize;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          foregroundColor: Theme.of(context).colorScheme.onTertiary,
          backgroundColor: Theme.of(context).colorScheme.tertiary,
          disabledForegroundColor:
              Theme.of(context).colorScheme.onSurfaceVariant,
          disabledBackgroundColor:
              Theme.of(context).colorScheme.surfaceContainerHighest,
          //side: const BorderSide(color: Colors.blue),
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 150),

          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        ),
        onPressed: onPressed,
        child: Text(
          title,
          style: TextStyle(fontSize: fontSize, fontWeight: fontWeight),
        ),
      ),
    );
  }
}
