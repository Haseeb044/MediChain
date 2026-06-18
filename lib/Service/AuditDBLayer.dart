import 'ApiService.dart';

class AuditDBLayer {
  final ApiService _api = ApiService.instance;

  Future<void> log({
    required String actorUserId,
    required String action,
    required String entity,
    String? entityId,
    Map<String, dynamic>? details,
  }) async {
    try {
      await _api.post('/auth/log-audit', {
        'actor_user_id': actorUserId,
        'action': action,
        'entity': entity,
        'entity_id': entityId,
        'details': details ?? {},
      });
    } catch (_) {}
  }
}
