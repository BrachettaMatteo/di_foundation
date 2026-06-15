/// A complete abstraction contract for the underlying Service Locator.
///
/// This interface isolates the framework's dependency injection implementation.
/// No file outside the concrete implementation (e.g., `GetItResolver`) should have
/// direct knowledge of the third-party DI library, allowing seamless engine swaps.
abstract interface class DiResolver {
  // ─── Registration ────────────────────────────────────────────────────────

  /// Registers an already instantiated object as an eager singleton.
  void registerSingleton<T extends Object>(T instance, {String? instanceName});

  /// Registers a lazy singleton factory. The instance is created only upon its first resolution request.
  void registerLazySingleton<T extends Object>(
    T Function() factory, {
    String? instanceName,
  });

  /// Registers an asynchronous singleton factory. Useful for dependencies requiring I/O initialization.
  Future<void> registerSingletonAsync<T extends Object>(
    Future<T> Function() factory, {
    String? instanceName,
  });

  // ─── Resolution ──────────────────────────────────────────────────────────

  /// Synchronously resolves a registered dependency.
  ///
  /// Throws a [StateError] if the requested type [T] has not been registered.
  T get<T extends Object>({String? instanceName});

  /// Asynchronously resolves a dependency, awaiting its internal initialization readiness.
  Future<T> getAsync<T extends Object>({String? instanceName});

  // ─── Inspection ──────────────────────────────────────────────────────────

  /// Checks whether type [T] is registered via compile-time static type evaluation.
  bool isRegistered<T extends Object>({String? instanceName});

  /// Checks whether a specific [Type] is registered via dynamic runtime evaluation.
  ///
  /// [instanceName] allows disambiguating between multiple registrations of the same type.
  bool isRegisteredByType(Type type, {String? instanceName});

  // ─── Lifecycle ────────────────────────────────────────────────────────────

  /// Removes the registration of type [T] using static type evaluation.
  void unregister<T extends Object>({String? instanceName});

  /// Removes the registration of a specific [Type] using dynamic runtime evaluation.
  ///
  /// [instanceName] allows targeting a specific named registration, leaving
  /// other registrations of the same type untouched.
  void unregisterByType(Type type, {String? instanceName});

  /// Resets the entire locator state.
  Future<void> resetAll();

  /// Awaits all registered asynchronous singletons to complete their initialization.
  Future<void> allReady();

  /// Awaits a specific asynchronous singleton [T] to signal its readiness.
  Future<void> isReady<T extends Object>({String? instanceName});
}
