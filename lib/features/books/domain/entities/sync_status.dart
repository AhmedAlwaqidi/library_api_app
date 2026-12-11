/// Synchronization lifecycle state for a locally persisted book record.
///
/// Uses stable string storage values instead of enum ordinal positions so
/// persisted data survives enum reordering or future additions.
enum SyncStatus {
  synced('synced'),
  pendingCreate('pending_create'),
  pendingUpdate('pending_update'),
  pendingDelete('pending_delete');

  const SyncStatus(this.storageValue);

  final String storageValue;

  bool get isPending => this != SyncStatus.synced;

  static SyncStatus fromStorageValue(String? value) {
    for (final status in SyncStatus.values) {
      if (status.storageValue == value) {
        return status;
      }
    }
    return SyncStatus.synced;
  }
}
