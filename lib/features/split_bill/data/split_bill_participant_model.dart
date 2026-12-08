import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/storage/sync_status.dart';

/// Data model for an individual participant in a [SplitBillModel].
class SplitBillParticipantModel {
  const SplitBillParticipantModel({
    required this.id,
    required this.splitBillId,
    required this.name,
    required this.shareAmount,
    this.isPayer = false,
    this.debtReceivableId,
    this.syncStatus = SyncStatus.synced,
  });

  final String id;
  final String splitBillId;
  final String name;
  final int shareAmount;
  final bool isPayer;
  final String? debtReceivableId;
  final SyncStatus syncStatus;

  SplitBillParticipantModel copyWith({
    String? id,
    String? splitBillId,
    String? name,
    int? shareAmount,
    bool? isPayer,
    String? debtReceivableId,
    bool clearDebtReceivableId = false,
    SyncStatus? syncStatus,
  }) {
    return SplitBillParticipantModel(
      id: id ?? this.id,
      splitBillId: splitBillId ?? this.splitBillId,
      name: name ?? this.name,
      shareAmount: shareAmount ?? this.shareAmount,
      isPayer: isPayer ?? this.isPayer,
      debtReceivableId: clearDebtReceivableId
          ? null
          : (debtReceivableId ?? this.debtReceivableId),
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'split_bill_id': splitBillId,
      'name': name,
      'share_amount': shareAmount,
      'is_payer': isPayer,
      'debt_receivable_id': debtReceivableId,
    };
  }

  factory SplitBillParticipantModel.fromJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) {
    return SplitBillParticipantModel(
      id: json['id'] as String,
      splitBillId: json['split_bill_id'] as String,
      name: json['name'] as String,
      shareAmount: (json['share_amount'] as num).toInt(),
      isPayer: json['is_payer'] as bool? ?? false,
      debtReceivableId: json['debt_receivable_id'] as String?,
      syncStatus: syncStatus,
    );
  }
}

/// Hive [TypeAdapter] for [SplitBillParticipantModel] (`typeId = 5`).
class SplitBillParticipantModelAdapter
    extends TypeAdapter<SplitBillParticipantModel> {
  @override
  final int typeId = 5;

  @override
  SplitBillParticipantModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return SplitBillParticipantModel(
      id: fields[0] as String,
      splitBillId: fields[1] as String,
      name: fields[2] as String,
      shareAmount: fields[3] as int,
      isPayer: fields[4] as bool? ?? false,
      debtReceivableId: fields[5] as String?,
      syncStatus: SyncStatus.fromString(fields[6] as String?),
    );
  }

  @override
  void write(BinaryWriter writer, SplitBillParticipantModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.splitBillId)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.shareAmount)
      ..writeByte(4)
      ..write(obj.isPayer)
      ..writeByte(5)
      ..write(obj.debtReceivableId)
      ..writeByte(6)
      ..write(obj.syncStatus.value);
  }
}
