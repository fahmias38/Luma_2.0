import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/storage/sync_status.dart';

/// Data model for installment payments linked to a [DebtReceivableModel].
class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.debtReceivableId,
    required this.amount,
    required this.paymentDate,
    this.note = '',
    required this.createdAt,
    this.syncStatus = SyncStatus.synced,
  });

  final String id;
  final String debtReceivableId;
  final int amount;
  final int paymentDate; // Epoch milliseconds
  final String note;
  final int createdAt;
  final SyncStatus syncStatus;

  PaymentModel copyWith({
    String? id,
    String? debtReceivableId,
    int? amount,
    int? paymentDate,
    String? note,
    int? createdAt,
    SyncStatus? syncStatus,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      debtReceivableId: debtReceivableId ?? this.debtReceivableId,
      amount: amount ?? this.amount,
      paymentDate: paymentDate ?? this.paymentDate,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'debt_receivable_id': debtReceivableId,
      'amount': amount,
      'payment_date': paymentDate,
      'note': note,
      'created_at': createdAt,
    };
  }

  factory PaymentModel.fromJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) {
    return PaymentModel(
      id: json['id'] as String,
      debtReceivableId: json['debt_receivable_id'] as String,
      amount: (json['amount'] as num).toInt(),
      paymentDate: (json['payment_date'] as num).toInt(),
      note: json['note'] as String? ?? '',
      createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      syncStatus: syncStatus,
    );
  }
}

/// Hive [TypeAdapter] for [PaymentModel] (`typeId = 3`).
class PaymentModelAdapter extends TypeAdapter<PaymentModel> {
  @override
  final int typeId = 3;

  @override
  PaymentModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return PaymentModel(
      id: fields[0] as String,
      debtReceivableId: fields[1] as String,
      amount: fields[2] as int,
      paymentDate: fields[3] as int,
      note: fields[4] as String? ?? '',
      createdAt: fields[5] as int? ?? 0,
      syncStatus: SyncStatus.fromString(fields[6] as String?),
    );
  }

  @override
  void write(BinaryWriter writer, PaymentModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.debtReceivableId)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.paymentDate)
      ..writeByte(4)
      ..write(obj.note)
      ..writeByte(5)
      ..write(obj.createdAt)
      ..writeByte(6)
      ..write(obj.syncStatus.value);
  }
}
