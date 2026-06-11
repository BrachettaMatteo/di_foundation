import 'package:di_foundation/src/domain/observer.dart';
import 'package:di_foundation/src/domain/priority.dart';

/// A concrete implementation of [DiObserver] that outputs lifecycle telemetry
/// directly to the system console using standard [print] statements.
///
/// This observer provides human-readable logs for phased bootstrapping,
/// synchronous/asynchronous registrations, teardowns, and initialization errors.
class ConsoleObserver implements DiObserver {
  /// Triggered immediately before a specific [DiPriority] phase begins its registration process.
  @override
  void onPhaseStart(DiPriority priority) => print('[DI] ▶ ${priority.name}');

  /// Triggered when all registrations within a [DiPriority] phase have completed successfully.
  ///
  /// Receives the [elapsed] time taken to completely boot the phase (including async boundaries).
  @override
  void onPhaseComplete(DiPriority priority, Duration elapsed) =>
      print('[DI] ✓ ${priority.name} — ${elapsed.inMilliseconds}ms');

  /// Triggered whenever a new dependency [type] is successfully registered within the locator.
  ///
  /// Indicates whether the component registration was [isAsync].
  @override
  void onRegister(Type type, DiPriority priority, {required bool isAsync}) =>
      print('[DI]   + $type');

  /// Triggered when a specific dependency [type] is unregistered or cleared from the locator.
  @override
  void onReset(Type type) => print('[DI]   - $type');

  /// Triggered when an unhandled exception occurs during the initialization of a [priority] phase.
  @override
  void onError(Object error, StackTrace stackTrace, DiPriority priority) =>
      print('[DI] ✗ ${priority.name}: $error');
}
