/// Sync queue state used by offline-first Hive models (Transactions, Debts, Split Bills).
enum SyncStatus {
  synced('SYNCED'),
  pendingUpsert('PENDING_UPSERT'),
  pendingDelete('PENDING_DELETE');

  const SyncStatus(this.value);
  final String value;

  static SyncStatus fromString(String? raw) {
    return SyncStatus.values.firstWhere(
      (status) => status.value == raw,
      orElse: () => SyncStatus.synced,
    );
  }
}
