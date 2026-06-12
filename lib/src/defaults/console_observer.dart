import 'package:di_foundation/src/domain/observer.dart';
import 'package:di_foundation/src/domain/priority.dart';

/// A concrete implementation of [DiObserver] that outputs lifecycle telemetry
/// directly to the system console using standard [print] statements.
///
/// This observer provides human-readable logs for phased bootstrapping,
/// synchronous/asynchronous registrations, teardowns, and initialization errors.
class ConsoleObserver implements DiObserver {
  @override
  void onPhaseStart(DiPriority priority) => print('[DI] ▶ ${priority.name}');

  @override
  void onPhaseComplete(DiPriority priority, Duration elapsed) =>
      print('[DI] ✓ ${priority.name} — ${elapsed.inMilliseconds}ms');

  @override
  void onRegister(Type type, DiPriority priority, {required bool isAsync}) =>
      print('[DI]   + $type');

  @override
  void onReset(Type type) => print('[DI]   - $type');

  @override
  void onError(Object error, StackTrace stackTrace, DiPriority priority) =>
      print('[DI] ✗ ${priority.name}: $error');
}
