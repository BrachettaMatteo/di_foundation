import 'package:di_foundation/di_foundation.dart';
import 'package:test/test.dart';
import '../fakes/fake_observer.dart';
import '../fakes/fake_resolver.dart';
import '../fakes/fixtures.dart';

void main() {
  // ─── FakeResolver unit tests ──────────────────────────────────────────────
  // These verify the test helper itself is reliable before trusting it
  // in higher-level tests.

  group('FakeResolver', () {
    late FakeResolver resolver;

    setUp(() => resolver = FakeResolver());

    test('registerSingleton stores and retrieves instance', () {
      final storage = FakeStorage();
      resolver.registerSingleton<FakeStorage>(storage);
      expect(resolver.get<FakeStorage>(), same(storage));
    });

    test('registerLazySingleton creates instance on first get', () {
      var callCount = 0;
      resolver.registerLazySingleton<FakeStorage>(() {
        callCount++;
        return FakeStorage();
      });

      expect(callCount, 0);
      resolver.get<FakeStorage>();
      expect(callCount, 1);
      resolver.get<FakeStorage>(); // second call — still 1
      expect(callCount, 1);
    });

    test('registerSingletonAsync resolves after allReady()', () async {
      await resolver.registerSingletonAsync<FakeService>(
        () async => FakeService(),
      );
      await resolver.allReady();

      expect(resolver.isRegisteredByType(FakeService), isTrue);
      expect(resolver.get<FakeService>(), isA<FakeService>());
    });

    test('get throws StateError for unregistered type', () {
      expect(() => resolver.get<FakeStorage>(), throwsA(isA<StateError>()));
    });

    test('isRegisteredByType returns false after unregisterByType', () {
      resolver.registerSingleton<FakeStorage>(FakeStorage());
      resolver.unregisterByType(FakeStorage);
      expect(resolver.isRegisteredByType(FakeStorage), isFalse);
    });

    test('resetAll clears all registrations', () async {
      resolver.registerSingleton<FakeStorage>(FakeStorage());
      resolver.registerLazySingleton<FakeHttpClient>(FakeHttpClient.new);
      await resolver.resetAll();
      expect(resolver.registeredCount, 0);
    });

    test('isReady resolves a specific async singleton', () async {
      await resolver.registerSingletonAsync<FakeService>(
        () async => FakeService(),
      );
      await resolver.isReady<FakeService>();
      expect(resolver.get<FakeService>(), isA<FakeService>());
    });
  });

  // ─── FakeObserver unit tests ──────────────────────────────────────────────

  group('FakeObserver', () {
    late FakeObserver observer;

    setUp(() => observer = FakeObserver());

    test('records phaseStart events in order', () {
      observer.onPhaseStart(DiPriority.core);
      observer.onPhaseStart(DiPriority.network);

      expect(observer.phaseStarts, [DiPriority.core, DiPriority.network]);
    });

    test('records phaseComplete with elapsed duration', () {
      final elapsed = const Duration(milliseconds: 42);
      observer.onPhaseComplete(DiPriority.core, elapsed);

      expect(observer.phaseCompletes.first.$1, DiPriority.core);
      expect(observer.phaseCompletes.first.$2, elapsed);
    });

    test('records onRegister with correct isAsync flag', () {
      observer.onRegister(FakeStorage, DiPriority.core, isAsync: false);
      observer.onRegister(FakeService, DiPriority.service, isAsync: true);

      expect(observer.registrations[0].$3, isFalse);
      expect(observer.registrations[1].$3, isTrue);
    });

    test('records onReset correctly', () {
      observer.onReset(FakeStorage);
      expect(observer.resets, [FakeStorage]);
    });

    test('records onError with priority context', () {
      final error = Exception('boom');
      observer.onError(error, StackTrace.empty, DiPriority.network);

      expect(observer.errors.first.$1, error);
      expect(observer.errors.first.$2, DiPriority.network);
    });

    test('clear() wipes all recorded data', () {
      observer.onPhaseStart(DiPriority.core);
      observer.onReset(FakeStorage);
      observer.clear();

      expect(observer.log, isEmpty);
      expect(observer.phaseStarts, isEmpty);
      expect(observer.resets, isEmpty);
    });

    test('log entries follow insertion order', () {
      observer.onPhaseStart(DiPriority.core);
      observer.onRegister(FakeStorage, DiPriority.core, isAsync: false);
      observer.onPhaseComplete(DiPriority.core, Duration.zero);

      expect(observer.log, [
        'phase_start:core',
        'register:FakeStorage@core(sync)',
        'phase_complete:core',
      ]);
    });
  });

  // ─── DiPriority contract ──────────────────────────────────────────────────

  group('DiPriority', () {
    test('values are ordered from core to presentation', () {
      expect(DiPriority.values, [
        DiPriority.core,
        DiPriority.network,
        DiPriority.repository,
        DiPriority.service,
        DiPriority.presentation,
      ]);
    });

    test('each priority has a unique index', () {
      final indices = DiPriority.values.map((p) => p.index).toSet();
      expect(indices.length, DiPriority.values.length);
    });

    test('higher priority has strictly greater index than lower', () {
      expect(DiPriority.network.index, greaterThan(DiPriority.core.index));
      expect(
        DiPriority.presentation.index,
        greaterThan(DiPriority.service.index),
      );
    });
  });
}
