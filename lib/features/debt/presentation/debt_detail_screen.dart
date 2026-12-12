import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../data/debt_receivable_model.dart';
import '../data/payment_model.dart';
import 'debt_notifier.dart';

/// Detail view for a single debt or receivable showing progress, actions, and payments.
class DebtDetailScreen extends ConsumerWidget {
  const DebtDetailScreen({super.key, required this.debtId});

  final String debtId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(debtDetailProvider(debtId));
    final debtState = ref.watch(debtNotifierProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Detail Utang/Piutang',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: detail == null
          ? const Center(
              child: EmptyState(
                icon: Icons.search_off_outlined,
                title: 'Data Tidak Ditemukan',
                description:
                    'Catatan utang/piutang ini mungkin telah dihapus.',
              ),
            )
          : _DebtDetailBody(
              detail: detail,
              isSubmitting: debtState.isSubmitting,
              onAddPayment: () => context.pushNamed(
                AppRoutes.addPayment,
                pathParameters: {'id': debtId},
              ),
              onConfirmDelete: () async {
                final deleted = await ref
                    .read(debtNotifierProvider.notifier)
                    .deleteDebt(debtId);
                if (deleted && context.mounted) {
                  context.pop();
                }
              },
            ),
    );
  }
}

class _DebtDetailBody extends StatelessWidget {
  const _DebtDetailBody({
    required this.detail,
    required this.isSubmitting,
    required this.onAddPayment,
    required this.onConfirmDelete,
  });

  final DebtDetailData detail;
  final bool isSubmitting;
  final VoidCallback onAddPayment;
  final VoidCallback onConfirmDelete;

  @override
  Widget build(BuildContext context) {
    final debt = detail.debt;
    final payments = detail.payments;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final typeColor = debt.isReceivable
        ? AppColors.secondary
        : AppColors.tertiary;
    final statusColor = debt.isPaid ? AppColors.secondary : AppColors.warning;
    final progress = debt.amount > 0
        ? (debt.paidAmount / debt.amount).clamp(0.0, 1.0)
        : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        // Overview Card
        LumaCard(
          borderRadius: 24,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: typeColor.withValues(alpha: 0.12),
                    ),
                    child: Center(
                      child: Text(
                        debt.personName.isNotEmpty
                            ? debt.personName[0].toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                          color: typeColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          debt.personName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _DetailBadge(
                              label: debt.isReceivable ? 'Piutang' : 'Utang',
                              color: typeColor,
                            ),
                            if (debt.isSplitBill)
                              _DetailBadge(
                                label: 'Split Bill',
                                color: colorScheme.primary,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Divider(color: colorScheme.outlineVariant, height: 1),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _AmountColumn(
                      label: 'Total Kewajiban',
                      value: LumaFormatters.formatIdr(debt.amount),
                      valueColor: colorScheme.onSurface,
                    ),
                  ),
                  Expanded(
                    child: _AmountColumn(
                      label: 'Sudah Dibayar',
                      value: LumaFormatters.formatIdr(debt.paidAmount),
                      valueColor: AppColors.secondary,
                    ),
                  ),
                  Expanded(
                    child: _AmountColumn(
                      label: 'Sisa',
                      value: LumaFormatters.formatIdr(detail.remainingAmount),
                      valueColor: typeColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tanggal',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        LumaFormatters.formatDateFull(debt.date),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        debt.isPaid ? Icons.check_circle : Icons.schedule,
                        color: statusColor,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        debt.isPaid ? 'Lunas' : 'Belum Lunas',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (debt.description.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Divider(color: colorScheme.outlineVariant, height: 1),
                const SizedBox(height: 12),
                Text(
                  'Catatan',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  debt.description,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Progress Card
        LumaCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Progres Pembayaran',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: debt.isPaid
                          ? AppColors.secondary
                          : colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  color: debt.isPaid
                      ? AppColors.secondary
                      : colorScheme.primary,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Add Payment or Settled Banner
        if (!debt.isPaid)
          LumaButton(
            text: 'Catat Pembayaran',
            icon: Icons.payments_outlined,
            onPressed: isSubmitting ? null : onAddPayment,
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: AppColors.secondary, size: 20),
                SizedBox(width: 8),
                Text(
                  'Kewajiban ini sudah lunas',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        // Delete Button
        LumaButton(
          text: 'Hapus Utang/Piutang',
          icon: Icons.delete_outline,
          backgroundColor: AppColors.errorRedDark,
          foregroundColor: Colors.white,
          isLoading: isSubmitting,
          onPressed: () => _showDeleteConfirmation(context, debt),
        ),
        const SizedBox(height: 16),
        const SectionHeader(title: 'Riwayat Pembayaran'),
        const SizedBox(height: 4),
        if (payments.isEmpty)
          if (debt.paidAmount > 0)
            _PaymentHistoryCard(
              payment: PaymentModel(
                id: 'legacy',
                debtReceivableId: debt.id,
                amount: debt.paidAmount,
                paymentDate: debt.date,
                note: 'Pembayaran Tercatat',
                createdAt: debt.createdAt,
              ),
            )
          else
            LumaCard(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Belum ada pembayaran.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
        else
          ...payments.map(
            (payment) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PaymentHistoryCard(payment: payment),
            ),
          ),
      ],
    );
  }

  Future<void> _showDeleteConfirmation(
    BuildContext context,
    DebtReceivableModel debt,
  ) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.errorSoftBg,
              ),
              child: const Icon(
                Icons.delete_outline,
                color: AppColors.errorRed,
                size: 24,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Hapus Catatan Ini?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Catatan ${debt.isReceivable ? 'piutang' : 'utang'} dengan '
              '${debt.personName} sebesar ${LumaFormatters.formatIdr(debt.amount)} '
              'akan dihapus secara permanen.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      debt.personName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    LumaFormatters.formatIdr(debt.amount),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.errorRed,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorRedDark,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      onConfirmDelete();
    }
  }
}

class _DetailBadge extends StatelessWidget {
  const _DetailBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _AmountColumn extends StatelessWidget {
  const _AmountColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _PaymentHistoryCard extends StatelessWidget {
  const _PaymentHistoryCard({required this.payment});

  final PaymentModel payment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LumaCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LumaFormatters.formatDateFull(payment.paymentDate),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (payment.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    payment.note,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            LumaFormatters.formatIdr(payment.amount),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
