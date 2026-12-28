import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cleaning_session.dart';
import '../services/preferences_service.dart';
import '../services/supabase_sync_service.dart';
import 'settings_provider.dart';

class HistoryState {
  const HistoryState({
    this.sessions = const [],
    this.isSyncing = false,
    this.lastSyncError,
  });

  final List<CleaningSession> sessions;
  final bool isSyncing;
  final String? lastSyncError;

  HistoryState copyWith({
    List<CleaningSession>? sessions,
    bool? isSyncing,
    String? lastSyncError,
    bool clearError = false,
  }) {
    return HistoryState(
      sessions: sessions ?? this.sessions,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncError: clearError ? null : (lastSyncError ?? this.lastSyncError),
    );
  }
}

class HistoryNotifier extends StateNotifier<HistoryState> {
  HistoryNotifier(this._prefs)
      : super(HistoryState(sessions: _prefs.loadLocalSessions())) {
    syncWithCloud();
  }

  final PreferencesService _prefs;

  Future<void> recordSession(CleaningSession session) async {
    final updated = [session, ...state.sessions]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    state = state.copyWith(sessions: updated);
    await _prefs.saveLocalSessions(updated);
    await syncWithCloud();
  }

  Future<void> syncWithCloud() async {
    final supa = SupabaseSyncService.instance;
    if (!supa.isAvailable || supa.currentUser == null) return;

    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final unsynced = state.sessions.where((s) => !s.synced).toList();
      if (unsynced.isNotEmpty) {
        await supa.upsertSessions(unsynced);
      }

      final remote = await supa.fetchSessions();
      final byId = <String, CleaningSession>{};
      for (final local in state.sessions) {
        byId[local.id] = local.copyWith(synced: true);
      }
      for (final row in remote) {
        byId[row.id] = row;
      }

      final merged = byId.values.toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

      state = state.copyWith(sessions: merged, isSyncing: false);
      await _prefs.saveLocalSessions(merged);
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastSyncError: 'Cloud sync failed: $e',
      );
    }
  }

  Future<void> clearLocalHistory() async {
    state = state.copyWith(sessions: const []);
    await _prefs.saveLocalSessions(const []);
  }
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, HistoryState>((ref) {
  final prefs = ref.watch(preferencesServiceProvider);
  return HistoryNotifier(prefs);
});
