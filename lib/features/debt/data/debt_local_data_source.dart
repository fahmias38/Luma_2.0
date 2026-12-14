import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/sync_status.dart';
import 'debt_receivable_model.dart';
import 'payment_model.dart';

class DebtLocalDataSource {
  DebtLocalDataSource({
    Box<DebtReceivableModel>? debtBox,
    Box<PaymentModel>? paymentBox,
  }) : _debtBox = debtBox,
       _paymentBox = paymentBox;

  final Box<DebtReceivableModel>? _debtBox;
  final Box<PaymentModel>? _paymentBox;

  Box<DebtReceivableModel> get _debts =>
      _debtBox ?? Hive.box<DebtReceivableModel>(AppConstants.debtReceivablesBox);

  Box<PaymentModel> get _payments =>
      _paymentBox ?? Hive.box<PaymentModel>(AppConstants.paymentsBox);

  List<DebtReceivableModel> getAllDebts({
    String? userId,
    bool includePendingDelete = false,
  }) {
    final items = _debts.values.where((item) {
      if (!includePendingDelete &&
          item.syncStatus == SyncStatus.pendingDelete) {
        return false;
      }
      if (userId != null && userId.isNotEmpty && item.userId != userId) {
        return false;
      }
      return true;
    }).toList();

    items.sort((a, b) {
      final dateCompare = b.date.compareTo(a.date);
      if (dateCompare != 0) return dateCompare;
      return b.createdAt.compareTo(a.createdAt);
    });
    return items;
  }

  DebtReceivableModel? getDebtById(String id) {
    final item = _debts.get(id);
    if (item == null || item.syncStatus == SyncStatus.pendingDelete) {
      return null;
    }
    return item;
  }

  Future<void> saveDebt(DebtReceivableModel debt) async {
    await _debts.put(debt.id, debt);
  }

  Future<void> saveDebts(List<DebtReceivableModel> debts) async {
    if (debts.isEmpty) return;
    await _debts.putAll({for (final d in debts) d.id: d});
  }

  Future<void> deleteDebtPermanently(String id) async {
    await _debts.delete(id);
  }

  List<PaymentModel> getPaymentsForDebt(
    String debtId, {
    bool includePendingDelete = false,
  }) {
    final items = _payments.values.where((p) {
      if (p.debtReceivableId != debtId) return false;
      if (!includePendingDelete && p.syncStatus == SyncStatus.pendingDelete) {
        return false;
      }
      return true;
    }).toList();

    items.sort((a, b) {
      final dateCompare = b.paymentDate.compareTo(a.paymentDate);
      if (dateCompare != 0) return dateCompare;
      return b.createdAt.compareTo(a.createdAt);
    });
    return items;
  }

  List<PaymentModel> getAllPayments({bool includePendingDelete = false}) {
    return _payments.values.where((p) {
      if (!includePendingDelete && p.syncStatus == SyncStatus.pendingDelete) {
        return false;
      }
      return true;
    }).toList();
  }

  int getTotalPaidForDebt(String debtId) {
    return getPaymentsForDebt(
      debtId,
    ).fold(0, (sum, payment) => sum + payment.amount);
  }

  Future<void> savePayment(PaymentModel payment) async {
    await _payments.put(payment.id, payment);
  }

  Future<void> savePayments(List<PaymentModel> payments) async {
    if (payments.isEmpty) return;
    await _payments.putAll({for (final p in payments) p.id: p});
  }

  Future<void> deletePaymentsForDebtPermanently(String debtId) async {
    final keysToDelete = _payments.values
        .where((p) => p.debtReceivableId == debtId)
        .map((p) => p.id)
        .toList();
    if (keysToDelete.isNotEmpty) {
      await _payments.deleteAll(keysToDelete);
    }
  }

  Stream<BoxEvent> watchDebts() => _debts.watch();

  Stream<BoxEvent> watchPayments() => _payments.watch();
}
