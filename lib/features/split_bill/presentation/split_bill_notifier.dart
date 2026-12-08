import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../debt/presentation/debt_notifier.dart';
import '../data/split_bill_repository.dart';

/// Represents a single "who owes whom" settlement derived from a Split Bill.
class SettlementItem {
  const SettlementItem({
    required this.from,
    required this.to,
    required this.amount,
  });

  final String from;
  final String to;
  final int amount;
}

/// Complete equal-split calculation preview before persisting.
class SplitBillCalculation {
  const SplitBillCalculation({
    required this.title,
    required this.totalAmount,
    required this.payerName,
    required this.date,
    required this.participants,
    required this.settlementItems,
  });

  final String title;
  final int totalAmount;
  final String payerName;
  final int date;
  final List<SplitShareResult> participants;
  final List<SettlementItem> settlementItems;

  int get totalReceivable =>
      settlementItems.fold(0, (sum, item) => sum + item.amount);
}

/// Immutable state for the 4-step Split Bill wizard.
class SplitBillState {
  const SplitBillState({
    this.currentStep = 1,
    this.title = '',
    this.totalAmount = 0,
    this.participants = const [],
    this.payerName = '',
    required this.selectedDate,
    this.calculation,
    this.isSaving = false,
    this.errorMessage,
  });

  final int currentStep;
  final String title;
  final int totalAmount;
  final List<String> participants;
  final String payerName;
  final int selectedDate;
  final SplitBillCalculation? calculation;
  final bool isSaving;
  final String? errorMessage;

  SplitBillState copyWith({
    int? currentStep,
    String? title,
    int? totalAmount,
    List<String>? participants,
    String? payerName,
    int? selectedDate,
    SplitBillCalculation? calculation,
    bool clearCalculation = false,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SplitBillState(
      currentStep: currentStep ?? this.currentStep,
      title: title ?? this.title,
      totalAmount: totalAmount ?? this.totalAmount,
      participants: participants ?? this.participants,
      payerName: payerName ?? this.payerName,
      selectedDate: selectedDate ?? this.selectedDate,
      calculation: clearCalculation ? null : (calculation ?? this.calculation),
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Riverpod [Notifier] managing the 4-step Split Bill wizard state and persistence.
class SplitBillNotifier extends Notifier<SplitBillState> {
  SplitBillRepository get _repository => ref.read(splitBillRepositoryProvider);

  @override
  SplitBillState build() {
    return SplitBillState(selectedDate: DateTime.now().millisecondsSinceEpoch);
  }

  void setTitle(String value) {
    state = state.copyWith(title: value, clearError: true);
  }

  void setTotalAmount(int value) {
    state = state.copyWith(totalAmount: value, clearError: true);
  }

  void setDate(int epochMillis) {
    state = state.copyWith(selectedDate: epochMillis, clearError: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// Adds a participant name if non-empty and not already present (case-insensitive).
  bool addParticipant(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;

    final alreadyExists = state.participants.any(
      (p) => p.toLowerCase() == trimmed.toLowerCase(),
    );
    if (alreadyExists) {
      state = state.copyWith(
        errorMessage: 'Peserta "$trimmed" sudah ditambahkan.',
      );
      return false;
    }

    state = state.copyWith(
      participants: [...state.participants, trimmed],
      clearError: true,
    );
    return true;
  }

  /// Removes a participant and clears [payerName] if the payer was removed.
  void removeParticipant(String name) {
    final updated = state.participants.where((p) => p != name).toList();
    final updatedPayer = state.payerName == name ? '' : state.payerName;
    state = state.copyWith(
      participants: updated,
      payerName: updatedPayer,
      clearError: true,
    );
  }

  void selectPayer(String name) {
    state = state.copyWith(payerName: name, clearError: true);
  }

  /// Validates Step 1 fields and advances to Step 2 (Select Payer).
  bool proceedFromStep1() {
    final trimmedTitle = state.title.trim();
    if (trimmedTitle.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Judul Split Bill tidak boleh kosong.',
      );
      return false;
    }
    if (state.totalAmount <= 0) {
      state = state.copyWith(errorMessage: 'Total nominal harus lebih dari 0.');
      return false;
    }
    if (state.participants.length < 2) {
      state = state.copyWith(errorMessage: 'Minimal 2 peserta diperlukan.');
      return false;
    }

    state = state.copyWith(currentStep: 2, clearError: true);
    return true;
  }

  /// Validates payer selection, computes equal split, and advances to Step 3.
  bool proceedFromStep2() {
    final trimmedPayer = state.payerName.trim();
    if (trimmedPayer.isEmpty || !state.participants.contains(trimmedPayer)) {
      state = state.copyWith(errorMessage: 'Silakan pilih siapa yang membayar.');
      return false;
    }

    try {
      final shares = SplitBillRepositoryImpl.calculateEqualShares(
        totalAmount: state.totalAmount,
        payerName: trimmedPayer,
        participantNames: state.participants,
      );
      final settlements = shares
          .where((share) => !share.isPayer)
          .map(
            (share) => SettlementItem(
              from: share.name,
              to: trimmedPayer,
              amount: share.shareAmount,
            ),
          )
          .toList();

      state = state.copyWith(
        currentStep: 3,
        calculation: SplitBillCalculation(
          title: state.title.trim(),
          totalAmount: state.totalAmount,
          payerName: trimmedPayer,
          date: state.selectedDate,
          participants: shares,
          settlementItems: settlements,
        ),
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: _extractMessage(e));
      return false;
    }
  }

  /// Advances from Step 3 (Preview) to Step 4 (Result & Confirmation).
  void proceedFromStep3() {
    if (state.calculation == null) return;
    state = state.copyWith(currentStep: 4, clearError: true);
  }

  /// Steps back inside the wizard when on Steps 2–4.
  void previousStep() {
    if (state.currentStep > 1 && !state.isSaving) {
      state = state.copyWith(
        currentStep: state.currentStep - 1,
        clearError: true,
      );
    }
  }

  /// Persists the Split Bill, generates RECEIVABLE records, and refreshes Debt state.
  Future<String?> saveSplitBill() async {
    final calc = state.calculation;
    if (calc == null || state.isSaving) return null;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final splitBillId = await _repository.createSplitBill(
        title: calc.title,
        totalAmount: calc.totalAmount,
        payerName: calc.payerName,
        participantNames: calc.participants.map((p) => p.name).toList(),
        date: calc.date,
      );

      ref.read(debtNotifierProvider.notifier).refreshLocal();
      reset();
      return splitBillId;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: _extractMessage(e),
      );
      return null;
    }
  }

  /// Resets the wizard back to Step 1 with clean defaults.
  void reset() {
    state = SplitBillState(selectedDate: DateTime.now().millisecondsSinceEpoch);
  }

  static String _extractMessage(Object error) {
    if (error is ArgumentError && error.message != null) {
      return error.message.toString();
    }
    if (error is StateError) {
      return error.message;
    }
    final text = error.toString();
    const prefix = 'Exception: ';
    return text.startsWith(prefix) ? text.substring(prefix.length) : text;
  }
}

/// Global Riverpod provider for [SplitBillNotifier].
final splitBillNotifierProvider =
    NotifierProvider<SplitBillNotifier, SplitBillState>(SplitBillNotifier.new);
