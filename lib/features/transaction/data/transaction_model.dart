import 'package:hive_flutter/hive_flutter.dart';

/// Sync status for offline-first operations.
enum SyncStatus {
  synced,
  pendingUpsert,
  pendingDelete,
}

/// Transaction data model representing income or expense records.
class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.category,
    required this.wallet,
    required this.note,
    required this.date,
    this.syncStatus = SyncStatus.synced,
  });

  final String id;
  final String userId;
  final String type; // 'INCOME' or 'EXPENSE'
  final int amount;
  final String category;
  final String wallet;
  final String note;
  final int date; // Epoch milliseconds
  final SyncStatus syncStatus;

  TransactionModel copyWith({
    String? id,
    String? userId,
    String? type,
    int? amount,
    String? category,
    String? wallet,
    String? note,
    int? date,
    SyncStatus? syncStatus,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      wallet: wallet ?? this.wallet,
      note: note ?? this.note,
      date: date ?? this.date,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'type': type,
      'amount': amount,
      'category': category,
      'wallet': wallet,
      'note': note,
      'date': date,
    };
  }

  factory TransactionModel.fromJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) {
    return TransactionModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      type: json['type'] as String,
      amount: (json['amount'] as num).toInt(),
      category: json['category'] as String,
      wallet: json['wallet'] as String,
      note: json['note'] as String? ?? '',
      date: (json['date'] as num).toInt(),
      syncStatus: syncStatus,
    );
  }
}

/// Hive TypeAdapter for [TransactionModel].
class TransactionModelAdapter extends TypeAdapter<TransactionModel> {
  @override
  final int typeId = 1;

  @override
  TransactionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return TransactionModel(
      id: fields[0] as String,
      userId: fields[1] as String,
      type: fields[2] as String,
      amount: fields[3] as int,
      category: fields[4] as String,
      wallet: fields[5] as String,
      note: fields[6] as String,
      date: fields[7] as int,
      syncStatus: SyncStatus.values[fields[8] as int],
    );
  }

  @override
  void write(BinaryWriter writer, TransactionModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.amount)
      ..writeByte(4)
      ..write(obj.category)
      ..writeByte(5)
      ..write(obj.wallet)
      ..writeByte(6)
      ..write(obj.note)
      ..writeByte(7)
      ..write(obj.date)
      ..writeByte(8)
      ..write(obj.syncStatus.index);
  }
}
