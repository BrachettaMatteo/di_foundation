import 'package:di_foundation/di_foundation.dart';
import 'package:test/test.dart';
import '../fakes/fake_observer.dart';
import '../fakes/fake_resolver.dart';
import '../fakes/fixtures.dart';

void main() {
  late FakeResolver resolver;
  late FakeObserver observer;

  setUp(() {
    resolver = FakeResolver();
    observer = FakeObserver();
  });

  group('DiRegistrar — sync registration', () {
    test('registers a lazy singleton at the correct priority', () {
      final registrar = CoreOnlyRegistrar();
      registrar.register(DiPriority.core, resolver);

      expect(resolver.isRegisteredByType(FakeStorage), isTrue);
    });

    test('does not register types for a different priority', () {
      final registrar = CoreOnlyRegistrar();
      registrar.register(DiPriority.network, resolver); // wrong phase

      expect(resolver.isRegisteredByType(FakeStorage), isFalse);
    });

    test('registers all types when called for each priority', () {
      final registrar = FullStackRegistrar();
      for (final p in DiPriority.values) {
        registrar.register(p, resolver);
      }

      expect(resolver.isRegisteredByType(FakeStorage), isTrue);
      expect(resolver.isRegisteredByType(FakeHttpClient), isTrue);
      expect(resolver.isRegisteredByType(FakeRepository), isTrue);
      expect(resolver.isRegisteredByType(FakeService), isTrue);
      expect(resolver.isRegisteredByType(FakeViewModel), isTrue);
    });

    test('notifies observer on each sync registration', () {
      final registrar = CoreOnlyRegistrar();
      registrar.register(DiPriority.core, resolver, observer: observer);

      expect(observer.registrations, hasLength(1));
      expect(observer.registrations.first.$1, FakeStorage);
      expect(observer.registrations.first.$2, DiPriority.core);
      expect(observer.registrations.first.$3, isFalse); // isAsync = false
    });

    test('works silently without observer', () {
      final registrar = CoreOnlyRegistrar();
      expect(
        () => registrar.register(DiPriority.core, resolver),
        returnsNormally,
      );
    });
  });

  group('DiRegistrar — sync eager registration', () {
    test('registers an eager singleton at the correct priority', () {
      final registrar = EagerRegistrar();
      registrar.register(DiPriority.core, resolver);

      expect(resolver.isRegisteredByType(FakeEagerService), isTrue);
      expect(
        resolver.isRegisteredByType(
          FakeEagerService,
          instanceName: 'eagerBackup',
        ),
        isTrue,
      );
    });

    test('notifies observer on eager sync registration', () {
      final registrar = EagerRegistrar();
      registrar.register(DiPriority.core, resolver, observer: observer);

      expect(observer.registrations, hasLength(2));
      expect(observer.registrations.first.$1, FakeEagerService);
      expect(observer.registrations.first.$2, DiPriority.core);
      expect(observer.registrations.first.$3, isFalse);
    });
  });

  group('DiRegistrar — async registration', () {
    test('registers an async singleton at the correct priority', () async {
      final registrar = AsyncServiceRegistrar();
      await registrar.registerAsync(DiPriority.service, resolver);
      await resolver.allReady();

      expect(resolver.isRegisteredByType(FakeService), isTrue);
    });

    test('does not register async types for a different priority', () async {
      final registrar = AsyncServiceRegistrar();
      await registrar.registerAsync(DiPriority.core, resolver); // wrong phase

      expect(resolver.isRegisteredByType(FakeService), isFalse);
    });

    test('notifies observer on async registration with isAsync=true', () async {
      final registrar = AsyncServiceRegistrar();
      await registrar.registerAsync(
        DiPriority.service,
        resolver,
        observer: observer,
      );
      await resolver.allReady();

      expect(observer.registrations, hasLength(1));
      expect(observer.registrations.first.$3, isTrue); // isAsync = true
    });
  });

  group('DiRegistrar — reset', () {
    test('unregisters all owned types on reset', () {
      final registrar = CoreOnlyRegistrar();
      registrar.register(DiPriority.core, resolver);

      expect(resolver.isRegisteredByType(FakeStorage), isTrue);

      registrar.reset(resolver);

      expect(resolver.isRegisteredByType(FakeStorage), isFalse);
    });

    test('reset does not affect types owned by other registrars', () {
      final registrarA = CoreOnlyRegistrar();
      final registrarB = FullStackRegistrar();

      registrarA.register(DiPriority.core, resolver);
      registrarB.register(DiPriority.network, resolver);

      registrarA.reset(resolver); // only wipes FakeStorage

      expect(resolver.isRegisteredByType(FakeStorage), isFalse);
      expect(resolver.isRegisteredByType(FakeHttpClient), isTrue);
    });

    test('reset after reset is idempotent — no error on double reset', () {
      final registrar = CoreOnlyRegistrar();
      registrar.register(DiPriority.core, resolver);

      registrar.reset(resolver);
      expect(() => registrar.reset(resolver), returnsNormally);
    });

    test('notifies observer for each removed type', () {
      final registrar = CoreOnlyRegistrar();
      registrar.register(DiPriority.core, resolver);
      registrar.reset(resolver, observer: observer);

      expect(observer.resets, contains(FakeStorage));
    });

    test('does not notify observer for types not registered', () {
      final registrar = CoreOnlyRegistrar();
      // never called register — _ownedTypes is empty
      registrar.reset(resolver, observer: observer);

      expect(observer.resets, isEmpty);
    });
  });

  group('DiRegistrar — mixed sync + async', () {
    test('sync and async types are both tracked and removable', () async {
      final registrar = MixedCoreRegistrar();
      registrar.register(DiPriority.core, resolver);
      await registrar.registerAsync(DiPriority.core, resolver);
      await resolver.allReady();

      expect(resolver.isRegisteredByType(FakeStorage), isTrue);
      expect(resolver.isRegisteredByType(FakeHttpClient), isTrue);

      registrar.reset(resolver);

      expect(resolver.isRegisteredByType(FakeStorage), isFalse);
      expect(resolver.isRegisteredByType(FakeHttpClient), isFalse);
    });
  });

  group('DiRegistrar — reset filtrato per priority', () {
    test('reset con priority rimuove solo i tipi di quel layer', () {
      final registrar = FullStackRegistrar();
      for (final p in DiPriority.values) {
        registrar.register(p, resolver);
      }

      registrar.reset(resolver, priority: DiPriority.core);

      expect(resolver.isRegisteredByType(FakeStorage), isFalse);
      expect(resolver.isRegisteredByType(FakeHttpClient), isTrue);
      expect(resolver.isRegisteredByType(FakeService), isTrue);
    });

    test('reset con priority non tocca i layer superiori', () {
      final registrar = FullStackRegistrar();
      for (final p in DiPriority.values) {
        registrar.register(p, resolver);
      }

      registrar.reset(resolver, priority: DiPriority.network);

      expect(resolver.isRegisteredByType(FakeStorage), isTrue); // core intatto
      expect(
        resolver.isRegisteredByType(FakeHttpClient),
        isFalse,
      ); // network rimosso
      expect(
        resolver.isRegisteredByType(FakeRepository),
        isTrue,
      ); // repo intatto
    });

    test('reset senza priority rimuove tutti i tipi (full reset)', () {
      final registrar = FullStackRegistrar();
      for (final p in DiPriority.values) {
        registrar.register(p, resolver);
      }

      registrar.reset(resolver);

      for (final type in [
        FakeStorage,
        FakeHttpClient,
        FakeRepository,
        FakeService,
        FakeViewModel,
      ]) {
        expect(resolver.isRegisteredByType(type), isFalse);
      }
    });
  });

  group('DiRegistrar — registrazioni multiple dello stesso tipo', () {
    test('due implementazioni con instanceName diverso coesistono', () {
      final registrar = MultiImplRegistrar();
      registrar.register(DiPriority.core, resolver);

      expect(resolver.isRegisteredByType(FakeStorage), isTrue);
      expect(
        resolver.isRegisteredByType(FakeStorage, instanceName: 'backup'),
        isTrue,
      );
    });

    test('reset rimuove entrambe le registrazioni', () {
      final registrar = MultiImplRegistrar();
      registrar.register(DiPriority.core, resolver);
      registrar.reset(resolver);

      expect(resolver.isRegisteredByType(FakeStorage), isFalse);
      expect(
        resolver.isRegisteredByType(FakeStorage, instanceName: 'backup'),
        isFalse,
      );
    });

    test(
      'reset filtrato per priority rimuove entrambe le registrazioni del layer',
      () {
        final registrar = MultiImplRegistrar();
        registrar.register(DiPriority.core, resolver);
        registrar.reset(resolver, priority: DiPriority.core);

        expect(resolver.isRegisteredByType(FakeStorage), isFalse);
        expect(
          resolver.isRegisteredByType(FakeStorage, instanceName: 'backup'),
          isFalse,
        );
      },
    );

    test(
      'le due istanze sono indipendenti — get con nome diverso restituisce oggetti diversi',
      () {
        final registrar = MultiImplRegistrar();
        registrar.register(DiPriority.core, resolver);

        final primary = resolver.get<FakeStorage>();
        final backup = resolver.get<FakeStorage>(instanceName: 'backup');

        expect(identical(primary, backup), isFalse);
      },
    );
  });

  group('DiRegistrar — toString', () {
    test('prints empty owned map initially', () {
      final registrar = MultiImplRegistrar();
      expect(registrar.toString(), 'DiRegistrar(owned: {})');
    });

    test('prints owned keys with types and instance names', () {
      final registrar = MultiImplRegistrar();
      registrar.register(DiPriority.core, resolver);

      final str = registrar.toString();
      expect(str, contains('FakeStorage: DiPriority.core'));
      expect(str, contains('FakeStorage(backup): DiPriority.core'));
    });
  });
}
