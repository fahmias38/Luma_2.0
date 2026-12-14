import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/debt_receivable_model.dart';
import '../data/debt_receivable_repository.dart';
import '../data/payment_model.dart';

enum DebtFilter { all, debt, receivable }

enum DebtStatusFilter { all, unpaid, paid }

class DebtState {
  const DebtState({
    this.allItems = const [],
    this.typeFilter = DebtFilter.all,
    this.statusFilter = DebtStatusFilter.all,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final List<DebtReceivableModel> allItems;
  final DebtFilter typeFilter;
  final DebtStatusFilter statusFilter;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  List<DebtReceivableModel> get debtItems =>
      allItems.where((d) => d.type == 'DEBT').toList();

  List<DebtReceivableModel> get receivableItems =>
      allItems.where((d) => d.type == 'RECEIVABLE').toList();

  int get totalUnpaidDebt =>
      debtItems.fold(0, (sum, d) => sum + d.remainingAmount);

  int get totalUnpaidReceivable =>
      receivableItems.fold(0, (sum, d) => sum + d.remainingAmount);

  List<DebtReceivableModel> get filteredItems {
    final byType = switch (typeFilter) {
      DebtFilter.all => allItems,
      DebtFilter.debt => debtItems,
      DebtFilter.receivable => receivableItems,
    };

    return switch (statusFilter) {
      DebtStatusFilter.all => byType,
      DebtStatusFilter.paid => byType.where((d) => d.isPaid).toList(),
      DebtStatusFilter.unpaid => byType.where((d) => !d.isPaid).toList(),
    };
  }

  DebtState copyWith({
    List<DebtReceivableModel>? allItems,
    DebtFilter? typeFilter,
    DebtStatusFilter? statusFilter,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DebtState(
      allItems: allItems ?? this.allItems,
      typeFilter: typeFilter ?? this.typeFilter,
      statusFilter: statusFilter ?? this.statusFilter,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DebtDetailData {
  const DebtDetailData({
    required this.debt,
    required this.payments,
    required this.remainingAmount,
  });

  final DebtReceivableModel debt;
  final List<PaymentModel> payments;
  final int remainingAmount;
}

class DebtNotifier extends Notifier<DebtState> {
  DebtReceivableRepository get _repository =>
      ref.read(debtReceivableRepositoryProvider);

  @override
  DebtState build() {
    final localItems = _repository.getDebts();
    Future.microtask(() => loadDebts(clearError: false));
    return DebtState(allItems: localItems);
  }

  Future<void> loadDebts({bool clearError = true}) async {
    if (state.isSubmitting) return;
    state = state.copyWith(isLoading: true, clearError: clearError);
    try {
      await _repository.syncRemoteDebts();
      final items = _repository.getDebts();
      state = state.copyWith(allItems: items, isLoading: false);
    } catch (e) {
      final items = _repository.getDebts();
      state = state.copyWith(
        allItems: items,
        isLoading: false,
        errorMessage: _extractMessage(e),
      );
    }
  }

  void setTypeFilter(DebtFilter filter) {
    state = state.copyWith(typeFilter: filter);
  }

  void setStatusFilter(DebtStatusFilter filter) {
    state = state.copyWith(statusFilter: filter);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void refreshLocal() {
    state = state.copyWith(allItems: _repository.getDebts(), clearError: true);
  }

  Future<bool> addDebt({
    required String personName,
    required String type,
    required int amount,
    required String description,
    required int date,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final model = DebtReceivableModel(
        id: '',
        userId: '',
        personName: personName.trim(),
        type: type,
        amount: amount,
        paidAmount: 0,
        description: description.trim(),
        date: date,
        source: 'MANUAL',
        status: 'UNPAID',
        createdAt: now,
        updatedAt: now,
      );
      await _repository.insertDebt(model);
      state = state.copyWith(
        allItems: _repository.getDebts(),
        isSubmitting: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
      return false;
    }
  }

  Future<bool> addPayment({
    required String debtId,
    required int amount,
    required int paymentDate,
    String note = '',
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.addPayment(
        debtId: debtId,
        amount: amount,
        paymentDate: paymentDate,
        note: note.trim(),
      );
      state = state.copyWith(
        allItems: _repository.getDebts(),
        isSubmitting: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
      return false;
    }
  }

  Future<bool> deleteDebt(String debtId) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.deleteDebt(debtId);
      state = state.copyWith(
        allItems: _repository.getDebts(),
        isSubmitting: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
      return false;
    }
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

final debtNotifierProvider = NotifierProvider<DebtNotifier, DebtState>(
  DebtNotifier.new,
);

final debtDetailProvider = Provider.family<DebtDetailData?, String>((
  ref,
  debtId,
) {
  final debtState = ref.watch(debtNotifierProvider);
  final repo = ref.watch(debtReceivableRepositoryProvider);

  DebtReceivableModel? debt;
  for (final item in debtState.allItems) {
    if (item.id == debtId) {
      debt = item;
      break;
    }
  }
  debt ??= repo.getDebtById(debtId);
  if (debt == null) return null;

  final payments = repo.getPaymentsForDebt(debtId);
  return DebtDetailData(
    debt: debt,
    payments: payments,
    remainingAmount: debt.remainingAmount,
  );
});
