import 'package:di_foundation/di_foundation.dart';
import 'package:test/test.dart';
import 'fakes/fake_observer.dart';
import 'fakes/fake_resolver.dart';
import 'fakes/fixtures.dart';

// ─── Minimal stubs ────────────────────────────────────────────────────────────

class _FakeProviders implements DiProviders<Object> {
  @override
  List<Object> providers() => [];

  @override
  R wrap<R>({required R child}) => child;
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

InjectorEnvironment<Object> _makeTestEnv({
  List<DiRegistrar>? registrars,
  FakeObserver? observer,
}) => InjectorEnvironment.test(
  stateManagement: _FakeProviders(),
  resolver: FakeResolver(),
  registrars: registrars ?? [],
  observer: observer,
);

void main() {
  // Always reset singleton between tests
  tearDown(InjectorEnvironment.reset);

  // ─── Singleton access ────────────────────────────────────────────────────

  group('InjectorEnvironment — singleton', () {
    test('instance throws StateError before initialization', () {
      expect(() => InjectorEnvironment.instance, throwsA(isA<StateError>()));
    });

    test('instance returns the same object after test factory', () {
      final env = _makeTestEnv();
      expect(InjectorEnvironment.instance, same(env));
    });

    test('second factory call overwrites the first instance', () {
      _makeTestEnv();
      final second = _makeTestEnv();
      expect(InjectorEnvironment.instance, same(second));
    });

    test('reset() clears the singleton — instance throws again', () async {
      _makeTestEnv();
      await InjectorEnvironment.reset();
      expect(() => InjectorEnvironment.instance, throwsA(isA<StateError>()));
    });
  });

  // ─── Production factory ──────────────────────────────────────────────────

  group('InjectorEnvironment.production()', () {
    test('onPreInit is called before the injector is constructed', () {
      var called = false;
      InjectorEnvironment.production(
        stateManagement: _FakeProviders(),
        resolver: FakeResolver(),
        registrars: [],
        onPreInit: () => called = true,
      );
      expect(called, isTrue);
    });

    test('onPreInit is optional — omitting it does not throw', () {
      expect(
        () => InjectorEnvironment.production(
          stateManagement: _FakeProviders(),
          resolver: FakeResolver(),
          registrars: [],
        ),
        returnsNormally,
      );
    });

    test('customDi overrides the default injector', () {
      final resolver = FakeResolver();
      final customDi = DependencyInjector<Object>(
        providers: _FakeProviders(),
        resolver: resolver,
      );
      final env = InjectorEnvironment.production(
        stateManagement: _FakeProviders(),
        resolver: FakeResolver(), // this one should be ignored
        registrars: [],
        customDi: customDi,
      );
      expect(identical(env.di, customDi), isTrue);
    });
  });

  // ─── Test factory ────────────────────────────────────────────────────────

  group('InjectorEnvironment.test()', () {
    test('creates environment without throwing', () {
      expect(() => _makeTestEnv(), returnsNormally);
    });

    test('di.init() boots registrars correctly', () async {
      final env = _makeTestEnv(registrars: [CoreOnlyRegistrar()]);
      await env.di.init();
      expect(env.di.resolver.isRegisteredByType(FakeStorage), isTrue);
    });

    test('observer receives events during boot', () async {
      final observer = FakeObserver();
      final env = _makeTestEnv(
        registrars: [CoreOnlyRegistrar()],
        observer: observer,
      );
      await env.di.init();

      expect(observer.phaseStarts, contains(DiPriority.core));
      expect(observer.registrations.map((r) => r.$1), contains(FakeStorage));
    });
  });

  // ─── Reset isolation ─────────────────────────────────────────────────────

  group('InjectorEnvironment — test isolation via reset()', () {
    test('each test gets a fresh environment after tearDown reset', () async {
      final envA = _makeTestEnv(registrars: [CoreOnlyRegistrar()]);
      await envA.di.init();
      await InjectorEnvironment.reset();

      // Simulate next test
      final envB = _makeTestEnv(registrars: []);
      expect(identical(envA, envB), isFalse);
      expect(envB.di.resolver.isRegisteredByType(FakeStorage), isFalse);
    });
  });
}
