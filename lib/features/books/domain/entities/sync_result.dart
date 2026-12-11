/// Summary produced by a two-stage synchronization run.
class SyncResult {
  const SyncResult({
    this.pushedCreates = 0,
    this.pushedUpdates = 0,
    this.pushedDeletes = 0,
    this.rolledBackCount = 0,
    this.transientFailureCount = 0,
    this.pulledCount = 0,
    this.errors = const [],
    this.abortedDueToAuth = false,
    this.skippedBecauseOffline = false,
    required this.timestamp,
  });

  final int pushedCreates;
  final int pushedUpdates;
  final int pushedDeletes;
  final int rolledBackCount;
  final int transientFailureCount;
  final int pulledCount;
  final List<String> errors;
  final bool abortedDueToAuth;
  final bool skippedBecauseOffline;
  final DateTime timestamp;

  bool get hasErrors => errors.isNotEmpty;
  bool get hasRollbacks => rolledBackCount > 0;
  int get totalPushed => pushedCreates + pushedUpdates + pushedDeletes;
}
