import 'package:di_foundation/di_foundation.dart';

/// Test spy for [DiObserver].
///
/// Records every event emitted during the DI lifecycle so tests can assert
/// on what happened, in which order, and with which arguments.
class FakeObserver implements DiObserver {
  final List<String> log = [];

  // Structured collections for precise assertions
  final List<DiPriority> phaseStarts = [];
  final List<(DiPriority, Duration)> phaseCompletes = [];
  final List<(Type, DiPriority, bool)> registrations =
      []; // (type, priority, isAsync)
  final List<Type> resets = [];
  final List<(Object, DiPriority)> errors = [];

  @override
  void onPhaseStart(DiPriority priority) {
    phaseStarts.add(priority);
    log.add('phase_start:${priority.name}');
  }

  @override
  void onPhaseComplete(DiPriority priority, Duration elapsed) {
    phaseCompletes.add((priority, elapsed));
    log.add('phase_complete:${priority.name}');
  }

  @override
  void onRegister(Type type, DiPriority priority, {required bool isAsync}) {
    registrations.add((type, priority, isAsync));
    log.add('register:$type@${priority.name}(${isAsync ? 'async' : 'sync'})');
  }

  @override
  void onReset(Type type) {
    resets.add(type);
    log.add('reset:$type');
  }

  @override
  void onError(Object error, StackTrace stackTrace, DiPriority priority) {
    errors.add((error, priority));
    log.add('error:${priority.name}');
  }

  void clear() {
    log.clear();
    phaseStarts.clear();
    phaseCompletes.clear();
    registrations.clear();
    resets.clear();
    errors.clear();
  }
}
