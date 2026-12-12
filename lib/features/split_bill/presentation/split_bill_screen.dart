import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import 'split_bill_notifier.dart';

/// 4-step Split Bill wizard: Setup -> Select Payer -> Equal Split Preview -> Result.
class SplitBillScreen extends ConsumerStatefulWidget {
  const SplitBillScreen({super.key});

  @override
  ConsumerState<SplitBillScreen> createState() => _SplitBillScreenState();
}

class _SplitBillScreenState extends ConsumerState<SplitBillScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _participantController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initialState = ref.read(splitBillNotifierProvider);
    _titleController.text = initialState.title;
    if (initialState.totalAmount > 0) {
      _amountController.text = initialState.totalAmount.toString();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _participantController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(int currentMillis) async {
    final current = DateTime.fromMillisecondsSinceEpoch(currentMillis);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      ref
          .read(splitBillNotifierProvider.notifier)
          .setDate(picked.millisecondsSinceEpoch);
    }
  }

  void _addParticipant() {
    final text = _participantController.text;
    final added = ref
        .read(splitBillNotifierProvider.notifier)
        .addParticipant(text);
    if (added) {
      _participantController.clear();
    }
  }

  Future<void> _saveSplitBill() async {
    final splitBillId = await ref
        .read(splitBillNotifierProvider.notifier)
        .saveSplitBill();
    if (splitBillId != null && mounted) {
      _titleController.clear();
      _amountController.clear();
      _participantController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Split Bill berhasil disimpan dan piutang dibuat.'),
        ),
      );
      context.goNamed(AppRoutes.debts);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(splitBillNotifierProvider);
    final notifier = ref.read(splitBillNotifierProvider.notifier);
    final theme = Theme.of(context);

    return PopScope(
      canPop: state.currentStep == 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && state.currentStep > 1) {
          notifier.previousStep();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (state.currentStep > 1) {
                notifier.previousStep();
              } else {
                context.pop();
              }
            },
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Buat Split Bill',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Langkah ${state.currentStep} dari 4',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            _StepIndicator(currentStep: state.currentStep, totalSteps: 4),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: switch (state.currentStep) {
                  1 => _StepOneSetup(
                    key: const ValueKey('split_step_1'),
                    titleController: _titleController,
                    amountController: _amountController,
                    participantController: _participantController,
                    state: state,
                    onTitleChanged: notifier.setTitle,
                    onAmountChanged: (raw) {
                      notifier.setTotalAmount(int.tryParse(raw) ?? 0);
                    },
                    onPickDate: () => _pickDate(state.selectedDate),
                    onAddParticipant: _addParticipant,
                    onRemoveParticipant: notifier.removeParticipant,
                    onNext: notifier.proceedFromStep1,
                  ),
                  2 => _StepTwoPayer(
                    key: const ValueKey('split_step_2'),
                    participants: state.participants,
                    payerName: state.payerName,
                    errorMessage: state.errorMessage,
                    onSelectPayer: notifier.selectPayer,
                    onNext: notifier.proceedFromStep2,
                  ),
                  3 => _StepThreePreview(
                    key: const ValueKey('split_step_3'),
                    calculation: state.calculation,
                    onNext: notifier.proceedFromStep3,
                  ),
                  _ => _StepFourResult(
                    key: const ValueKey('split_step_4'),
                    calculation: state.calculation,
                    isSaving: state.isSaving,
                    errorMessage: state.errorMessage,
                    onSave: _saveSplitBill,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.currentStep, required this.totalSteps});

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        children: List.generate(totalSteps, (index) {
          final isActive = index + 1 <= currentStep;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index < totalSteps - 1 ? 6 : 0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 4,
                decoration: BoxDecoration(
                  color: isActive
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _StepOneSetup extends StatelessWidget {
  const _StepOneSetup({
    super.key,
    required this.titleController,
    required this.amountController,
    required this.participantController,
    required this.state,
    required this.onTitleChanged,
    required this.onAmountChanged,
    required this.onPickDate,
    required this.onAddParticipant,
    required this.onRemoveParticipant,
    required this.onNext,
  });

  final TextEditingController titleController;
  final TextEditingController amountController;
  final TextEditingController participantController;
  final SplitBillState state;
  final ValueChanged<String> onTitleChanged;
  final ValueChanged<String> onAmountChanged;
  final VoidCallback onPickDate;
  final VoidCallback onAddParticipant;
  final ValueChanged<String> onRemoveParticipant;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Detail Tagihan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: titleController,
            textCapitalization: TextCapitalization.sentences,
            onChanged: onTitleChanged,
            decoration: const InputDecoration(
              labelText: 'Nama / Judul',
              hintText: 'Contoh: Makan Bareng',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: onAmountChanged,
            decoration: const InputDecoration(
              labelText: 'Total Tagihan (Rp)',
              hintText: 'Contoh: 100000',
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: onPickDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Tanggal',
                suffixIcon: Icon(
                  Icons.calendar_today,
                  size: 20,
                  color: colorScheme.primary,
                ),
              ),
              child: Text(
                LumaFormatters.formatDateFull(state.selectedDate),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Divider(color: colorScheme.outlineVariant, height: 1),
          const SizedBox(height: 18),
          Text(
            'Peserta (${state.participants.length})',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: participantController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onAddParticipant(),
                  decoration: const InputDecoration(hintText: 'Nama peserta'),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 50,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: onAddParticipant,
                  child: const Icon(Icons.add),
                ),
              ),
            ],
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 12),
            _ErrorBanner(message: state.errorMessage!),
          ],
          if (state.participants.isNotEmpty) ...[
            const SizedBox(height: 14),
            LumaCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: state.participants.map((name) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        _InitialAvatar(
                          name: name,
                          size: 34,
                          backgroundColor: colorScheme.primary.withValues(
                            alpha: 0.1,
                          ),
                          textColor: colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            name,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus $name',
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () => onRemoveParticipant(name),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 22),
          LumaButton(
            text: 'Lanjut: Pilih Payer',
            icon: Icons.arrow_forward,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _StepTwoPayer extends StatelessWidget {
  const _StepTwoPayer({
    super.key,
    required this.participants,
    required this.payerName,
    required this.errorMessage,
    required this.onSelectPayer,
    required this.onNext,
  });

  final List<String> participants;
  final String payerName;
  final String? errorMessage;
  final ValueChanged<String> onSelectPayer;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Siapa yang membayar tagihan terlebih dahulu?',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Payer adalah orang yang membayar total tagihan di awal.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              itemCount: participants.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final name = participants[index];
                final isSelected = name == payerName;
                return Material(
                  color: isSelected
                      ? colorScheme.primary.withValues(alpha: 0.1)
                      : colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.outlineVariant,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelectPayer(name),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _InitialAvatar(
                            name: name,
                            size: 44,
                            backgroundColor: isSelected
                                ? colorScheme.primary
                                : colorScheme.surfaceContainerHighest,
                            textColor: isSelected
                                ? Colors.white
                                : colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              name,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.onSurface,
                              ),
                            ),
                          ),
                          if (isSelected)
                            Icon(
                              Icons.check_circle,
                              color: colorScheme.primary,
                              size: 24,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            _ErrorBanner(message: errorMessage!),
          ],
          const SizedBox(height: 14),
          LumaButton(
            text: 'Lanjut: Lihat Perhitungan',
            enabled: payerName.isNotEmpty,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class _StepThreePreview extends StatelessWidget {
  const _StepThreePreview({
    super.key,
    required this.calculation,
    required this.onNext,
  });

  final SplitBillCalculation? calculation;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final calc = calculation;
    if (calc == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Text(
          'Pembagian Biaya',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                calc.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Total: ${LumaFormatters.formatIdr(calc.totalAmount)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Dibayar oleh: ${calc.payerName}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...calc.participants.map((participant) {
          final isPayer = participant.isPayer;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LumaCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _InitialAvatar(
                    name: participant.name,
                    size: 42,
                    backgroundColor: isPayer
                        ? AppColors.secondary.withValues(alpha: 0.12)
                        : colorScheme.primary.withValues(alpha: 0.1),
                    textColor: isPayer
                        ? AppColors.secondary
                        : colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          participant.name,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isPayer ? 'Membayar di awal' : 'Belum membayar',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    LumaFormatters.formatIdr(participant.shareAmount),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isPayer ? AppColors.secondary : AppColors.tertiary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        LumaButton(text: 'Lanjut: Lihat Hasil', onPressed: onNext),
      ],
    );
  }
}

class _StepFourResult extends StatelessWidget {
  const _StepFourResult({
    super.key,
    required this.calculation,
    required this.isSaving,
    required this.errorMessage,
    required this.onSave,
  });

  final SplitBillCalculation? calculation;
  final bool isSaving;
  final String? errorMessage;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final calc = calculation;
    if (calc == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Text(
          'Siapa Bayar Siapa?',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Berikut adalah kewajiban masing-masing peserta.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Piutang ${calc.payerName}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      LumaFormatters.formatIdr(calc.totalReceivable),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '+${calc.settlementItems.length} tagihan',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...calc.settlementItems.map((settlement) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LumaCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _InitialAvatar(
                    name: settlement.from,
                    size: 38,
                    backgroundColor: AppColors.tertiary.withValues(alpha: 0.12),
                    textColor: AppColors.tertiary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              settlement.from,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'bayar ke',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              settlement.to,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Belum Lunas',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    LumaFormatters.formatIdr(settlement.amount),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.tertiary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        if (errorMessage != null) ...[
          const SizedBox(height: 8),
          _ErrorBanner(message: errorMessage!),
        ],
        const SizedBox(height: 12),
        LumaButton(
          text: 'Simpan & Buat Tagihan',
          isLoading: isSaving,
          onPressed: onSave,
        ),
      ],
    );
  }
}

class _InitialAvatar extends StatelessWidget {
  const _InitialAvatar({
    required this.name,
    required this.size,
    required this.backgroundColor,
    required this.textColor,
  });

  final String name;
  final double size;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : '?';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: backgroundColor),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: size * 0.4,
            color: textColor,
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorSoftBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.errorRedDark, fontSize: 13),
      ),
    );
  }
}
