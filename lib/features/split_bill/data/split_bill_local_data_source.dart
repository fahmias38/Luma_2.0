import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/sync_status.dart';
import 'split_bill_model.dart';
import 'split_bill_participant_model.dart';

class SplitBillLocalDataSource {
  SplitBillLocalDataSource({
    Box<SplitBillModel>? splitBillBox,
    Box<SplitBillParticipantModel>? participantBox,
  }) : _splitBillBox = splitBillBox,
       _participantBox = participantBox;

  final Box<SplitBillModel>? _splitBillBox;
  final Box<SplitBillParticipantModel>? _participantBox;

  Box<SplitBillModel> get _splitBills =>
      _splitBillBox ?? Hive.box<SplitBillModel>(AppConstants.splitBillsBox);

  Box<SplitBillParticipantModel> get _participants =>
      _participantBox ??
      Hive.box<SplitBillParticipantModel>(
        AppConstants.splitBillParticipantsBox,
      );

  List<SplitBillModel> getAllSplitBills({
    String? userId,
    bool includePendingDelete = false,
  }) {
    final items = _splitBills.values.where((bill) {
      if (!includePendingDelete &&
          bill.syncStatus == SyncStatus.pendingDelete) {
        return false;
      }
      if (userId != null && userId.isNotEmpty && bill.userId != userId) {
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

  SplitBillModel? getSplitBillById(String id) {
    final item = _splitBills.get(id);
    if (item == null || item.syncStatus == SyncStatus.pendingDelete) {
      return null;
    }
    return item;
  }

  Future<void> saveSplitBill(SplitBillModel bill) async {
    await _splitBills.put(bill.id, bill);
  }

  Future<void> saveSplitBills(List<SplitBillModel> bills) async {
    if (bills.isEmpty) return;
    await _splitBills.putAll({for (final b in bills) b.id: b});
  }

  Future<void> deleteSplitBillPermanently(String id) async {
    await _splitBills.delete(id);
  }

  List<SplitBillParticipantModel> getParticipantsForBill(
    String splitBillId, {
    bool includePendingDelete = false,
  }) {
    return _participants.values.where((p) {
      if (p.splitBillId != splitBillId) return false;
      if (!includePendingDelete && p.syncStatus == SyncStatus.pendingDelete) {
        return false;
      }
      return true;
    }).toList();
  }

  List<SplitBillParticipantModel> getAllParticipants({
    bool includePendingDelete = false,
  }) {
    return _participants.values.where((p) {
      if (!includePendingDelete && p.syncStatus == SyncStatus.pendingDelete) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> saveParticipants(
    List<SplitBillParticipantModel> participants,
  ) async {
    if (participants.isEmpty) return;
    await _participants.putAll({for (final p in participants) p.id: p});
  }

  Future<void> deleteParticipantsForBillPermanently(String splitBillId) async {
    final keysToDelete = _participants.values
        .where((p) => p.splitBillId == splitBillId)
        .map((p) => p.id)
        .toList();
    if (keysToDelete.isNotEmpty) {
      await _participants.deleteAll(keysToDelete);
    }
  }

  Stream<BoxEvent> watchSplitBills() => _splitBills.watch();
}
