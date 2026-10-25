import 'package:flutter/material.dart';

/// One dismissible confirmation instead of a backlog of queued stop messages.
/// Flutter retains actionable notices for accessible navigation; the close
/// button remains available in that case rather than hiding Undo unexpectedly.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason>
    showActivityStoppedNotice(BuildContext context, VoidCallback undo) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.removeCurrentSnackBar();
  return messenger.showSnackBar(SnackBar(
    content: const Text('Activity stopped. Recorded time and XP kept.'),
    duration: const Duration(seconds: 4),
    persist: MediaQuery.accessibleNavigationOf(context),
    showCloseIcon: true,
    action: SnackBarAction(label: 'Undo', onPressed: undo),
  ));
}
