import 'package:flutter/material.dart';

import '../models/news_category.dart';
import '../theme/app_theme.dart';

/// Small coloured pill showing the Tamil label of a card's category.
class CategoryPill extends StatelessWidget {
  const CategoryPill({super.key, required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.categoryColorOf(context, category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: AppTheme.isDark(context) ? 0.20 : 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        NewsCategories.labelFor(category),
        style: TextStyle(
          color: accent,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          height: 1.25,
        ),
      ),
    );
  }
}
