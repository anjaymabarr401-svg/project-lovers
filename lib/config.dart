// Isi dua nilai di bawah dengan milik project Supabase lu sendiri.
// Dashboard Supabase → Project Settings → API → copy URL + anon public key.
class AppConfig {
  static const String supabaseUrl = 'https://YOUR-PROJECT.supabase.co';
  static const String supabaseAnonKey = 'YOUR-ANON-KEY';

  // Default speed limit motor (km/j)
  static const double defaultSpeedLimitKmh = 45.0;

  // Trial premium
  static const Duration premiumTrialDuration = Duration(hours: 1);

  // MapLibre style (3D buildings, free, no API key)
  static const String mapStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';

  // Interval background location update (detik)
  static const int locationUpdateIntervalSec = 10;

  // Baterai low alert threshold
  static const int batteryLowThreshold = 15;
}
