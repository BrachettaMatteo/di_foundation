/// Holds application-level configuration resolved at boot time.
/// Registered at [DiPriority.core] — available to all upper layers.
class AppConfig {
  final String appName;
  final String version;

  const AppConfig({required this.appName, required this.version});
}
