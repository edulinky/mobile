import 'package:flutter/material.dart';
import '../../../core/extensions/l10n_extension.dart';

/// Says what a like does. Without it the card just disappears, and people
/// assume the other person was told, or that nothing happened.
void showLikeSentSnack(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar() // liking several in a row must not queue them up
    ..showSnackBar(SnackBar(
      content: Text(context.l10n.likeSent),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
}
