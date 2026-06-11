import 'package:di_foundation/src/domain/observer.dart';
import 'package:di_foundation/src/domain/priority.dart';
import 'package:di_foundation/src/domain/providers.dart';
import 'package:di_foundation/src/domain/registrar.dart';
import 'package:di_foundation/src/domain/resolver.dart';

/// The central orchestration engine of the Dependency Injection (DI) ecosystem.
///
/// Responsibilities:
/// - Coordinates phased component registration matching strict [DiPriority] orders.
/// - Guarantees all synchronous and asynchronous phases completely clear before advancing.
/// - Emits granular lifecycle telemetry via an optional [DiObserver].
/// - Exposes granular, priority-isolated teardown and dynamic re-initialization hooks.
///
/// ### Usage inside `main.dart`:
/// ```dart
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///
///   final di = DependenciesInjector(
///     providers: AppProviders(),
///     resolver: GetItResolver(),
///     registrars: [CoreRegistrar(), NetworkRegistrar(), FeatureRegistrar()],
///     observer: ConsoleObserver(), // optional
///   );
///
///   await di.init();
///   runApp(di.inject(child: const MyApp()));
/// }
/// ```
class DependencyInjector<P extends Object> {
  /// The collection of underlying providers wrapping the dependency graph.
  final DiProviders<P> _diProviders;

  /// The list of modules/registrars responsible for declaring individual dependencies.
  final List<DiRegistrar> _registrars;

  /// The concrete locator implementation (e.g., GetIt backend) handling
  /// registration and resolution.
  final DiResolver _resolver;

  /// An optional lifecycle observer used for logging,
  /// telemetry, and error reporting.
  final DiObserver? _observer;

  /// Creates a new [DependencyInjector] instance.
  ///
  /// Requires a [providers] container, a concrete [resolver],
  /// and accepts optional lists of [registrars] and a lifecycle [observer].
  DependencyInjector({
    required DiProviders<P> providers,
    required DiResolver resolver,
    List<DiRegistrar>? registrars,
    DiObserver? observer,
  }) : _diProviders = providers,
       _resolver = resolver,
       _registrars = registrars ?? [],
       _observer = observer;

  // ─── Boot ────────────────────────────────────────────────────────────────

  /// Executes the sequential bootstrapping routine across all architectural layers.
  ///
  /// For each [DiPriority] tier:
  /// 1. Fires [DiObserver.onPhaseStart].
  /// 2. Runs all synchronous registrations sequentially.
  /// 3. Awaits [DiResolver.allReady] to ensure sync components are stable.
  /// 4. Runs all asynchronous registrations concurrently via [Future.wait].
  /// 5. Awaits [DiResolver.allReady] again to ensure async initialization completes.
  /// 6. Fires [DiObserver.onPhaseComplete] with elapsed wall-clock time.
  ///
  /// Any exception caught during this pipeline is forwarded to [DiObserver.onError]
  /// before being re-thrown to halt application startup.
  Future<void> init() async {
    for (final priority in DiPriority.values) {
      final stopwatch = Stopwatch()..start();
      _observer?.onPhaseStart(priority);

      try {
        // Step 1: Synchronous registration phase
        for (final registrar in _registrars) {
          registrar.register(priority, _resolver, observer: _observer);
        }
        await _resolver.allReady();

        // Step 2: Asynchronous registration phase executed concurrently
        await Future.wait(
          _registrars.map(
            (r) => r.registerAsync(priority, _resolver, observer: _observer),
          ),
        );
        await _resolver.allReady();
      } catch (error, stackTrace) {
        _observer?.onError(error, stackTrace, priority);
        rethrow;
      }

      stopwatch.stop();
      _observer?.onPhaseComplete(priority, stopwatch.elapsed);
    }
  }

  // ─── Resolution ──────────────────────────────────────────────────────────

  /// Exposes the underlying [DiResolver] to allow manual service location if needed.
  DiResolver get resolver => _resolver;

  /// Wraps the provided [child] widget or component tree with the configured [DiProviders].
  ///
  /// Typically used at the root of the application to inject the dependency context.
  R inject<R>({required R child}) => _diProviders.wrap<R>(child: child);

  // ─── Granular reset ───────────────────────────────────────────────────────

  /// Unregisters only the types that each registrar owns at the specified [priority].
  ///
  /// A registrar with elements at multiple priorities is partially reset —
  /// only its [priority]-level types are removed, while the rest stay intact.
  void resetByPriority(DiPriority priority) {
    for (final registrar in _registrars) {
      final hasPriority = registrar.elements.any((e) => e.priority == priority);
      if (hasPriority) {
        registrar.reset(_resolver, observer: _observer, priority: priority);
      }
    }
  }

  /// Resets and reconstructs only the registrars that declare elements at the specified [priority].
  ///
  /// This performs an isolated teardown of the [priority] tier followed immediately by a
  /// dual-phase (sync/async) re-registration.
  Future<void> reinitializeByPriority(DiPriority priority) async {
    resetByPriority(priority);

    final targets = _registrars
        .where((r) => r.elements.any((e) => e.priority == priority))
        .toList();

    for (final registrar in targets) {
      registrar.register(priority, _resolver, observer: _observer);
    }
    await Future.wait(
      targets.map(
        (r) => r.registerAsync(priority, _resolver, observer: _observer),
      ),
    );
  }

  /// Resets a single [registrar] completely — clearing all its owned types across all priorities.
  ///
  /// Ideal for user logout scenarios where you need to wipe session-scoped dependencies without
  /// touching core infrastructure or unrelated feature modules.
  void resetRegistrar(DiRegistrar registrar) =>
      registrar.reset(_resolver, observer: _observer);
}
