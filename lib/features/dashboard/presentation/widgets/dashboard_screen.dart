import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/auth_notifier.dart';
import '../dashboard_notifier.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final dashboardState = ref.watch(dashboardNotifierProvider);
    final data = dashboardState.data;

    final userName = authState.user?.fullName ?? 'Pengguna';
    final currentMonthLabel = LumaFormatters.formatMonthYear(DateTime.now());

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.read(dashboardNotifierProvider.notifier).build();
          },
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, $userName',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              currentMonthLabel,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.6),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Stack(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.notifications_outlined),
                            onPressed: () {
                              context.push('/notifications');
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (data == null)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: _buildHeroBalanceCard(context, data.balance),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: _buildQuickActions(context),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: _buildPeriodFilter(
                      context,
                      ref,
                      dashboardState.period,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: _buildIncomeExpenseCard(context, data),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: _buildDebtSummaryCard(context, data),
                  ),
                ),
                if (data.topExpenseCategories.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: _buildTopCategoriesCard(context, data),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SectionHeader(title: 'Transaksi Terakhir'),
                        TextButton(
                          onPressed: () => context.go('/transactions'),
                          child: const Text('Lihat Semua'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (data.recentTransactions.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 24.0,
                      ),
                      child: EmptyState(
                        title: 'Tidak Ada Transaksi',
                        description: 'Belum ada transaksi bulan ini.',
                        icon: Icons.receipt_long_outlined,
                      ),
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final tx = data.recentTransactions[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 4.0,
                        ),
                        child: TransactionItem(
                          title: tx.note.isNotEmpty ? tx.note : tx.category,
                          category: tx.wallet,
                          amount: tx.amount,
                          isIncome: tx.type == 'INCOME',
                          icon: tx.type == 'INCOME'
                              ? Icons.south_west
                              : Icons.north_east,
                          onTap: () {
                            context.go('/transactions');
                          },
                        ),
                      );
                    }, childCount: data.recentTransactions.length),
                  ),
                const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBalanceCard(BuildContext context, int balance) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Total Saldo',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            LumaFormatters.formatIdr(
              balance,
              isIncome: null,
            ), // Do not force sign prefix
            style: theme.textTheme.displayMedium?.copyWith(
              color: theme.colorScheme.onSurface,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _ActionColumn(
          icon: Icons.add_circle_outline,
          label: 'Catat',
          onTap: () => context.go('/transactions'),
        ),
        _ActionColumn(
          icon: Icons.receipt_outlined,
          label: 'Split Bill',
          onTap: () => context.push('/split-bill'),
        ),
      ],
    );
  }

  Widget _buildPeriodFilter(
    BuildContext context,
    WidgetRef ref,
    DashboardPeriod period,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final darkBg = isDark ? AppColors.surfaceDark : AppColors.cardBackground;
    final activeBgColor = isDark
        ? AppColors.tertiary.withValues(alpha: 0.3)
        : AppColors.primary;
    final activeTextColor = isDark ? Colors.white : theme.colorScheme.onPrimary;
    final inactiveTextColor = isDark
        ? theme.colorScheme.onSurfaceVariant
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      decoration: BoxDecoration(
        color: darkBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => ref
                  .read(dashboardNotifierProvider.notifier)
                  .setPeriod(DashboardPeriod.month),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: period == DashboardPeriod.month
                      ? activeBgColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Bulan Ini',
                  style: TextStyle(
                    color: period == DashboardPeriod.month
                        ? activeTextColor
                        : inactiveTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => ref
                  .read(dashboardNotifierProvider.notifier)
                  .setPeriod(DashboardPeriod.all),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: period == DashboardPeriod.all
                      ? activeBgColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Semua',
                  style: TextStyle(
                    color: period == DashboardPeriod.all
                        ? activeTextColor
                        : inactiveTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeExpenseCard(BuildContext context, dynamic data) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final incomeTextColor = isDark ? Colors.white : AppColors.secondary;
    final expenseTextColor = isDark ? Colors.white : AppColors.tertiary;
    final incomeAmountStyle = isDark
        ? const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.white,
          )
        : const TextStyle(fontWeight: FontWeight.bold, fontSize: 16);
    final expenseAmountStyle = isDark
        ? const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.white,
          )
        : const TextStyle(fontWeight: FontWeight.bold, fontSize: 16);

    return LumaCard(
      backgroundColor: cardBg,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.secondary.withValues(alpha: 0.2)
                            : AppColors.secondary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_downward,
                        color: incomeTextColor,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Pemasukan',
                      style: TextStyle(
                        color: isDark ? Colors.white : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AmountText(
                  amount: data.totalIncome,
                  isIncome: true,
                  style: incomeAmountStyle,
                ),
              ],
            ),
          ),
          Container(width: 1, height: 40, color: AppColors.borderSubtle),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.tertiary.withValues(alpha: 0.2)
                            : AppColors.tertiary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_upward,
                        color: expenseTextColor,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Pengeluaran',
                      style: TextStyle(
                        color: isDark ? Colors.white : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AmountText(
                  amount: data.totalExpense,
                  isIncome: false,
                  style: expenseAmountStyle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDebtSummaryCard(BuildContext context, dynamic data) {
    return LumaCard(
      onTap: () => context.go('/debts'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Ringkasan Utang Piutang'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Utang (${data.unpaidDebtCount})',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    AmountText(
                      amount: data.totalUnpaidDebt,
                      isIncome: false,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Piutang (${data.unpaidReceivableCount})',
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    AmountText(
                      amount: data.totalUnpaidReceivable,
                      isIncome: true,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopCategoriesCard(BuildContext context, dynamic data) {
    return LumaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Top Kategori Pengeluaran'),
          const SizedBox(height: 16),
          ...data.topExpenseCategories.map<Widget>((entry) {
            final double percent = data.totalExpense > 0
                ? (entry.value / data.totalExpense)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      AmountText(amount: entry.value, isIncome: false),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: percent > 1.0 ? 1.0 : percent,
                    backgroundColor: AppColors.inputBackground,
                    color: AppColors.warning,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

class _ActionColumn extends StatelessWidget {
  const _ActionColumn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final circleColor = isDark
        ? AppColors.primary.withValues(alpha: 0.1)
        : AppColors.primary.withValues(alpha: 0.1);
    final iconColor = isDark ? Colors.white : AppColors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: circleColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
