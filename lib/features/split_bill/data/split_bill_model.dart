import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/storage/sync_status.dart';

/// Data model for a Split Bill header record.
class SplitBillModel {
  const SplitBillModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.totalAmount,
    required this.payerName,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.synced,
  });

  final String id;
  final String userId;
  final String title;
  final int totalAmount;
  final String payerName;
  final int date; // Epoch milliseconds
  final int createdAt;
  final int updatedAt;
  final SyncStatus syncStatus;

  SplitBillModel copyWith({
    String? id,
    String? userId,
    String? title,
    int? totalAmount,
    String? payerName,
    int? date,
    int? createdAt,
    int? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return SplitBillModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      totalAmount: totalAmount ?? this.totalAmount,
      payerName: payerName ?? this.payerName,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'total_amount': totalAmount,
      'payer_name': payerName,
      'date': date,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory SplitBillModel.fromJson(
    Map<String, dynamic> json, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) {
    return SplitBillModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      totalAmount: (json['total_amount'] as num).toInt(),
      payerName: json['payer_name'] as String,
      date: (json['date'] as num).toInt(),
      createdAt: (json['created_at'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updated_at'] as num?)?.toInt() ?? 0,
      syncStatus: syncStatus,
    );
  }
}

/// Hive [TypeAdapter] for [SplitBillModel] (`typeId = 4`).
class SplitBillModelAdapter extends TypeAdapter<SplitBillModel> {
  @override
  final int typeId = 4;

  @override
  SplitBillModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return SplitBillModel(
      id: fields[0] as String,
      userId: fields[1] as String,
      title: fields[2] as String,
      totalAmount: fields[3] as int,
      payerName: fields[4] as String,
      date: fields[5] as int,
      createdAt: fields[6] as int? ?? 0,
      updatedAt: fields[7] as int? ?? 0,
      syncStatus: SyncStatus.fromString(fields[8] as String?),
    );
  }

  @override
  void write(BinaryWriter writer, SplitBillModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.totalAmount)
      ..writeByte(4)
      ..write(obj.payerName)
      ..writeByte(5)
      ..write(obj.date)
      ..writeByte(6)
      ..write(obj.createdAt)
      ..writeByte(7)
      ..write(obj.updatedAt)
      ..writeByte(8)
      ..write(obj.syncStatus.value);
  }
}
