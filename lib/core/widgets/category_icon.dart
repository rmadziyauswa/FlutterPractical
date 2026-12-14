import 'package:flutter/material.dart';

import '../models/finance_models.dart';
import '../theme/app_colors.dart';

IconData categoryIcon(SpendingCategory category) {
  return switch (category) {
    SpendingCategory.shopping => Icons.shopping_bag_outlined,
    SpendingCategory.groceries => Icons.local_grocery_store_outlined,
    SpendingCategory.dining => Icons.restaurant_outlined,
    SpendingCategory.transport => Icons.directions_transit_outlined,
    SpendingCategory.entertainment => Icons.movie_outlined,
    SpendingCategory.utilities => Icons.bolt_outlined,
    SpendingCategory.income => Icons.south_west_rounded,
    SpendingCategory.refunds => Icons.replay_rounded,
  };
}

class CategoryIcon extends StatelessWidget {
  const CategoryIcon({super.key, required this.category, this.size = 40});

  final SpendingCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final color = switch (category) {
      SpendingCategory.income || SpendingCategory.refunds => colors.success,
      SpendingCategory.dining ||
      SpendingCategory.entertainment => colors.warning,
      SpendingCategory.transport || SpendingCategory.utilities => colors.accent,
      _ => colors.primary,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(categoryIcon(category), color: color, size: size * 0.48),
    );
  }
}
