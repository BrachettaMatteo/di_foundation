import 'package:di_foundation/src/domain/priority.dart';

/// Contract for observing lifecycle events emitted by the DI orchestration engine.
///
/// Implement this interface to receive granular telemetry during container
/// initialization, reset, and error phases without coupling to any specific
/// logging library.
///
/// Example — minimal console observer:
/// ```dart
/// class ConsoleObserver implements DiObserver {
///   @override
///   void onPhaseStart(DiPriority priority) =>
///       print('[DI] Phase start: ${priority.name}');
///
///   @override
///   void onPhaseComplete(DiPriority priority, Duration elapsed) =>
///       print('[DI] Phase complete: ${priority.name} in ${elapsed.inMilliseconds}ms');
///
///   @override
///   void onRegister(Type type, DiPriority priority, {required bool isAsync}) =>
///       print('[DI] Registered: $type (${isAsync ? "async" : "sync"}) @ ${priority.name}');
///
///   @override
///   void onReset(Type type) => print('[DI] Reset: $type');
///
///   @override
///   void onError(Object error, StackTrace stackTrace, DiPriority priority) =>
///       print('[DI] Error during ${priority.name}: $error');
/// }
/// ```
abstract interface class DiObserver {
  /// Called immediately before synchronous registrations begin for [priority].
  void onPhaseStart(DiPriority priority);

  /// Called after both sync and async registrations for [priority] are complete.
  ///
  /// [elapsed] measures total wall-clock time for the entire phase,
  /// including the `allReady()` barriers.
  void onPhaseComplete(DiPriority priority, Duration elapsed);

  /// Called each time a type [type] is successfully registered into the container.
  ///
  /// [isAsync] distinguishes lazy/eager singletons from async factory registrations.
  void onRegister(Type type, DiPriority priority, {required bool isAsync});

  /// Called each time a type [type] is removed from the container during a reset.
  void onReset(Type type);

  /// Called when an unhandled error occurs during a registration phase.
  ///
  /// The phase that triggered the error is provided via [priority].
  /// The orchestrator re-throws the error after notifying the observer.
  void onError(Object error, StackTrace stackTrace, DiPriority priority);
}
