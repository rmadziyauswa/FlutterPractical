import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    const items = [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (Icons.credit_card_outlined, Icons.credit_card, 'Cards'),
      (Icons.receipt_long_outlined, Icons.receipt_long, 'Activity'),
      (Icons.person_outline, Icons.person, 'Profile'),
    ];
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Row(
                children: [
                  for (var index = 0; index < items.length; index++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: navigationShell.currentIndex == index,
                        label: items[index].$3,
                        child: InkWell(
                          onTap: () => navigationShell.goBranch(
                            index,
                            initialLocation:
                                index == navigationShell.currentIndex,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                navigationShell.currentIndex == index
                                    ? items[index].$2
                                    : items[index].$1,
                                color: navigationShell.currentIndex == index
                                    ? colors.primary
                                    : colors.textSecondary,
                                size: AppIconSize.lg,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                items[index].$3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color:
                                          navigationShell.currentIndex == index
                                          ? colors.primary
                                          : colors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
