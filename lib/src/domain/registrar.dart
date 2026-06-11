import 'dart:async';

import 'package:di_foundation/src/domain/action_type.dart';
import 'package:di_foundation/src/domain/observer.dart';
import 'package:di_foundation/src/domain/priority.dart';
import 'package:di_foundation/src/domain/resolver.dart';

/// Composite key that uniquely identifies a registration within the container.
///
/// Mirrors the same (type, instanceName) identity used by [DiResolver],
/// allowing [DiRegistrar] to track — and selectively tear down — multiple
/// registrations of the same type registered under different names.
///
/// Example: two `IStorage` registrations can coexist as
/// `_DiOwnerKey(IStorage, null)` and `_DiOwnerKey(IStorage, 'backup')`.
final class _DiOwnerKey {
  final Type type;
  final String? instanceName;

  const _DiOwnerKey(this.type, this.instanceName);

  @override
  bool operator ==(Object other) =>
      other is _DiOwnerKey &&
      other.type == type &&
      other.instanceName == instanceName;

  @override
  int get hashCode => Object.hash(type, instanceName);

  @override
  String toString() => instanceName != null ? '$type($instanceName)' : '$type';
}

/// Base contract and template coordinator for localized DI registration modules.
///
/// Concrete implementations declaratively expose their target elements through the [elements]
/// getter using utility helpers like [syncAction], [syncEagerAction], and [asyncAction].
/// Type tracking and granular [reset] operations are automatically managed by this base class.
///
/// Multiple registrations of the same interface under different **instanceNames**
/// are fully supported — each is tracked independently:
/// ```dart
/// syncAction<IStorage>(DiPriority.core, () => LocalStorage()),
/// syncAction<IStorage>(DiPriority.core, () => SecureStorage(), instanceName: 'secure'),
/// ```
///
/// Example:
/// ```dart
/// class AppCoreRegistrar extends DiRegistrar {
///   @override
///   List<DiAction> get elements => [
///     syncAction<IServiceStorage>(DiPriority.core, () => ServiceStorageLocalImpl()),
///     asyncAction<ICategoryConfigService>(DiPriority.service, () async => ...),
///   ];
/// }
/// ```
abstract class DiRegistrar {
  /// Declarative list of all registration actions defined within this module.
  List<DiAction> get elements;

  /// Tracks every registration owned by this module as a (type, instanceName) → priority map.
  ///
  /// Using a composite key means two registrations of the same type under
  /// different names are stored and torn down independently.
  final Map<_DiOwnerKey, DiPriority> _owned = {};

  // ─── Internal execution ──────────────────────────────────────────────────

  /// Executes all synchronous registrations for [priority].
  void register(
    DiPriority priority,
    DiResolver resolver, {
    DiObserver? observer,
  }) {
    final targets = elements
        .where((e) => e.priority == priority && !e.isAsync)
        .toList();

    for (final e in targets) {
      unawaited(e.action(resolver, observer: observer));
    }
  }

  /// Executes all asynchronous registrations for [priority] in parallel.
  Future<void> registerAsync(
    DiPriority priority,
    DiResolver resolver, {
    DiObserver? observer,
  }) async {
    final targets = elements
        .where((e) => e.priority == priority && e.isAsync)
        .toList();
    await Future.wait(
      targets.map((e) => e.action(resolver, observer: observer)),
    );
  }

  /// Selectively unregisters registrations owned by this module.
  ///
  /// If [priority] is provided, only registrations at that priority level
  /// are removed — all other layers remain untouched.
  /// If [priority] is omitted, all owned registrations are removed (full reset).
  ///
  /// [observer] receives [DiObserver.onReset] for each removed registration.
  void reset(
    DiResolver resolver, {
    DiObserver? observer,
    DiPriority? priority,
  }) {
    final targets = priority != null
        ? _owned.entries
              .where((e) => e.value == priority)
              .map((e) => e.key)
              .toList()
        : _owned.keys.toList();

    for (final key in targets) {
      if (resolver.isRegisteredByType(
        key.type,
        instanceName: key.instanceName,
      )) {
        resolver.unregisterByType(key.type, instanceName: key.instanceName);
        observer?.onReset(key.type);
      }
      _owned.remove(key);
    }
  }

  @override
  String toString() => 'DiRegistrar(owned: $_owned)';

  // ─── Action builders ─────────────────────────────────────────────────────

  /// Constructs a lazy synchronous [DiAction] with automatic tracking for [T].
  ///
  /// Uses [DiResolver.registerLazySingleton] — instance is created on first resolution.
  /// Multiple registrations of [T] are allowed using distinct [instanceName]s.
  DiAction syncAction<T extends Object>(
    DiPriority priority,
    T Function() factory, {
    String? instanceName,
  }) {
    final capturedPriority = priority;
    final key = _DiOwnerKey(T, instanceName);
    return (
      priority: capturedPriority,
      isAsync: false,
      action: (DiResolver resolver, {DiObserver? observer}) async {
        resolver.registerLazySingleton<T>(factory, instanceName: instanceName);
        _owned[key] = capturedPriority;
        observer?.onRegister(T, capturedPriority, isAsync: false);
      },
    );
  }

  /// Constructs an eager synchronous [DiAction] with automatic tracking for [T].
  ///
  /// Uses [DiResolver.registerSingleton] — instance is allocated immediately.
  /// Multiple registrations of [T] are allowed using distinct [instanceName]s.
  DiAction syncEagerAction<T extends Object>({
    required DiPriority priority,
    required T instance,
    String? instanceName,
  }) {
    final capturedPriority = priority;
    final key = _DiOwnerKey(T, instanceName);
    return (
      priority: capturedPriority,
      isAsync: false,
      action: (DiResolver resolver, {DiObserver? observer}) async {
        resolver.registerSingleton<T>(instance, instanceName: instanceName);
        _owned[key] = capturedPriority;
        observer?.onRegister(T, capturedPriority, isAsync: false);
      },
    );
  }

  /// Constructs an asynchronous [DiAction] with automatic tracking for [T].
  ///
  /// Allocations within the same phase run concurrently via [Future.wait].
  /// Multiple registrations of [T] are allowed using distinct [instanceName]s.
  DiAction asyncAction<T extends Object>(
    DiPriority priority,
    Future<T> Function() factory, {
    String? instanceName,
  }) {
    final capturedPriority = priority;
    final key = _DiOwnerKey(T, instanceName);
    return (
      priority: capturedPriority,
      isAsync: true,
      action: (DiResolver resolver, {DiObserver? observer}) async {
        await resolver.registerSingletonAsync<T>(
          factory,
          instanceName: instanceName,
        );
        await resolver.isReady<T>();
        _owned[key] = capturedPriority;
        observer?.onRegister(T, capturedPriority, isAsync: true);
      },
    );
  }
}
