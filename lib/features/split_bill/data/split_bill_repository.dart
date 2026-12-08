import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/storage/sync_status.dart';
import '../../debt/data/debt_receivable_model.dart';
import '../../debt/data/debt_receivable_repository.dart';
import 'split_bill_local_data_source.dart';
import 'split_bill_model.dart';
import 'split_bill_participant_model.dart';
import 'split_bill_remote_data_source.dart';

/// Calculated split share for a single participant.
class SplitShareResult {
  const SplitShareResult({
    required this.name,
    required this.shareAmount,
    required this.isPayer,
  });

  final String name;
  final int shareAmount;
  final bool isPayer;
}

/// Repository contract for managing split bills and auto-generated receivables.
abstract class SplitBillRepository {
  List<SplitBillModel> getSplitBills();

  SplitBillModel? getSplitBillById(String id);

  List<SplitBillParticipantModel> getParticipantsForBill(String splitBillId);

  Future<String> createSplitBill({
    required String title,
    required int totalAmount,
    required String payerName,
    required List<String> participantNames,
    required int date,
  });

  Future<void> deleteSplitBill(String id);

  Future<void> syncRemoteSplitBills();
}

/// Offline-first Hive + Supabase implementation of [SplitBillRepository].
class SplitBillRepositoryImpl implements SplitBillRepository {
  SplitBillRepositoryImpl(
    this._localDataSource,
    this._remoteDataSource,
    this._debtRepository,
    this._client, {
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  final SplitBillLocalDataSource _localDataSource;
  final SplitBillRemoteDataSource _remoteDataSource;
  final DebtReceivableRepository _debtRepository;
  final SupabaseClient _client;
  final Uuid _uuid;

  String? get _currentUserId => _client.auth.currentUser?.id;

  /// Computes equal shares with integer division and assigns any remainder to the payer.
  static List<SplitShareResult> calculateEqualShares({
    required int totalAmount,
    required String payerName,
    required List<String> participantNames,
  }) {
    final trimmedPayer = payerName.trim();
    final cleanedParticipants = participantNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (totalAmount <= 0) {
      throw ArgumentError('Total nominal harus lebih dari 0.');
    }
    if (cleanedParticipants.length < 2) {
      throw ArgumentError('Minimal 2 peserta diperlukan.');
    }
    final uniqueLower = cleanedParticipants.map((e) => e.toLowerCase()).toSet();
    if (uniqueLower.length != cleanedParticipants.length) {
      throw ArgumentError('Nama peserta tidak boleh duplikat.');
    }
    if (!cleanedParticipants.contains(trimmedPayer)) {
      throw ArgumentError('Payer harus merupakan salah satu peserta.');
    }

    final count = cleanedParticipants.length;
    final baseShare = totalAmount ~/ count;
    final remainder = totalAmount % count;
    var remainderAssigned = false;

    return cleanedParticipants.map((name) {
      final isPayer = name == trimmedPayer;
      final share = (isPayer && !remainderAssigned)
          ? baseShare + remainder
          : baseShare;
      if (isPayer) {
        remainderAssigned = true;
      }
      return SplitShareResult(name: name, shareAmount: share, isPayer: isPayer);
    }).toList();
  }

  @override
  List<SplitBillModel> getSplitBills() {
    return _localDataSource.getAllSplitBills(userId: _currentUserId);
  }

  @override
  SplitBillModel? getSplitBillById(String id) {
    return _localDataSource.getSplitBillById(id);
  }

  @override
  List<SplitBillParticipantModel> getParticipantsForBill(String splitBillId) {
    return _localDataSource.getParticipantsForBill(splitBillId);
  }

  @override
  Future<String> createSplitBill({
    required String title,
    required int totalAmount,
    required String payerName,
    required List<String> participantNames,
    required int date,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw ArgumentError('Judul Split Bill tidak boleh kosong.');
    }

    final shares = calculateEqualShares(
      totalAmount: totalAmount,
      payerName: payerName,
      participantNames: participantNames,
    );

    final now = DateTime.now().millisecondsSinceEpoch;
    final resolvedUserId = _currentUserId ?? '';
    final splitBillId = _uuid.v4();
    final trimmedPayer = payerName.trim();

    final splitBill = SplitBillModel(
      id: splitBillId,
      userId: resolvedUserId,
      title: trimmedTitle,
      totalAmount: totalAmount,
      payerName: trimmedPayer,
      date: date,
      createdAt: now,
      updatedAt: now,
      syncStatus: SyncStatus.pendingUpsert,
    );

    await _localDataSource.saveSplitBill(splitBill);

    // Push parent split bill before linked receivables/participants for FK safety.
    var billSynced = false;
    try {
      await _remoteDataSource.upsertSplitBill(splitBill);
      await _localDataSource.saveSplitBill(
        splitBill.copyWith(syncStatus: SyncStatus.synced),
      );
      billSynced = true;
    } catch (_) {
      // Keep pendingUpsert when offline; replayed on next sync.
    }

    final participants = <SplitBillParticipantModel>[];
    for (final share in shares) {
      String? debtReceivableId;
      if (!share.isPayer) {
        final receivable = DebtReceivableModel(
          id: _uuid.v4(),
          userId: resolvedUserId,
          personName: share.name,
          type: 'RECEIVABLE',
          amount: share.shareAmount,
          paidAmount: 0,
          description: 'Split Bill: $trimmedTitle',
          date: date,
          source: 'SPLIT_BILL',
          splitBillId: splitBillId,
          status: 'UNPAID',
          createdAt: now,
          updatedAt: now,
        );
        debtReceivableId = await _debtRepository.insertDebt(receivable);
      }

      participants.add(
        SplitBillParticipantModel(
          id: _uuid.v4(),
          splitBillId: splitBillId,
          name: share.name,
          shareAmount: share.shareAmount,
          isPayer: share.isPayer,
          debtReceivableId: debtReceivableId,
          syncStatus: SyncStatus.pendingUpsert,
        ),
      );
    }

    await _localDataSource.saveParticipants(participants);

    if (billSynced) {
      try {
        await _remoteDataSource.upsertParticipants(participants);
        await _localDataSource.saveParticipants(
          participants
              .map((p) => p.copyWith(syncStatus: SyncStatus.synced))
              .toList(),
        );
      } catch (_) {
        // Keep pendingUpsert when offline; replayed on next sync.
      }
    }

    return splitBillId;
  }

  @override
  Future<void> deleteSplitBill(String id) async {
    final existing = _localDataSource.getSplitBillById(id);
    await _localDataSource.deleteParticipantsForBillPermanently(id);

    if (existing != null) {
      await _localDataSource.saveSplitBill(
        existing.copyWith(
          syncStatus: SyncStatus.pendingDelete,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }

    try {
      await _remoteDataSource.deleteParticipantsForBill(id);
      await _remoteDataSource.deleteSplitBill(id);
      await _localDataSource.deleteSplitBillPermanently(id);
    } catch (_) {
      // Keep pendingDelete in Hive so remote delete replays when back online.
    }
  }

  @override
  Future<void> syncRemoteSplitBills() async {
    final userId = _currentUserId;
    if (userId == null || userId.isEmpty) return;

    try {
      final allLocalBills = _localDataSource.getAllSplitBills(
        userId: userId,
        includePendingDelete: true,
      );

      // 1. Replay pending deletes first so deleted split bills are not resurrected.
      final pendingDeletes = allLocalBills
          .where((b) => b.syncStatus == SyncStatus.pendingDelete)
          .toList();
      for (final bill in pendingDeletes) {
        await _remoteDataSource.deleteParticipantsForBill(bill.id);
        await _remoteDataSource.deleteSplitBill(bill.id);
        await _localDataSource.deleteSplitBillPermanently(bill.id);
      }

      // 2. Push pending split bill upserts.
      final pendingUpserts = allLocalBills
          .where((b) => b.syncStatus == SyncStatus.pendingUpsert)
          .toList();
      if (pendingUpserts.isNotEmpty) {
        await _remoteDataSource.upsertSplitBills(pendingUpserts);
        await _localDataSource.saveSplitBills(
          pendingUpserts
              .map((b) => b.copyWith(syncStatus: SyncStatus.synced))
              .toList(),
        );
      }

      // 3. Push pending participant upserts.
      final pendingParticipants = _localDataSource
          .getAllParticipants()
          .where((p) => p.syncStatus == SyncStatus.pendingUpsert)
          .toList();
      if (pendingParticipants.isNotEmpty) {
        await _remoteDataSource.upsertParticipants(pendingParticipants);
        await _localDataSource.saveParticipants(
          pendingParticipants
              .map((p) => p.copyWith(syncStatus: SyncStatus.synced))
              .toList(),
        );
      }

      // 4. Fetch remote split bills and merge without overwriting local pending changes.
      final localBillsById = {
        for (final b in _localDataSource.getAllSplitBills(
          userId: userId,
          includePendingDelete: true,
        ))
          b.id: b,
      };
      final remoteBills = await _remoteDataSource.fetchSplitBills(userId);
      final mergedBills = <SplitBillModel>[];
      for (final remote in remoteBills) {
        final local = localBillsById[remote.id];
        if (local != null && local.syncStatus != SyncStatus.synced) {
          continue;
        }
        mergedBills.add(remote.copyWith(syncStatus: SyncStatus.synced));
      }
      await _localDataSource.saveSplitBills(mergedBills);

      // 5. Fetch remote participants for this user's split bills and merge cleanly.
      final billIds = _localDataSource
          .getAllSplitBills(userId: userId)
          .map((b) => b.id)
          .toList();
      final remoteParticipants = await _remoteDataSource
          .fetchParticipantsForBillIds(billIds);
      final localParticipantsById = {
        for (final p in _localDataSource.getAllParticipants()) p.id: p,
      };
      final mergedParticipants = <SplitBillParticipantModel>[];
      for (final remote in remoteParticipants) {
        final local = localParticipantsById[remote.id];
        if (local != null && local.syncStatus != SyncStatus.synced) {
          continue;
        }
        mergedParticipants.add(remote.copyWith(syncStatus: SyncStatus.synced));
      }
      await _localDataSource.saveParticipants(mergedParticipants);
    } catch (_) {
      // Ignore background sync failures while keeping local offline state intact.
    }
  }
}

/// Provides [SplitBillLocalDataSource].
final splitBillLocalDataSourceProvider = Provider<SplitBillLocalDataSource>((
  ref,
) {
  return SplitBillLocalDataSource();
});

/// Provides [SplitBillRemoteDataSource].
final splitBillRemoteDataSourceProvider = Provider<SplitBillRemoteDataSource>((
  ref,
) {
  return SplitBillRemoteDataSource(ref.watch(supabaseClientProvider));
});

/// Provides [SplitBillRepository].
final splitBillRepositoryProvider = Provider<SplitBillRepository>((ref) {
  return SplitBillRepositoryImpl(
    ref.watch(splitBillLocalDataSourceProvider),
    ref.watch(splitBillRemoteDataSourceProvider),
    ref.watch(debtReceivableRepositoryProvider),
    ref.watch(supabaseClientProvider),
  );
});
