import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_constants.dart';
import '../models/cleaning_session.dart';

class SupabaseSyncService {
  SupabaseSyncService._();
  static final SupabaseSyncService instance = SupabaseSyncService._();

  bool _initialized = false;

  bool get isAvailable => _initialized && AppConstants.isSupabaseConfigured;

  SupabaseClient? get client =>
      _initialized ? Supabase.instance.client : null;

  User? get currentUser => client?.auth.currentUser;

  Future<void> init() async {
    if (!AppConstants.isSupabaseConfigured || _initialized) return;
    try {
      await Supabase.initialize(
        url: AppConstants.supabaseUrl,
        anonKey: AppConstants.supabaseAnonKey,
      );
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  Future<void> signInWithEmail(String email, String password) async {
    final c = client;
    if (c == null) throw StateError('Supabase is not configured');
    await c.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUpWithEmail(String email, String password) async {
    final c = client;
    if (c == null) throw StateError('Supabase is not configured');
    await c.auth.signUp(email: email, password: password);
  }

  Future<void> signOut() async {
    await client?.auth.signOut();
  }

  Future<List<CleaningSession>> fetchSessions() async {
    final c = client;
    final user = currentUser;
    if (c == null || user == null) return const [];

    final rows = await c
        .from('cleaning_sessions')
        .select()
        .eq('user_id', user.id)
        .order('started_at', ascending: false)
        .limit(200);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(CleaningSession.fromSupabaseRow)
        .toList();
  }

  Future<bool> upsertSessions(List<CleaningSession> sessions) async {
    final c = client;
    final user = currentUser;
    if (c == null || user == null || sessions.isEmpty) return false;

    final payload = sessions.map((s) => s.toSupabaseRow(user.id)).toList();
    await c.from('cleaning_sessions').upsert(payload, onConflict: 'id');
    return true;
  }

  Future<void> logRobotEvent({
    required String eventType,
    required String severity,
    required String message,
    Map<String, dynamic> metadata = const {},
  }) async {
    final c = client;
    final user = currentUser;
    if (c == null || user == null) return;

    try {
      await c.from('robot_events').insert({
        'user_id': user.id,
        'event_type': eventType,
        'severity': severity,
        'message': message,
        'metadata': metadata,
      });
    } catch (_) {
      // Non-critical cloud telemetry failure must never disrupt local control
    }
  }
}
