import 'package:di_foundation/src/domain/observer.dart';
import 'package:di_foundation/src/domain/priority.dart';
import 'package:di_foundation/src/domain/resolver.dart';

/// A type definition representing a single Dependency Injection (DI) initialization action.
///
/// Encapsulates the executable registration logic, its execution priority,
/// and whether it should run asynchronously during the boot sequence.
///
/// The **action** function receives the [DiResolver] plus optional **observer**
/// context so each action can emit telemetry events without coupling to any
/// specific logging library.
///
/// ### Fields:
/// - **action**: The registration logic callback. Receives [DiResolver] and an optional [DiObserver].
/// - **priority**: Execution order defined by [DiPriority].
/// - **isAsync**: When `true`, the action is awaited concurrently with sibling async actions.
///
/// ### Example Usage:
/// ```dart
/// final DiAction myAction = (
///   action: (resolver, {observer}) async {
///     // Registration logic here
///   },
///   priority: DiPriority.high,
///   isAsync: true,
/// );
/// ```
typedef DiAction = ({
  /// The executable registration function.
  ///
  /// Takes a required `resolver` to register or resolve dependencies,
  /// and an optional [observer] for tracking lifecycle and telemetry events.
  ///
  /// Returns a [Future] that completes when the registration logic is done.
  Future<void> Function(DiResolver resolver, {DiObserver? observer}) action,

  /// The execution priority that dictates the sorting order of this action
  /// within the dependency injection boot sequence.
  ///
  /// Represents a [DiPriority] value used by the bootstrapper to orchestrate phase execution.
  DiPriority priority,

  /// Flags whether this action can be executed concurrently (`true`)
  /// alongside other asynchronous actions in the same priority phase,
  /// or sequentially (`false`).
  bool isAsync,
});
