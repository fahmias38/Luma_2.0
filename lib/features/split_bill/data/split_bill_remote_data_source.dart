import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/sync_status.dart';
import 'split_bill_model.dart';
import 'split_bill_participant_model.dart';

/// Remote Supabase Postgrest data source for split bills and participants.
class SplitBillRemoteDataSource {
  SplitBillRemoteDataSource(this._client);

  final SupabaseClient _client;

  /// Fetches all split bills belonging to [userId].
  Future<List<SplitBillModel>> fetchSplitBills(String userId) async {
    final response = await _client
        .from(AppConstants.splitBillsTable)
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);

    return (response as List<dynamic>)
        .map(
          (json) => SplitBillModel.fromJson(
            json as Map<String, dynamic>,
            syncStatus: SyncStatus.synced,
          ),
        )
        .toList();
  }

  /// Upserts a single split bill record into Supabase.
  Future<void> upsertSplitBill(SplitBillModel bill) async {
    await _client.from(AppConstants.splitBillsTable).upsert(bill.toJson());
  }

  /// Batch-upserts split bill records into Supabase.
  Future<void> upsertSplitBills(List<SplitBillModel> bills) async {
    if (bills.isEmpty) return;
    await _client
        .from(AppConstants.splitBillsTable)
        .upsert(bills.map((b) => b.toJson()).toList());
  }

  /// Deletes a split bill record by [id] from Supabase.
  Future<void> deleteSplitBill(String id) async {
    await _client.from(AppConstants.splitBillsTable).delete().eq('id', id);
  }

  /// Fetches participants linked to any of [splitBillIds] from Supabase.
  Future<List<SplitBillParticipantModel>> fetchParticipantsForBillIds(
    List<String> splitBillIds,
  ) async {
    if (splitBillIds.isEmpty) return const [];

    final response = await _client
        .from(AppConstants.splitBillParticipantsTable)
        .select()
        .inFilter('split_bill_id', splitBillIds);

    return (response as List<dynamic>)
        .map(
          (json) => SplitBillParticipantModel.fromJson(
            json as Map<String, dynamic>,
            syncStatus: SyncStatus.synced,
          ),
        )
        .toList();
  }

  /// Batch-upserts participant records into Supabase.
  Future<void> upsertParticipants(
    List<SplitBillParticipantModel> participants,
  ) async {
    if (participants.isEmpty) return;
    await _client
        .from(AppConstants.splitBillParticipantsTable)
        .upsert(participants.map((p) => p.toJson()).toList());
  }

  /// Deletes all remote participants linked to [splitBillId].
  Future<void> deleteParticipantsForBill(String splitBillId) async {
    await _client
        .from(AppConstants.splitBillParticipantsTable)
        .delete()
        .eq('split_bill_id', splitBillId);
  }
}
