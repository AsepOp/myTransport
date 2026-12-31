/// Central application configuration for myTransport.
class AppConfig {
  AppConfig._();

  /// Set to `true` ONLY after adding a real Google Maps API key to
  /// `android/app/src/main/AndroidManifest.xml` (and `web/index.html` if
  /// targeting Web). While `false`, the app uses OpenStreetMap (`flutter_map`)
  /// so real Kuala Terengganu / UMT streets load with zero API key required.
  static const bool hasGoogleMapsApiKey = true;

  /// Default map renderer preference. Uses free OpenStreetMap by default so
  /// live road-snapped routes load without requiring Google Cloud billing;
  /// users can still toggle to Google Maps in Profile or Live Tracker.
  static const bool defaultUseGoogleMaps = false;

  /// Time window (in minutes) during which passenger CrowdSync reports remain
  /// valid before expiring as stale.
  static const int crowdSyncWindowMinutes = 15;

  /// Minimum number of valid recent 'Delay' reports on the same route required
  /// to trigger the rule-based CrowdSync delay banner.
  static const int delayAlertThreshold = 2;

  /// Approximate rule-based ETA delay added (in minutes) per active delay alert.
  static const int estimatedDelayAdjustmentMins = 4;

  /// Default duration (in minutes) before a newly submitted report expires.
  static const int reportExpiryMinutes = 30;

  /// Minimum cooldown (in minutes) before the same user can submit another
  /// new report on the same route (they can still edit their existing report).
  static const int reportCooldownMinutes = 3;

  /// Maximum distance (km) from any stop or live bus on the route to pass the
  /// CrowdSync GPS proximity check when live device GPS is available.
  static const double proximityRadiusKm = 2.5;
}
