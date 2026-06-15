import 'package:di_foundation/src/dependency_injector.dart';
import 'package:di_foundation/src/domain/observer.dart';
import 'package:di_foundation/src/domain/providers.dart';
import 'package:di_foundation/src/domain/registrar.dart';
import 'package:di_foundation/src/domain/resolver.dart';

/// Encapsulates the full runtime environment configuration of the application.
///
/// Acts as a controlled singleton provider for the [DependencyInjector],
/// exposing two named factories for production and test contexts.
///
/// ### Setup in `main.dart`:
/// ```dart
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///
///   final env = InjectorEnvironment.production(
///     stateManagement: AppProviders(),
///     resolver: GetItResolver(),
///     registrars: [CoreRegistrar(), NetworkRegistrar()],
///     observer: kDebugMode ? ConsoleObserver() : null,
///   );
///
///   await env.di.init();
///   runApp(env.di.inject(child: const MyApp()));
/// }
/// ```
///
/// ### Setup in tests:
/// ```dart
/// setUp(() {
///   InjectorEnvironment.test(
///     stateManagement: FakeProviders(),
///     resolver: FakeResolver(),
///     registrars: [FakeRegistrar()],
///   );
/// });
///
/// tearDown(InjectorEnvironment.reset);
/// ```
final class InjectorEnvironment<P extends Object> {
  /// The internal static backing field holding the active environment instance.
  static InjectorEnvironment? _instance;

  /// Global access point for the active runtime environment.
  ///
  /// Throws a [StateError] if accessed before calling **production** or **test**.
  static InjectorEnvironment get instance {
    if (_instance == null) {
      throw StateError(
        'InjectorEnvironment has not been initialized. '
        'Call InjectorEnvironment.production() or InjectorEnvironment.test() first.',
      );
    }
    return _instance!;
  }

  /// The orchestration engine managing all dependency layers.
  final DependencyInjector<P> di;

  InjectorEnvironment._({required this.di});

  // ─── Shared initializer ───────────────────────────────────────────────────

  static InjectorEnvironment<P> _initialize<P extends Object>({
    required DiProviders<P> providers,
    required DiResolver resolver,
    required List<DiRegistrar> registrars,
    DiObserver? observer,
    DependencyInjector<P>? customDi,
  }) {
    final instance = InjectorEnvironment<P>._(
      di:
          customDi ??
          DependencyInjector<P>(
            providers: providers,
            resolver: resolver,
            registrars: registrars,
            observer: observer,
          ),
    );
    _instance = instance;
    return instance;
  }

  // ─── Production factory ───────────────────────────────────────────────────

  /// Builds the environment for production or development runtime.
  ///
  /// [onPreInit] is called before the injector is constructed — use it for
  /// any platform-level setup (e.g. `WidgetsFlutterBinding.ensureInitialized()`).
  /// [observer] is optional — pass a [DiObserver] implementation to receive
  /// telemetry events during boot.
  factory InjectorEnvironment.production({
    required DiProviders<P> stateManagement,
    required DiResolver resolver,
    required List<DiRegistrar> registrars,
    DiObserver? observer,
    void Function()? onPreInit,
    DependencyInjector<P>? customDi,
  }) {
    onPreInit?.call();
    return _initialize(
      providers: stateManagement,
      resolver: resolver,
      registrars: registrars,
      observer: observer,
      customDi: customDi,
    );
  }

  // ─── Test factory ─────────────────────────────────────────────────────────

  /// Builds an isolated environment for unit and widget tests.
  ///
  /// Skips any production pre-init hooks. Always call [reset] in `tearDown`
  /// to avoid state leaking between tests.
  factory InjectorEnvironment.test({
    required DiProviders<P> stateManagement,
    required DiResolver resolver,
    required List<DiRegistrar> registrars,
    DiObserver? observer,
    DependencyInjector<P>? customDi,
  }) => _initialize(
    providers: stateManagement,
    resolver: resolver,
    registrars: registrars,
    observer: observer,
    customDi: customDi,
  );

  // ─── Lifecycle ────────────────────────────────────────────────────────────

  /// Resets the singleton instance.
  ///
  /// Must be called in `tearDown` when using [InjectorEnvironment.test] to prevent
  /// state from leaking between tests.
  // ignore: invalid_use_of_visible_for_testing_member
  static Future<void> reset() async {
    await _instance?.di.resolver.resetAll();
    _instance = null;
  }
}
