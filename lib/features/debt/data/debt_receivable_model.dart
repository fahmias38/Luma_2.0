import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/storage/sync_status.dart';

/// Data model for Debt (`DEBT`) and Receivable (`RECEIVABLE`) records.
class DebtReceivableModel {
  const DebtReceivableModel({
    required this.id,
    required this.userId,
    required this.personName,
    required this.type,
    required this.amount,
    this.paidAmount = 0,
    this.description = '',
    required this.date,
    this.source = 'MANUAL',
    this.splitBillId,
    this.status = 'UNPAID',
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.synced,
  });

  final String id;
  final String userId;
  final String personName;
  final String type; // 'DEBT' or 'RECEIVABLE'
  final int amount;
  final int paidAmount;
  final String description;
  final int date; // Epoch milliseconds
  final String source; // 'MANUAL' or 'SPLIT_BILL'
  final String? splitBillId;
  final String status; // 'UNPAID' or 'PAID'
  final int createdAt;
  final int updatedAt;
  final SyncStatus syncStatus;

  int get remainingAmount {
    final remaining = amount - paidAmount;
    return remaining < 0 ? 0 : remaining;
  }

  bool get isDebt => type == 'DEBT';
  bool get isReceivable => type == 'RECEIVABLE';
  bool get isPaid => status == 'PAID';
  bool get isSplitBill => source == 'SPLIT_BILL';

  DebtReceivableModel copyWith({
    String? id,
    String? userId,
    String? personName,
    String? type,
    int? amount,
    int? paidAmount,
    String? description,
    int? date,
    String? source,
    String? splitBillId,
    bool clearSplitBillId = false,
    String? status,
    int? createdAt,
    int? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return DebtReceivableModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      personName: personName ?? this.personName,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      description: description ?? this.description,
      date: date ?? this.date,
      source: source ?? this.source,
      splitBillId: clearSplitBillId ? null : (splitBillId ?? this.splitBillId),
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'person_name': personName,
      'type': type,
      'amount': amount,
      'paid_amount': paidAmount,
      'description': description,
      'date': date,
      'source': source,
      'split_bill_id': splitBillId,
      'status': status,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory DebtReceivableModel.fromJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) {
    return DebtReceivableModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      personName: json['person_name'] as String,
      type: json['type'] as String,
      amount: (json['amount'] as num).toInt(),
      paidAmount: (json['paid_amount'] as num?)?.toInt() ?? 0,
      description: json['description'] as String? ?? '',
      date: (json['date'] as num).toInt(),
      source: json['source'] as String? ?? 'MANUAL',
      splitBillId: json['split_bill_id'] as String?,
      status: json['status'] as String? ?? 'UNPAID',
      createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updated_at'] as num?)?.toInt() ?? 0,
      syncStatus: syncStatus,
    );
  }
}

/// Hive [TypeAdapter] for [DebtReceivableModel] (`typeId = 2`).
class DebtReceivableModelAdapter extends TypeAdapter<DebtReceivableModel> {
  @override
  final int typeId = 2;

  @override
  DebtReceivableModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return DebtReceivableModel(
      id: fields[0] as String,
      userId: fields[1] as String,
      personName: fields[2] as String,
      type: fields[3] as String,
      amount: fields[4] as int,
      paidAmount: fields[5] as int? ?? 0,
      description: fields[6] as String? ?? '',
      date: fields[7] as int,
      source: fields[8] as String? ?? 'MANUAL',
      splitBillId: fields[9] as String?,
      status: fields[10] as String? ?? 'UNPAID',
      createdAt: fields[11] as int? ?? 0,
      updatedAt: fields[12] as int? ?? 0,
      syncStatus: SyncStatus.fromString(fields[13] as String?),
    );
  }

  @override
  void write(BinaryWriter writer, DebtReceivableModel obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.personName)
      ..writeByte(3)
      ..write(obj.type)
      ..writeByte(4)
      ..write(obj.amount)
      ..writeByte(5)
      ..write(obj.paidAmount)
      ..writeByte(6)
      ..write(obj.description)
      ..writeByte(7)
      ..write(obj.date)
      ..writeByte(8)
      ..write(obj.source)
      ..writeByte(9)
      ..write(obj.splitBillId)
      ..writeByte(10)
      ..write(obj.status)
      ..writeByte(11)
      ..write(obj.createdAt)
      ..writeByte(12)
      ..write(obj.updatedAt)
      ..writeByte(13)
      ..write(obj.syncStatus.value);
  }
}
