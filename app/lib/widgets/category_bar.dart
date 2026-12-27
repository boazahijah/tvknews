import 'package:flutter/material.dart';

import '../models/news_category.dart';
import '../theme/app_theme.dart';

/// Horizontal Tamil category filter chips: "அனைத்தும்" + the 8 categories.
class CategoryBar extends StatelessWidget {
  const CategoryBar({super.key, required this.selected, required this.onSelected});

  /// Selected `news_cards.category` value, or null for "அனைத்தும்".
  final String? selected;

  final ValueChanged<NewsCategoryOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final ink = AppTheme.inkOf(context);
    final surface = AppTheme.surfaceOf(context);
    final borderColor = AppTheme.borderOf(context);

    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: NewsCategories.filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = NewsCategories.filters[index];
          final isSelected = option.category == selected;
          return Center(
            child: Semantics(
              button: true,
              selected: isSelected,
              child: Material(
                color: isSelected ? AppTheme.tvkRed : surface,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: isSelected ? AppTheme.tvkYellow : borderColor,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSelected(option),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: isSelected ? 7 : 8),
                    child: Text(
                      option.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.3,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? Colors.white : ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
