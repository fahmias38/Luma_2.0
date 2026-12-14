import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/sync_status.dart';
import 'split_bill_model.dart';
import 'split_bill_participant_model.dart';

class SplitBillRemoteDataSource {
  SplitBillRemoteDataSource(this._client);

  final SupabaseClient _client;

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

  Future<void> upsertSplitBill(SplitBillModel bill) async {
    await _client.from(AppConstants.splitBillsTable).upsert(bill.toJson());
  }

  Future<void> upsertSplitBills(List<SplitBillModel> bills) async {
    if (bills.isEmpty) return;
    await _client
        .from(AppConstants.splitBillsTable)
        .upsert(bills.map((b) => b.toJson()).toList());
  }

  Future<void> deleteSplitBill(String id) async {
    await _client.from(AppConstants.splitBillsTable).delete().eq('id', id);
  }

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

  Future<void> upsertParticipants(
    List<SplitBillParticipantModel> participants,
  ) async {
    if (participants.isEmpty) return;
    await _client
        .from(AppConstants.splitBillParticipantsTable)
        .upsert(participants.map((p) => p.toJson()).toList());
  }

  Future<void> deleteParticipantsForBill(String splitBillId) async {
    await _client
        .from(AppConstants.splitBillParticipantsTable)
        .delete()
        .eq('split_bill_id', splitBillId);
  }
}
