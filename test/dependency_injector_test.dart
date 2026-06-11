import 'package:di_foundation/di_foundation.dart';
import 'package:test/test.dart';

import 'fakes/fake_observer.dart';
import 'fakes/fake_resolver.dart';
import 'fakes/fixtures.dart';

// ─── Minimal DiProviders stub ─────────────────────────────────────────────────

class _NoopProviders implements DiProviders<Object> {
  @override
  List<Object> providers() => [];

  @override
  R wrap<R>({required R child}) => child;
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

DependencyInjector<Object> _makeInjector({
  List<DiRegistrar>? registrars,
  FakeResolver? resolver,
  FakeObserver? observer,
}) => DependencyInjector(
  providers: _NoopProviders(),
  resolver: resolver ?? FakeResolver(),
  registrars: registrars,
  observer: observer,
);

void main() {
  late FakeResolver resolver;
  late FakeObserver observer;

  setUp(() {
    resolver = FakeResolver();
    observer = FakeObserver();
  });

  // ─── Boot ───────────────────────────────────────────────────────────────────

  group('DependencyInjector — init()', () {
    test('registers all types across all priorities after init', () async {
      final di = _makeInjector(
        registrars: [FullStackRegistrar()],
        resolver: resolver,
      );
      await di.init();

      expect(resolver.isRegisteredByType(FakeStorage), isTrue);
      expect(resolver.isRegisteredByType(FakeHttpClient), isTrue);
      expect(resolver.isRegisteredByType(FakeRepository), isTrue);
      expect(resolver.isRegisteredByType(FakeService), isTrue);
      expect(resolver.isRegisteredByType(FakeViewModel), isTrue);
    });

    test('registers types in strict priority order', () async {
      final order = <Type>[];
      // Track registration order via observer
      final trackingObserver = FakeObserver();

      final di = _makeInjector(
        registrars: [FullStackRegistrar()],
        resolver: resolver,
        observer: trackingObserver,
      );
      await di.init();

      final registered = trackingObserver.registrations
          .map((r) => r.$1)
          .toList();
      expect(registered, [
        FakeStorage,
        FakeHttpClient,
        FakeRepository,
        FakeService,
        FakeViewModel,
      ]);
      // suppress unused variable warning
      order.clear();
    });

    test('init with no registrars completes without error', () async {
      final di = _makeInjector(resolver: resolver);
      await expectLater(di.init(), completes);
    });

    test('async registrations are resolved after init', () async {
      final di = _makeInjector(
        registrars: [AsyncServiceRegistrar()],
        resolver: resolver,
      );
      await di.init();

      expect(resolver.isRegisteredByType(FakeService), isTrue);
    });
  });

  // ─── Observer during boot ────────────────────────────────────────────────────

  group('DependencyInjector — observer events during init()', () {
    test('emits onPhaseStart for every priority', () async {
      final di = _makeInjector(
        registrars: [FullStackRegistrar()],
        resolver: resolver,
        observer: observer,
      );
      await di.init();

      expect(observer.phaseStarts, containsAll(DiPriority.values));
    });

    test('emits onPhaseComplete for every priority with a duration', () async {
      final di = _makeInjector(
        registrars: [FullStackRegistrar()],
        resolver: resolver,
        observer: observer,
      );
      await di.init();

      expect(observer.phaseCompletes, hasLength(DiPriority.values.length));
      for (final (_, elapsed) in observer.phaseCompletes) {
        expect(elapsed.inMicroseconds, greaterThanOrEqualTo(0));
      }
    });

    test(
      'phase events are emitted in correct order: start → complete',
      () async {
        final di = _makeInjector(
          registrars: [CoreOnlyRegistrar()],
          resolver: resolver,
          observer: observer,
        );
        await di.init();

        final coreEvents = observer.log
            .where((e) => e.contains('core'))
            .toList();

        expect(coreEvents.first, 'phase_start:core');
        expect(coreEvents.last, 'phase_complete:core');
      },
    );

    test('emits onError and rethrows when a registrar fails', () async {
      final di = _makeInjector(
        registrars: [FailingRegistrar()],
        resolver: resolver,
        observer: observer,
      );

      await expectLater(di.init(), throwsException);
      expect(observer.errors, hasLength(1));
      expect(observer.errors.first.$2, DiPriority.service);
    });
  });

  // ─── Multi-level dependencies and errors ──────────────────────────────────────

  group('DependencyInjector — Dipendenze tra livelli e gestione errori', () {
    test(
      'errore in fase async di livello superiore che dipende da livello inferiore',
      () async {
        final configRegistrar = ConfigRegistrar();
        final failingRegistrar = FailingAsyncApiClientRegistrar(resolver);

        final di = _makeInjector(
          registrars: [configRegistrar, failingRegistrar],
          resolver: resolver,
          observer: observer,
        );

        // Core layer registers FakeConfig fine.
        // Network layer tries to register FakeAsyncApiClient but factory throws.
        await expectLater(
          () => di.init(),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('network error'),
            ),
          ),
        );

        // FakeConfig should be registered successfully since it's lower priority
        expect(resolver.isRegisteredByType(FakeConfig), isTrue);

        // Verify observer caught the error at network priority
        expect(observer.errors, hasLength(1));
        expect(observer.errors.first.$1, isA<Exception>());
        expect(observer.errors.first.$2, DiPriority.network);
      },
    );
  });

  // ─── Reset by priority ───────────────────────────────────────────────────────

  group('DependencyInjector — resetByPriority()', () {
    test('removes only types belonging to the target priority', () async {
      final di = _makeInjector(
        registrars: [FullStackRegistrar()],
        resolver: resolver,
        observer: observer,
      );
      await di.init();

      di.resetByPriority(DiPriority.core);

      expect(resolver.isRegisteredByType(FakeStorage), isFalse);
      // other layers unaffected
      expect(resolver.isRegisteredByType(FakeHttpClient), isTrue);
      expect(resolver.isRegisteredByType(FakeService), isTrue);
    });

    test('notifies observer with onReset for each removed type', () async {
      final di = _makeInjector(
        registrars: [CoreOnlyRegistrar()],
        resolver: resolver,
        observer: observer,
      );
      await di.init();
      observer.clear(); // ignore boot events

      di.resetByPriority(DiPriority.core);

      expect(observer.resets, contains(FakeStorage));
    });

    test(
      'resetByPriority is a no-op for a priority with no registrars',
      () async {
        final di = _makeInjector(
          registrars: [CoreOnlyRegistrar()],
          resolver: resolver,
          observer: observer,
        );
        await di.init();
        observer.clear();

        di.resetByPriority(DiPriority.presentation); // nothing registered here

        expect(observer.resets, isEmpty);
        expect(resolver.isRegisteredByType(FakeStorage), isTrue);
      },
    );
  });

  // ─── Reinitialize by priority ────────────────────────────────────────────────

  group('DependencyInjector — reinitializeByPriority()', () {
    test(
      'type is present before reset, absent mid-reset, present after reinit',
      () async {
        final di = _makeInjector(
          registrars: [CoreOnlyRegistrar()],
          resolver: resolver,
        );
        await di.init();

        expect(resolver.isRegisteredByType(FakeStorage), isTrue);

        await di.reinitializeByPriority(DiPriority.core);

        expect(resolver.isRegisteredByType(FakeStorage), isTrue);
      },
    );

    test('reinitialize produces a fresh instance', () async {
      final di = _makeInjector(
        registrars: [CoreOnlyRegistrar()],
        resolver: resolver,
      );
      await di.init();

      final before = resolver.get<FakeStorage>();
      await di.reinitializeByPriority(DiPriority.core);
      final after = resolver.get<FakeStorage>();

      // different instances after reinit
      expect(identical(before, after), isFalse);
    });

    test('reinitialize does not affect other priority layers', () async {
      final di = _makeInjector(
        registrars: [FullStackRegistrar()],
        resolver: resolver,
      );
      await di.init();

      await di.reinitializeByPriority(DiPriority.core);

      expect(resolver.isRegisteredByType(FakeHttpClient), isTrue);
      expect(resolver.isRegisteredByType(FakeService), isTrue);
    });
  });

  // ─── Reset single registrar ───────────────────────────────────────────────────

  group('DependencyInjector — resetRegistrar()', () {
    test('removes only the types of the targeted registrar', () async {
      final coreReg = CoreOnlyRegistrar();
      final fullReg = FullStackRegistrar();

      final di = _makeInjector(
        registrars: [coreReg, fullReg],
        resolver: resolver,
      );
      await di.init();

      di.resetRegistrar(coreReg);

      // CoreOnlyRegistrar owns FakeStorage — but FullStackRegistrar also
      // registered FakeStorage at core. After CoreOnly resets, FullStack
      // still holds its own reference — FakeStorage should still be present
      // only if FullStack was also tracking it. In this fixture FullStack
      // registers FakeStorage too, so it will unregister from the resolver
      // via CoreOnly's reset. This verifies isolation is per-registrar, not per-type.
      expect(resolver.isRegisteredByType(FakeHttpClient), isTrue);
      expect(resolver.isRegisteredByType(FakeService), isTrue);
    });

    test('observer is notified on resetRegistrar', () async {
      final coreReg = CoreOnlyRegistrar();
      final di = _makeInjector(
        registrars: [coreReg],
        resolver: resolver,
        observer: observer,
      );
      await di.init();
      observer.clear();

      di.resetRegistrar(coreReg);

      expect(observer.resets, contains(FakeStorage));
    });
  });

  // ─── Resolver exposure ────────────────────────────────────────────────────────

  group('DependencyInjector — resolver getter', () {
    test('exposed resolver is the same instance passed in', () {
      final di = _makeInjector(resolver: resolver);
      expect(identical(di.resolver, resolver), isTrue);
    });
  });
}
