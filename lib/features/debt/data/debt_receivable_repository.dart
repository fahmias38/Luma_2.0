import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/storage/sync_status.dart';
import 'debt_local_data_source.dart';
import 'debt_receivable_model.dart';
import 'debt_remote_data_source.dart';
import 'payment_model.dart';

/// Repository contract for managing debts, receivables, and installment payments.
abstract class DebtReceivableRepository {
  List<DebtReceivableModel> getDebts();

  DebtReceivableModel? getDebtById(String id);

  List<PaymentModel> getPaymentsForDebt(String debtId);

  Future<String> insertDebt(DebtReceivableModel debt);

  Future<void> updateDebt(DebtReceivableModel debt);

  Future<void> deleteDebt(String id);

  Future<void> addPayment({
    required String debtId,
    required int amount,
    required int paymentDate,
    String note = '',
  });

  Future<void> syncRemoteDebts();
}

/// Offline-first Hive + Supabase implementation of [DebtReceivableRepository].
class DebtReceivableRepositoryImpl implements DebtReceivableRepository {
  DebtReceivableRepositoryImpl(
    this._localDataSource,
    this._remoteDataSource,
    this._client, {
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final DebtLocalDataSource _localDataSource;
  final DebtRemoteDataSource _remoteDataSource;
  final SupabaseClient _client;
  final Uuid _uuid;

  String? get _currentUserId => _client.auth.currentUser?.id;

  @override
  List<DebtReceivableModel> getDebts() {
    return _localDataSource.getAllDebts(userId: _currentUserId);
  }

  @override
  DebtReceivableModel? getDebtById(String id) {
    return _localDataSource.getDebtById(id);
  }

  @override
  List<PaymentModel> getPaymentsForDebt(String debtId) {
    return _localDataSource.getPaymentsForDebt(debtId);
  }

  @override
  Future<String> insertDebt(DebtReceivableModel debt) async {
    final trimmedName = debt.personName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Nama tidak boleh kosong.');
    }
    if (debt.amount <= 0) {
      throw ArgumentError('Nominal harus lebih dari 0.');
    }
    if (debt.type != 'DEBT' && debt.type != 'RECEIVABLE') {
      throw ArgumentError('Tipe harus DEBT atau RECEIVABLE.');
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final resolvedUserId = _currentUserId ?? debt.userId;
    final id = debt.id.isEmpty ? _uuid.v4() : debt.id;

    // Status is always derived from paidAmount (initially 0 -> UNPAID).
    final toSave = debt.copyWith(
      id: id,
      userId: resolvedUserId,
      personName: trimmedName,
      description: debt.description.trim(),
      paidAmount: 0,
      status: 'UNPAID',
      createdAt: debt.createdAt > 0 ? debt.createdAt : now,
      updatedAt: now,
      syncStatus: SyncStatus.pendingUpsert,
    );

    await _localDataSource.saveDebt(toSave);

    try {
      await _remoteDataSource.upsertDebt(toSave);
      await _localDataSource.saveDebt(
        toSave.copyWith(syncStatus: SyncStatus.synced),
      );
    } catch (_) {
      // Keep pendingUpsert when offline; replayed on next sync.
    }

    return id;
  }

  @override
  Future<void> updateDebt(DebtReceivableModel debt) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final resolvedUserId = _currentUserId ?? debt.userId;
    final derivedStatus = debt.paidAmount >= debt.amount ? 'PAID' : 'UNPAID';

    final toSave = debt.copyWith(
      userId: resolvedUserId,
      status: derivedStatus,
      updatedAt: now,
      syncStatus: SyncStatus.pendingUpsert,
    );

    await _localDataSource.saveDebt(toSave);

    try {
      await _remoteDataSource.upsertDebt(toSave);
      await _localDataSource.saveDebt(
        toSave.copyWith(syncStatus: SyncStatus.synced),
      );
    } catch (_) {
      // Keep pendingUpsert when offline.
    }
  }

  @override
  Future<void> deleteDebt(String id) async {
    final existing = _localDataSource.getDebtById(id);
    await _localDataSource.deletePaymentsForDebtPermanently(id);

    if (existing != null) {
      await _localDataSource.saveDebt(
        existing.copyWith(
          syncStatus: SyncStatus.pendingDelete,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }

    try {
      await _remoteDataSource.deletePaymentsForDebt(id);
      await _remoteDataSource.deleteDebt(id);
      await _localDataSource.deleteDebtPermanently(id);
    } catch (_) {
      // Keep pendingDelete in Hive so remote delete replays when back online.
    }
  }

  @override
  Future<void> addPayment({
    required String debtId,
    required int amount,
    required int paymentDate,
    String note = '',
  }) async {
    final debt = _localDataSource.getDebtById(debtId);
    if (debt == null) {
      throw StateError('Catatan utang/piutang tidak ditemukan.');
    }

    final currentPaid = _localDataSource.getTotalPaidForDebt(debtId);
    final remaining = debt.amount - currentPaid;

    if (amount <= 0) {
      throw ArgumentError('Nominal pembayaran harus lebih dari 0.');
    }
    if (amount > remaining) {
      throw ArgumentError(
        'Nominal pembayaran melebihi sisa kewajiban ($remaining).',
      );
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final payment = PaymentModel(
      id: _uuid.v4(),
      debtReceivableId: debtId,
      amount: amount,
      paymentDate: paymentDate,
      note: note.trim(),
      createdAt: now,
      syncStatus: SyncStatus.pendingUpsert,
    );

    await _localDataSource.savePayment(payment);

    final newPaidAmount = _localDataSource.getTotalPaidForDebt(debtId);
    final newStatus = newPaidAmount >= debt.amount ? 'PAID' : 'UNPAID';

    final updatedDebt = debt.copyWith(
      paidAmount: newPaidAmount,
      status: newStatus,
      updatedAt: now,
      syncStatus: SyncStatus.pendingUpsert,
    );
    await _localDataSource.saveDebt(updatedDebt);

    try {
      await _remoteDataSource.upsertPayment(payment);
      await _localDataSource.savePayment(
        payment.copyWith(syncStatus: SyncStatus.synced),
      );
      await _remoteDataSource.upsertDebt(updatedDebt);
      await _localDataSource.saveDebt(
        updatedDebt.copyWith(syncStatus: SyncStatus.synced),
      );
    } catch (_) {
      // Keep pendingUpsert on payment/debt if offline.
    }
  }

  @override
  Future<void> syncRemoteDebts() async {
    final userId = _currentUserId;
    if (userId == null || userId.isEmpty) return;

    try {
      final allLocalDebts = _localDataSource.getAllDebts(
        userId: userId,
        includePendingDelete: true,
      );

      // 1. Replay pending deletes first so deleted records are not resurrected.
      final pendingDeletes = allLocalDebts
          .where((d) => d.syncStatus == SyncStatus.pendingDelete)
          .toList();
      for (final item in pendingDeletes) {
        await _remoteDataSource.deletePaymentsForDebt(item.id);
        await _remoteDataSource.deleteDebt(item.id);
        await _localDataSource.deleteDebtPermanently(item.id);
      }

      // 2. Push pending debt upserts.
      final pendingUpserts = allLocalDebts
          .where((d) => d.syncStatus == SyncStatus.pendingUpsert)
          .toList();
      if (pendingUpserts.isNotEmpty) {
        await _remoteDataSource.upsertDebts(pendingUpserts);
        await _localDataSource.saveDebts(
          pendingUpserts
              .map((d) => d.copyWith(syncStatus: SyncStatus.synced))
              .toList(),
        );
      }

      // 3. Push pending payment upserts.
      final pendingPayments = _localDataSource
          .getAllPayments()
          .where((p) => p.syncStatus == SyncStatus.pendingUpsert)
          .toList();
      if (pendingPayments.isNotEmpty) {
        await _remoteDataSource.upsertPayments(pendingPayments);
        await _localDataSource.savePayments(
          pendingPayments
              .map((p) => p.copyWith(syncStatus: SyncStatus.synced))
              .toList(),
        );
      }

      // 4. Fetch remote debts and merge into Hive without overwriting local pending changes.
      final localById = {
        for (final d in _localDataSource.getAllDebts(
          userId: userId,
          includePendingDelete: true,
        ))
          d.id: d,
      };
      final remoteDebts = await _remoteDataSource.fetchDebts(userId);
      final mergedDebts = <DebtReceivableModel>[];
      for (final remote in remoteDebts) {
        final local = localById[remote.id];
        if (local != null && local.syncStatus != SyncStatus.synced) {
          continue;
        }
        mergedDebts.add(remote.copyWith(syncStatus: SyncStatus.synced));
      }
      await _localDataSource.saveDebts(mergedDebts);

      // 5. Fetch remote payments for this user's debts and merge cleanly.
      final debtIds = _localDataSource
          .getAllDebts(userId: userId)
          .map((d) => d.id)
          .toList();
      final remotePayments = await _remoteDataSource.fetchPaymentsForDebtIds(
        debtIds,
      );
      final localPaymentsById = {
        for (final p in _localDataSource.getAllPayments()) p.id: p,
      };
      final mergedPayments = <PaymentModel>[];
      for (final remote in remotePayments) {
        final local = localPaymentsById[remote.id];
        if (local != null && local.syncStatus != SyncStatus.synced) {
          continue;
        }
        mergedPayments.add(remote.copyWith(syncStatus: SyncStatus.synced));
      }
      await _localDataSource.savePayments(mergedPayments);
    } catch (_) {
      // Ignore background sync failures while keeping local offline state intact.
    }
  }
}

/// Provides [DebtLocalDataSource].
final debtLocalDataSourceProvider = Provider<DebtLocalDataSource>((ref) {
  return DebtLocalDataSource();
});

/// Provides [DebtRemoteDataSource].
final debtRemoteDataSourceProvider = Provider<DebtRemoteDataSource>((ref) {
  return DebtRemoteDataSource(ref.watch(supabaseClientProvider));
});

/// Provides [DebtReceivableRepository].
final debtReceivableRepositoryProvider = Provider<DebtReceivableRepository>((
  ref,
) {
  return DebtReceivableRepositoryImpl(
    ref.watch(debtLocalDataSourceProvider),
    ref.watch(debtRemoteDataSourceProvider),
    ref.watch(supabaseClientProvider),
  );
});
