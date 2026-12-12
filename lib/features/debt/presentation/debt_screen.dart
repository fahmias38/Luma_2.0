import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../data/debt_receivable_model.dart';
import 'debt_notifier.dart';

/// Main Debt & Receivable screen displaying summary cards, dual filters, and records.
class DebtScreen extends ConsumerWidget {
  const DebtScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtState = ref.watch(debtNotifierProvider);
    final notifier = ref.read(debtNotifierProvider.notifier);
    final filteredItems = debtState.filteredItems;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Utang & Piutang',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'split_bill_fab',
            tooltip: 'Split Bill',
            backgroundColor: AppColors.secondary,
            foregroundColor: Colors.white,
            onPressed: () => context.pushNamed(AppRoutes.splitBill),
            child: const Icon(Icons.call_split),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'add_debt_fab',
            tooltip: 'Tambah Catatan',
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: Colors.white,
            shape: const CircleBorder(),
            onPressed: () => context.pushNamed(AppRoutes.addDebt),
            child: const Icon(Icons.add),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            const SizedBox(height: 8),
            // Type Filter Chips (Semua / Utang Saya / Piutang)
            Row(
              children: [
                Expanded(
                  child: _TypeFilterChip(
                    label: 'Semua',
                    selected: debtState.typeFilter == DebtFilter.all,
                    onTap: () => notifier.setTypeFilter(DebtFilter.all),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TypeFilterChip(
                    label: 'Utang Saya',
                    selected: debtState.typeFilter == DebtFilter.debt,
                    onTap: () => notifier.setTypeFilter(DebtFilter.debt),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TypeFilterChip(
                    label: 'Piutang',
                    selected: debtState.typeFilter == DebtFilter.receivable,
                    onTap: () => notifier.setTypeFilter(DebtFilter.receivable),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Status Filter Chips (Semua Status / Belum Lunas / Lunas)
            Row(
              children: [
                Expanded(
                  child: _StatusFilterChip(
                    label: 'Semua Status',
                    selected: debtState.statusFilter == DebtStatusFilter.all,
                    onTap: () => notifier.setStatusFilter(DebtStatusFilter.all),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatusFilterChip(
                    label: 'Belum Lunas',
                    selected: debtState.statusFilter == DebtStatusFilter.unpaid,
                    onTap: () =>
                        notifier.setStatusFilter(DebtStatusFilter.unpaid),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _StatusFilterChip(
                    label: 'Lunas',
                    selected: debtState.statusFilter == DebtStatusFilter.paid,
                    onTap: () =>
                        notifier.setStatusFilter(DebtStatusFilter.paid),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Summary Cards
            _DebtSummaryCards(
              totalDebt: debtState.totalUnpaidDebt,
              totalReceivable: debtState.totalUnpaidReceivable,
            ),
            const SizedBox(height: 16),
            // Debt/Receivable List
            Expanded(
              child: RefreshIndicator(
                onRefresh: notifier.loadDebts,
                child: _buildListContent(
                  context: context,
                  debtState: debtState,
                  filteredItems: filteredItems,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListContent({
    required BuildContext context,
    required DebtState debtState,
    required List<DebtReceivableModel> filteredItems,
  }) {
    if (debtState.isLoading && debtState.allItems.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (debtState.errorMessage != null && debtState.allItems.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 48),
          EmptyState(
            icon: Icons.error_outline,
            title: 'Gagal Memuat Data',
            description: debtState.errorMessage!,
          ),
        ],
      );
    }

    if (filteredItems.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 48),
          EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Belum Ada Catatan',
            description:
                'Belum ada catatan utang atau piutang untuk filter ini.',
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 132),
      itemCount: filteredItems.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = filteredItems[index];
        return _DebtItemCard(
          item: item,
          onTap: () => context.pushNamed(
            AppRoutes.debtDetail,
            pathParameters: {'id': item.id},
          ),
        );
      },
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  const _TypeFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colorScheme.primary : colorScheme.surface,
      shape: StadiumBorder(
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? AppColors.secondary.withValues(alpha: 0.16)
          : colorScheme.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? AppColors.secondary
              : colorScheme.outline.withValues(alpha: 0.35),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 32,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected
                      ? AppColors.secondary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DebtSummaryCards extends StatelessWidget {
  const _DebtSummaryCards({
    required this.totalDebt,
    required this.totalReceivable,
  });

  final int totalDebt;
  final int totalReceivable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final innerBg = theme.brightness == Brightness.light
        ? AppColors.canvasBackground
        : AppColors.neutralDark;

    return LumaCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 20,
      child: Row(
        children: [
          Expanded(
            child: _SummaryMiniCard(
              title: 'Utang Saya',
              amount: totalDebt,
              icon: Icons.arrow_upward,
              accentColor: AppColors.tertiary,
              backgroundColor: innerBg,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SummaryMiniCard(
              title: 'Piutang Saya',
              amount: totalReceivable,
              icon: Icons.arrow_downward,
              accentColor: AppColors.secondary,
              backgroundColor: innerBg,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.accentColor,
    required this.backgroundColor,
  });

  final String title;
  final int amount;
  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor.withValues(alpha: 0.15),
                ),
                child: Icon(icon, size: 16, color: accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            LumaFormatters.formatIdr(amount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _DebtItemCard extends StatelessWidget {
  const _DebtItemCard({required this.item, required this.onTap});

  final DebtReceivableModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accentColor = item.isDebt ? AppColors.tertiary : AppColors.secondary;

    return LumaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accentColor.withValues(alpha: 0.14),
            ),
            child: Icon(
              item.isDebt ? Icons.arrow_upward : Icons.arrow_downward,
              color: accentColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.personName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _TagChip(
                      label: item.isDebt ? 'Utang' : 'Piutang',
                      color: accentColor,
                    ),
                    if (item.isSplitBill)
                      _TagChip(
                        label: 'Split Bill',
                        color: colorScheme.primary,
                      ),
                    Text(
                      LumaFormatters.formatDateShort(item.date),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                LumaFormatters.formatIdr(item.amount),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: item.isPaid
                      ? colorScheme.onSurfaceVariant
                      : colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              if (item.isPaid)
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 12,
                      color: AppColors.secondary,
                    ),
                    SizedBox(width: 3),
                    Text(
                      'Lunas',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  'Sisa: ${LumaFormatters.formatIdr(item.remainingAmount)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.tertiary,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right,
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
