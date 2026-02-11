import 'package:flutter/material.dart';
import '../../core/constants/app_typography.dart';

/// A reusable component for section titles in the statistics screen.
/// Provides consistent styling and increased horizontal padding.
class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(
        title,
        style: AppTypography.titleMedium.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}