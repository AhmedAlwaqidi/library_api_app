/// Reactive synchronization statistics derived from the active local store.
class SyncStats {
  const SyncStats({
    this.total = 0,
    this.synced = 0,
    this.pendingCreate = 0,
    this.pendingUpdate = 0,
    this.pendingDelete = 0,
  });

  final int total;
  final int synced;
  final int pendingCreate;
  final int pendingUpdate;
  final int pendingDelete;

  int get pendingTotal => pendingCreate + pendingUpdate + pendingDelete;

  int get visibleCount => total - pendingDelete;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SyncStats &&
        other.total == total &&
        other.synced == synced &&
        other.pendingCreate == pendingCreate &&
        other.pendingUpdate == pendingUpdate &&
        other.pendingDelete == pendingDelete;
  }

  @override
  int get hashCode =>
      Object.hash(total, synced, pendingCreate, pendingUpdate, pendingDelete);
}
