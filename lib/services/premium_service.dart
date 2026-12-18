import '../config.dart';
import '../models.dart';
import 'supabase_service.dart';

class PremiumService {
  static final PremiumService _inst = PremiumService._();
  factory PremiumService() => _inst;
  PremiumService._();

  static const _table = 'premium_trials';

  Future<PremiumState> getState(String userId) async {
    final row = await SupabaseService.client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) return PremiumState();
    return PremiumState(
      startedAt: DateTime.tryParse(row['started_at']?.toString() ?? ''),
      expiresAt: DateTime.tryParse(row['expires_at']?.toString() ?? ''),
    );
  }

  /// Diberikan sekali saat pertama kali pairing berhasil.
  Future<PremiumState> grantTrialIfAbsent(String userId) async {
    final existing = await getState(userId);
    if (existing.startedAt != null) return existing;
    final now = DateTime.now();
    final expires = now.add(AppConfig.premiumTrialDuration);
    await SupabaseService.client.from(_table).upsert({
      'user_id': userId,
      'started_at': now.toIso8601String(),
      'expires_at': expires.toIso8601String(),
    });
    return PremiumState(startedAt: now, expiresAt: expires);
  }

  Future<bool> isPremium(String userId) async {
    final state = await getState(userId);
    return state.isActive;
  }
}