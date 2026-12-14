import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import 'transaction_model.dart';

class TransactionRemoteDataSource {
  TransactionRemoteDataSource(this._client);

  final SupabaseClient _client;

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

  Future<void> upsertTransaction(TransactionModel transaction) async {
    await _client
        .from(AppConstants.transactionsTable)
        .upsert(transaction.toJson());
  }

  Future<void> deleteTransaction(String id) async {
    await _client
        .from(AppConstants.transactionsTable)
        .delete()
        .eq('id', id);
  }
}
