import 'package:get_it/get_it.dart';
import 'package:di_foundation/di_foundation.dart';

/// Concrete implementation of the [DiResolver] contract powered by the `get_it` package.
///
/// This class acts as the centralized boundary for the third-party service locator.
/// It encapsulates type-erasure workarounds by tracking compilation-phase callbacks
/// to enable seamless, dynamic runtime teardown operations.
class GetItResolver implements DiResolver {
  final _locator = GetIt.instance;

  /// Caches typed teardown closures during registration when [T] is statically evaluated.
  ///
  /// This map bridges static generic types with dynamic runtime [Type] objects,
  /// enabling granular dependency unregistration inside [unregisterByType].
  final Map<Type, void Function()> _unregisterCallbacks = {};

  // ─── Registration ──────────────────────────────────────────────────────

  @override
  void registerSingleton<T extends Object>(T instance, {String? instanceName}) {
    _locator.registerSingleton<T>(instance, instanceName: instanceName);
    _unregisterCallbacks[T] = () =>
        _locator.unregister<T>(instanceName: instanceName);
  }

  @override
  void registerLazySingleton<T extends Object>(
    T Function() factory, {
    String? instanceName,
  }) {
    _locator.registerLazySingleton<T>(factory, instanceName: instanceName);
    _unregisterCallbacks[T] = () =>
        _locator.unregister<T>(instanceName: instanceName);
  }

  @override
  Future<void> registerSingletonAsync<T extends Object>(
    Future<T> Function() factory, {
    String? instanceName,
  }) async {
    _locator.registerSingletonAsync<T>(factory, instanceName: instanceName);
    _unregisterCallbacks[T] = () =>
        _locator.unregister<T>(instanceName: instanceName);
  }

  // ─── Resolution ────────────────────────────────────────────────────────

  @override
  T get<T extends Object>({String? instanceName}) =>
      _locator.get<T>(instanceName: instanceName);

  @override
  Future<T> getAsync<T extends Object>({String? instanceName}) =>
      _locator.getAsync<T>(instanceName: instanceName);

  @override
  Future<void> isReady<T extends Object>({String? instanceName}) =>
      _locator.isReady<T>(instanceName: instanceName);

  // ─── Inspection ────────────────────────────────────────────────────────

  @override
  bool isRegistered<T extends Object>({String? instanceName}) =>
      _locator.isRegistered<T>(instanceName: instanceName);

  @override
  bool isRegisteredByType(Type type, {String? instanceName}) =>
      _unregisterCallbacks.containsKey(type);

  // ─── Lifecycle ─────────────────────────────────────────────────────────

  @override
  void unregister<T extends Object>({String? instanceName}) {
    _locator.unregister<T>(instanceName: instanceName);
    _unregisterCallbacks.remove(T);
  }

  @override
  void unregisterByType(Type type, {String? instanceName}) {
    final callback = _unregisterCallbacks[type];
    if (callback == null) return;
    callback();
    _unregisterCallbacks.remove(type);
  }

  @override
  Future<void> resetAll() async {
    print('>>> GetIt before reset: ${_locator.toString()}');
    await _locator.reset(dispose: true);
    _unregisterCallbacks.clear();
    print('>>> GetIt after reset: ${_locator.toString()}');
  }

  @override
  Future<void> allReady() => _locator.allReady();
}
