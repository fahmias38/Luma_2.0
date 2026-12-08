import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/sync_status.dart';
import 'debt_receivable_model.dart';
import 'payment_model.dart';

/// Remote Supabase Postgrest data source for debts, receivables, and payments.
class DebtRemoteDataSource {
  DebtRemoteDataSource(this._client);

  final SupabaseClient _client;

  /// Fetches all debt/receivable records belonging to [userId].
  Future<List<DebtReceivableModel>> fetchDebts(String userId) async {
    final response = await _client
        .from(AppConstants.debtReceivablesTable)
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);

    return (response as List<dynamic>)
        .map(
          (json) => DebtReceivableModel.fromJson(
            json as Map<String, dynamic>,
            syncStatus: SyncStatus.synced,
          ),
        )
        .toList();
  }

  /// Upserts a single debt/receivable record into Supabase.
  Future<void> upsertDebt(DebtReceivableModel debt) async {
    await _client.from(AppConstants.debtReceivablesTable).upsert(debt.toJson());
  }

  /// Batch-upserts debt/receivable records into Supabase.
  Future<void> upsertDebts(List<DebtReceivableModel> debts) async {
    if (debts.isEmpty) return;
    await _client
        .from(AppConstants.debtReceivablesTable)
        .upsert(debts.map((d) => d.toJson()).toList());
  }

  /// Deletes a debt/receivable record by [id] from Supabase.
  Future<void> deleteDebt(String id) async {
    await _client.from(AppConstants.debtReceivablesTable).delete().eq('id', id);
  }

  /// Fetches payments linked to any of [debtIds] from Supabase.
  Future<List<PaymentModel>> fetchPaymentsForDebtIds(
    List<String> debtIds,
  ) async {
    if (debtIds.isEmpty) return const [];

    final response = await _client
        .from(AppConstants.paymentsTable)
        .select()
        .inFilter('debt_receivable_id', debtIds)
        .order('payment_date', ascending: false);

    return (response as List<dynamic>)
        .map(
          (json) => PaymentModel.fromJson(
            json as Map<String, dynamic>,
            syncStatus: SyncStatus.synced,
          ),
        )
        .toList();
  }

  /// Upserts a single payment record into Supabase.
  Future<void> upsertPayment(PaymentModel payment) async {
    await _client.from(AppConstants.paymentsTable).upsert(payment.toJson());
  }

  /// Batch-upserts payment records into Supabase.
  Future<void> upsertPayments(List<PaymentModel> payments) async {
    if (payments.isEmpty) return;
    await _client
        .from(AppConstants.paymentsTable)
        .upsert(payments.map((p) => p.toJson()).toList());
  }

  /// Deletes all remote payments linked to [debtId].
  Future<void> deletePaymentsForDebt(String debtId) async {
    await _client
        .from(AppConstants.paymentsTable)
        .delete()
        .eq('debt_receivable_id', debtId);
  }
}
