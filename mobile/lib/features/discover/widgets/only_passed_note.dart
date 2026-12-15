import 'package:flutter/material.dart';
import '../../../core/extensions/l10n_extension.dart';
import '../../../core/theme/app_theme.dart';

/// "No one new nearby. Here are people you passed." — above the deck.
class OnlyPassedNote extends StatelessWidget {
  const OnlyPassedNote({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Text(
        context.l10n.onlyPassedNote,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 13, color: AppColors.text2),
      ),
    );
  }
}
