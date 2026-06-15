import 'package:di_foundation/di_foundation.dart';

/// In-memory [DiResolver] implementation for testing.
///
/// Stores registrations in plain maps keyed by (Type, instanceName) —
/// supporting multiple registrations of the same type under different names.
class FakeResolver implements DiResolver {
  final Map<_Key, Object> _instances = {};
  final Map<_Key, Object Function()> _factories = {};
  final Map<_Key, Future<Object> Function()> _asyncFactories = {};
  final Map<_Key, Object?> _asyncInstances = {};

  @override
  void registerSingleton<T extends Object>(T instance, {String? instanceName}) {
    _instances[_Key(T, instanceName)] = instance;
  }

  @override
  void registerLazySingleton<T extends Object>(
    T Function() factory, {
    String? instanceName,
  }) {
    _factories[_Key(T, instanceName)] = factory;
  }

  @override
  Future<void> registerSingletonAsync<T extends Object>(
    Future<T> Function() factory, {
    String? instanceName,
  }) async {
    final key = _Key(T, instanceName);
    _asyncFactories[key] = factory;
    _asyncInstances[key] = null;
  }

  @override
  T get<T extends Object>({String? instanceName}) {
    final key = _Key(T, instanceName);
    if (_instances.containsKey(key)) return _instances[key] as T;
    if (_factories.containsKey(key)) {
      final instance = _factories[key]!() as T;
      _instances[key] = instance;
      _factories.remove(key);
      return instance;
    }
    if (_asyncInstances.containsKey(key)) {
      final v = _asyncInstances[key];
      if (v != null) return v as T;
    }
    throw StateError('Type $T (name: $instanceName) is not registered.');
  }

  @override
  Future<T> getAsync<T extends Object>({String? instanceName}) async {
    await isReady<T>(instanceName: instanceName);
    return get<T>(instanceName: instanceName);
  }

  @override
  bool isRegistered<T extends Object>({String? instanceName}) =>
      isRegisteredByType(T, instanceName: instanceName);

  @override
  bool isRegisteredByType(Type type, {String? instanceName}) {
    final key = _Key(type, instanceName);
    return _instances.containsKey(key) ||
        _factories.containsKey(key) ||
        _asyncInstances.containsKey(key);
  }

  @override
  void unregister<T extends Object>({String? instanceName}) {
    final key = _Key(T, instanceName);
    _instances.remove(key);
    _factories.remove(key);
    _asyncFactories.remove(key);
    _asyncInstances.remove(key);
  }

  @override
  void unregisterByType(Type type, {String? instanceName}) {
    final key = _Key(type, instanceName);
    _instances.remove(key);
    _factories.remove(key);
    _asyncFactories.remove(key);
    _asyncInstances.remove(key);
  }

  @override
  Future<void> resetAll() async {
    _instances.clear();
    _factories.clear();
    _asyncFactories.clear();
    _asyncInstances.clear();
  }

  @override
  Future<void> allReady() async {
    for (final entry in _asyncFactories.entries) {
      _asyncInstances[entry.key] = await entry.value();
    }
    _asyncFactories.clear();
  }

  @override
  Future<void> isReady<T extends Object>({String? instanceName}) async {
    final key = _Key(T, instanceName);
    if (_asyncFactories.containsKey(key)) {
      _asyncInstances[key] = await _asyncFactories[key]!();
      _asyncFactories.remove(key);
    }
  }

  int get registeredCount =>
      _instances.length + _factories.length + _asyncInstances.length;
}

class _Key {
  final Type type;
  final String? name;
  const _Key(this.type, this.name);

  @override
  bool operator ==(Object other) =>
      other is _Key && other.type == type && other.name == name;

  @override
  int get hashCode => Object.hash(type, name);
}
