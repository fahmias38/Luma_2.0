import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import 'transaction_model.dart';

/// Remote data source for transactions communicating with Supabase Postgrest.
class TransactionRemoteDataSource {
  TransactionRemoteDataSource(this._client);

  final SupabaseClient _client;

  /// Fetches all transactions for a given user from Supabase.
  Future<List<TransactionModel>> fetchTransactions(String userId) async {
    final response = await _client
        .from(AppConstants.transactionsTable)
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);

    return (response as List<dynamic>)
        .map(
          (json) => TransactionModel.fromJson(
            json as Map<String, dynamic>,
            syncStatus: SyncStatus.synced,
          ),
        )
        .toList();
  }

  /// Upserts (inserts or updates) a transaction in Supabase.
  Future<void> upsertTransaction(TransactionModel transaction) async {
    await _client
        .from(AppConstants.transactionsTable)
        .upsert(transaction.toJson());
  }

  /// Deletes a transaction by id from Supabase.
  Future<void> deleteTransaction(String id) async {
    await _client
        .from(AppConstants.transactionsTable)
        .delete()
        .eq('id', id);
  }
}
