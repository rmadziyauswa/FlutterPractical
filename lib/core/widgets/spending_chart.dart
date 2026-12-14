import 'package:flutter/material.dart';

import '../../domain/ledger.dart';
import '../models/finance_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utilities/formatters.dart';
import '../utilities/money.dart';
import 'category_icon.dart';

class SpendingChart extends StatefulWidget {
  const SpendingChart({
    super.key,
    required this.report,
    required this.range,
    required this.onRangeChanged,
  });

  final SpendingReport report;
  final SpendingRange range;
  final ValueChanged<SpendingRange> onRangeChanged;

  @override
  State<SpendingChart> createState() => _SpendingChartState();
}

class _SpendingChartState extends State<SpendingChart> {
  int? _selected;

  @override
  void didUpdateWidget(covariant SpendingChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.range != widget.range) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    final report = widget.report;
    final selected = _selected != null && _selected! < report.slices.length
        ? report.slices[_selected!]
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text('Spending', style: Theme.of(context).textTheme.titleLarge),
            _RangePicker(range: widget.range, onChanged: widget.onRangeChanged),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          formatMoney(report.totalMinor),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(
          selected == null
              ? 'Completed outgoing payments'
              : '${selected.category.label} · ${formatPercent(selected.fraction)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        if (report.buckets.isEmpty || report.totalMinor == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Text(
              'No completed spending in this period.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
            ),
          )
        else ...[
          SizedBox(height: 92, child: _BucketChart(buckets: report.buckets)),
          const SizedBox(height: AppSpacing.md),
          for (var index = 0; index < report.slices.length; index++)
            _CategoryRow(
              slice: report.slices[index],
              selected: _selected == index,
              onTap: () => setState(() {
                _selected = _selected == index ? null : index;
              }),
            ),
        ],
      ],
    );
  }
}

class _RangePicker extends StatelessWidget {
  const _RangePicker({required this.range, required this.onChanged});

  final SpendingRange range;
  final ValueChanged<SpendingRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.elevated,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        children: [
          for (final item in SpendingRange.values)
            Semantics(
              button: true,
              selected: item == range,
              label: 'Last ${item.days} days',
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                onTap: () => onChanged(item),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: item == range ? colors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    item.label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: item == range
                          ? colors.onPrimary
                          : colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BucketChart extends StatelessWidget {
  const _BucketChart({required this.buckets});

  final List<SpendingBucket> buckets;

  @override
  Widget build(BuildContext context) {
    final maxValue = buckets.fold<int>(
      0,
      (max, item) => item.amountMinor > max ? item.amountMinor : max,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final bucket in buckets)
          Expanded(
            child: Semantics(
              label: '${bucket.label}, ${formatMoney(bucket.amountMinor)}',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: maxValue == 0
                              ? 0
                              : (bucket.amountMinor / maxValue).clamp(0.04, 1),
                          widthFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: context.nova.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bucket.label,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.slice,
    required this.selected,
    required this.onTap,
  });

  final CategorySlice slice;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.nova;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '${slice.category.label}, ${formatMoney(slice.amountMinor)}, ${formatPercent(slice.fraction)}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              CategoryIcon(category: slice.category, size: 32),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(slice.category.label),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        minHeight: 6,
                        value: slice.fraction,
                        backgroundColor: colors.border,
                        color: selected ? colors.accent : colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatMoney(slice.amountMinor),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
