import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import 'transaction_local_data_source.dart';
import 'transaction_model.dart';
import 'transaction_remote_data_source.dart';

/// Repository contract for transaction management.
abstract class TransactionRepository {
  List<TransactionModel> getTransactions();

  Future<void> addTransaction(TransactionModel transaction);

  Future<void> updateTransaction(TransactionModel transaction);

  Future<void> deleteTransaction(String id);

  Future<void> syncRemoteTransactions();
}

/// Supabase & Hive backed implementation of [TransactionRepository].
class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl(
    this._localDataSource,
    this._remoteDataSource,
    this._client,
  );

  final TransactionLocalDataSource _localDataSource;
  final TransactionRemoteDataSource _remoteDataSource;
  final SupabaseClient _client;

  @override
  List<TransactionModel> getTransactions() {
    return _localDataSource.getAllTransactions();
  }

  @override
  Future<void> addTransaction(TransactionModel transaction) async {
    final userId = _client.auth.currentUser?.id ?? transaction.userId;
    final toSave = transaction.copyWith(
      userId: userId,
      syncStatus: SyncStatus.pendingUpsert,
    );

    // Offline-first: Save locally first
    await _localDataSource.saveTransaction(toSave);

    try {
      await _remoteDataSource.upsertTransaction(toSave);
      final synced = toSave.copyWith(syncStatus: SyncStatus.synced);
      await _localDataSource.saveTransaction(synced);
    } catch (_) {
      // Remains pendingUpsert if offline
    }
  }

  @override
  Future<void> updateTransaction(TransactionModel transaction) async {
    final userId = _client.auth.currentUser?.id ?? transaction.userId;
    final toSave = transaction.copyWith(
      userId: userId,
      syncStatus: SyncStatus.pendingUpsert,
    );

    await _localDataSource.saveTransaction(toSave);

    try {
      await _remoteDataSource.upsertTransaction(toSave);
      final synced = toSave.copyWith(syncStatus: SyncStatus.synced);
      await _localDataSource.saveTransaction(synced);
    } catch (_) {
      // Remains pendingUpsert if offline
    }
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _localDataSource.deleteTransaction(id);

    try {
      await _remoteDataSource.deleteTransaction(id);
    } catch (_) {
      // Ignore remote delete failure if offline
    }
  }

  @override
  Future<void> syncRemoteTransactions() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    try {
      // 1. Push pending upserts
      final local = _localDataSource.getAllTransactions();
      for (final item in local) {
        if (item.syncStatus == SyncStatus.pendingUpsert) {
          await _remoteDataSource.upsertTransaction(item);
          await _localDataSource.saveTransaction(
            item.copyWith(syncStatus: SyncStatus.synced),
          );
        }
      }

      // 2. Fetch remote and merge
      final remote = await _remoteDataSource.fetchTransactions(user.id);
      await _localDataSource.saveTransactions(
        remote
            .map((r) => r.copyWith(syncStatus: SyncStatus.synced))
            .toList(),
      );
    } catch (_) {
      // Background sync failure ignored
    }
  }
}

/// Provides [TransactionLocalDataSource].
final transactionLocalDataSourceProvider =
    Provider<TransactionLocalDataSource>((ref) {
  return TransactionLocalDataSource();
});

/// Provides [TransactionRemoteDataSource].
final transactionRemoteDataSourceProvider =
    Provider<TransactionRemoteDataSource>((ref) {
  return TransactionRemoteDataSource(ref.watch(supabaseClientProvider));
});

/// Provides [TransactionRepository].
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepositoryImpl(
    ref.watch(transactionLocalDataSourceProvider),
    ref.watch(transactionRemoteDataSourceProvider),
    ref.watch(supabaseClientProvider),
  );
});
