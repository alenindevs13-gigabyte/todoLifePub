import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_strings.dart';

class SettingsSectionBackButton extends StatelessWidget {
  const SettingsSectionBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.tr('Назад'),
      icon: const Icon(Icons.arrow_back),
      onPressed: () => context.go('/settings'),
    );
  }
}
