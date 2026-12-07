import 'dart:async';

import 'package:flutter/material.dart';

OverlayEntry? _activeNotification;
Timer? _notificationTimer;

void showAppNotification(BuildContext context, String message,
    {bool error = true}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  _notificationTimer?.cancel();
  if (_activeNotification?.mounted ?? false) {
    _activeNotification!.remove();
  }

  final scheme = Theme.of(context).colorScheme;
  final dark = scheme.brightness == Brightness.dark;
  final foreground = error
      ? (dark ? const Color(0xffffdad6) : Colors.white)
      : (dark ? const Color(0xffb7f5d5) : Colors.white);
  final background = error
      ? (dark ? const Color(0xff5f252b) : const Color(0xffb3261e))
      : (dark ? const Color(0xff174c36) : const Color(0xff237a57));
  final top = MediaQuery.paddingOf(context).top + 30;

  final entry = OverlayEntry(
    builder: (_) => AppNotification(
      message: message,
      foreground: foreground,
      background: background,
      top: top,
      error: error,
    ),
  );
  _activeNotification = entry;
  overlay.insert(entry);

  _notificationTimer = Timer(const Duration(seconds: 1), () {
    if (!identical(_activeNotification, entry)) return;
    _activeNotification = null;
    _notificationTimer = null;
    if (entry.mounted) entry.remove();
  });
}

class AppNotification extends StatelessWidget {
  final String message;
  final Color foreground;
  final Color background;
  final double top;
  final bool error;

  const AppNotification({
    super.key,
    required this.message,
    required this.foreground,
    required this.background,
    required this.top,
    required this.error,
  });

  @override
  Widget build(BuildContext context) => Positioned(
        top: top,
        left: 16,
        right: 16,
        child: Material(
          color: background,
          elevation: 8,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  error ? Icons.info_outline : Icons.check_circle_outline,
                  color: foreground,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
