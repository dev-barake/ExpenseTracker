import 'package:flutter/material.dart';

void showAppNotification(BuildContext context, String message,
    {bool error = true}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final scheme = Theme.of(context).colorScheme;
  final dark = scheme.brightness == Brightness.dark;
  final foreground = error
      ? (dark ? const Color(0xffffdad6) : Colors.white)
      : (dark ? const Color(0xffb7f5d5) : Colors.white);
  final background = error
      ? (dark ? const Color(0xff5f252b) : const Color(0xffb3261e))
      : (dark ? const Color(0xff174c36) : const Color(0xff237a57));
  if (messenger == null) return;
  final bottomMargin = (MediaQuery.sizeOf(context).height - 96)
      .clamp(16.0, double.infinity)
      .toDouble();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(error ? Icons.info_outline : Icons.check_circle_outline,
              color: foreground),
          const SizedBox(width: 12),
          Expanded(
              child: Text(message,
                  style: TextStyle(
                      color: foreground, fontWeight: FontWeight.w600))),
        ]),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16, 16, 16, bottomMargin),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        backgroundColor: background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
}
