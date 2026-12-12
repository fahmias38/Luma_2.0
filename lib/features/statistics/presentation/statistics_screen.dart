import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'statistics_notifier.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(statisticsNotifierProvider);
    final data = state.data;

    return Scaffold(
      backgroundColor: AppColors.canvasBackground,
      appBar: AppBar(
        title: const Text('Statistik Keuangan'),
        backgroundColor: AppColors.cardBackground,
        foregroundColor: AppColors.textDark,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildMonthNavigator(context, ref, state.currentDate),
          if (data == null)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (data.totalIncome == 0 && data.totalExpense == 0)
            const Expanded(
              child: EmptyState(
                icon: Icons.pie_chart_outline,
                title: 'Tidak Ada Data',
                description: 'Belum ada transaksi di bulan ini.',
              ),
            )
          else
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: _buildComparisonCard(context, data),
                    ),
                  ),
                  if (data.topCategoryName != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: _buildTopCategoryHighlight(context, data),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: _buildCategoryBreakdownCard(context, data),
                    ),
                  ),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMonthNavigator(BuildContext context, WidgetRef ref, DateTime currentDate) {
    return Container(
      color: AppColors.cardBackground,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => ref.read(statisticsNotifierProvider.notifier).previousMonth(),
          ),
          Text(
            LumaFormatters.formatMonthYear(currentDate),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => ref.read(statisticsNotifierProvider.notifier).nextMonth(),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonCard(BuildContext context, dynamic data) {
    final double maxVal = (data.totalIncome > data.totalExpense ? data.totalIncome : data.totalExpense).toDouble();
    final double incomeRatio = maxVal > 0 ? data.totalIncome / maxVal : 0;
    final double expenseRatio = maxVal > 0 ? data.totalExpense / maxVal : 0;

    return LumaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Pemasukan vs Pengeluaran'),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(
                      LumaFormatters.formatIdr(data.totalIncome),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 120 * incomeRatio,
                      width: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Pemasukan', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      LumaFormatters.formatIdr(data.totalExpense),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.tertiary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 120 * expenseRatio,
                      width: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.tertiary,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('Pengeluaran', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopCategoryHighlight(BuildContext context, dynamic data) {
    return LumaCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pengeluaran Terbesar',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  data.topCategoryName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark),
                ),
              ],
            ),
          ),
          AmountText(amount: data.topCategoryAmount, isIncome: false, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdownCard(BuildContext context, dynamic data) {
    return LumaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Rincian Pengeluaran'),
          const SizedBox(height: 16),
          ...data.categoryBreakdown.map<Widget>((entry) {
            final double percent = data.totalExpense > 0 ? (entry.value / data.totalExpense) : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w500)),
                      Text('${(percent * 100).toStringAsFixed(1)}%', style: const TextStyle(color: AppColors.textMuted)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: percent,
                          backgroundColor: AppColors.inputBackground,
                          color: AppColors.tertiary,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 100, // Fixed width for alignment
                        child: AmountText(
                          amount: entry.value,
                          isIncome: false,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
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
