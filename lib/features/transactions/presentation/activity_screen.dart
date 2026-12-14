import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_controller.dart';
import '../../../app/providers.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utilities/formatters.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/transaction_list_tile.dart';
import '../../../domain/transaction_filter.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  final _search = TextEditingController();
  TransactionQuery _query = const TransactionQuery();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final now = ref.watch(clockProvider)();
    final results = TransactionFilter.apply(
      state.visibleTransactions,
      _query,
      now,
    );
    final grouped = TransactionFilter.groupByDay(results);
    final colors = context.nova;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Activity',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search merchants',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: colors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        borderSide: BorderSide(
                          color: colors.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                    onChanged: (value) =>
                        setState(() => _query = _query.copyWith(text: value)),
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _openFilters(context),
                        icon: const Icon(Icons.tune),
                        label: Text(_query.isActive ? 'Filters on' : 'Filter'),
                      ),
                      if (_query.isActive)
                        TextButton(
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = const TransactionQuery());
                          },
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.read(accountRepositoryProvider).refresh(),
                child: results.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 80),
                          EmptyState(
                            title: 'No transactions',
                            message:
                                'Nothing matches these filters. This history is fictional demonstration data.',
                            icon: Icons.receipt_long_outlined,
                          ),
                        ],
                      )
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        children: [
                          for (final entry in grouped.entries) ...[
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 16,
                                bottom: 4,
                              ),
                              child: Text(
                                formatDayHeading(entry.key, now),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            for (final transaction in entry.value)
                              TransactionListTile(
                                transaction: transaction,
                                onTap: () =>
                                    context.push('/activity/${transaction.id}'),
                              ),
                          ],
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openFilters(BuildContext context) async {
    final next = await showAppBottomSheet<TransactionQuery>(
      context: context,
      builder: (context) => _FilterSheet(initial: _query),
    );
    if (next != null) setState(() => _query = next);
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final TransactionQuery initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late TransactionQuery _query = widget.initial;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter activity',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          _choice<TransactionDateRange>(
            'Date',
            TransactionDateRange.values,
            _query.dateRange,
            (value) =>
                setState(() => _query = _query.copyWith(dateRange: value)),
            (value) => switch (value) {
              TransactionDateRange.all => 'All',
              TransactionDateRange.days7 => '7 days',
              TransactionDateRange.days30 => '30 days',
              TransactionDateRange.days90 => '90 days',
            },
          ),
          _choice<SpendingCategory?>(
            'Category',
            [null, ...SpendingCategory.values],
            _query.category,
            (value) => setState(
              () => _query = _query.copyWith(
                category: value,
                clearCategory: value == null,
              ),
            ),
            (value) => value?.label ?? 'All',
          ),
          _choice<TransactionDirection?>(
            'Direction',
            [
              null,
              TransactionDirection.incoming,
              TransactionDirection.outgoing,
            ],
            _query.direction,
            (value) => setState(
              () => _query = _query.copyWith(
                direction: value,
                clearDirection: value == null,
              ),
            ),
            (value) => switch (value) {
              null => 'All',
              TransactionDirection.incoming => 'Incoming',
              TransactionDirection.outgoing => 'Outgoing',
            },
          ),
          _choice<TransactionStatus?>(
            'Status',
            [null, ...TransactionStatus.values],
            _query.status,
            (value) => setState(
              () => _query = _query.copyWith(
                status: value,
                clearStatus: value == null,
              ),
            ),
            (value) => switch (value) {
              null => 'All',
              TransactionStatus.completed => 'Completed',
              TransactionStatus.pending => 'Pending',
              TransactionStatus.declined => 'Declined',
            },
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_query),
            child: const Text('Apply'),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  Widget _choice<T>(
    String label,
    List<T> values,
    T selected,
    ValueChanged<T> onChanged,
    String Function(T value) name,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in values)
              ChoiceChip(
                label: Text(name(value)),
                selected: value == selected,
                onSelected: (_) => onChanged(value),
              ),
          ],
        ),
      ],
    );
  }
}
