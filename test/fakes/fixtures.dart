import 'package:di_foundation/di_foundation.dart';

// ─── Fake service types ───────────────────────────────────────────────────────
// Plain classes used as DI tokens — no logic needed.

class FakeStorage {}

class FakeHttpClient {}

class FakeRepository {}

class FakeService {}

class FakeEagerService {}

class FakeViewModel {}

class FakeConfig {}

class FakeAsyncApiClient {
  final FakeConfig config;
  FakeAsyncApiClient(this.config);
}

// ─── Fake registrars ──────────────────────────────────────────────────────────

/// Registers one sync type per priority level.
class FullStackRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
        syncAction<FakeStorage>(DiPriority.core, FakeStorage.new),
        syncAction<FakeHttpClient>(DiPriority.network, FakeHttpClient.new),
        syncAction<FakeRepository>(DiPriority.repository, FakeRepository.new),
        syncAction<FakeService>(DiPriority.service, FakeService.new),
        syncAction<FakeViewModel>(DiPriority.presentation, FakeViewModel.new),
      ];
}

/// Registers only a core sync type.
class CoreOnlyRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
        syncAction<FakeStorage>(DiPriority.core, FakeStorage.new),
      ];
}

/// Registers an async type at service level.
class AsyncServiceRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
        asyncAction<FakeService>(DiPriority.service, () async {
          await Future<void>.delayed(Duration.zero);
          return FakeService();
        }),
      ];
}

/// Registrar whose async factory throws — used for error path tests.
class FailingRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
        asyncAction<FakeService>(
          DiPriority.service,
          () async => throw Exception('init failed'),
        ),
      ];
}

/// Registrar with both sync and async elements at core level.
class MixedCoreRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
        syncAction<FakeStorage>(DiPriority.core, FakeStorage.new),
        asyncAction<FakeHttpClient>(
            DiPriority.core, () async => FakeHttpClient()),
      ];
}

// ─── Multi-implementation registrar ──────────────────────────────────────────

/// Registers two implementations of the same type [FakeStorage] under
/// different instance names — the core scenario that requires composite keys.
class MultiImplRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
        syncAction<FakeStorage>(DiPriority.core, FakeStorage.new),
        syncAction<FakeStorage>(
          DiPriority.core,
          FakeStorage.new,
          instanceName: 'backup',
        ),
      ];
}

/// Registrar that registers an eager singleton using syncEagerAction.
class EagerRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
        syncEagerAction<FakeEagerService>(
          priority: DiPriority.core,
          instance: FakeEagerService(),
        ),
        syncEagerAction<FakeEagerService>(
          priority: DiPriority.core,
          instance: FakeEagerService(),
          instanceName: 'eagerBackup',
        ),
      ];
}

// ─── Multi-level dependency registrars ───────────────────────────────────────

class ConfigRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
        syncAction<FakeConfig>(DiPriority.core, FakeConfig.new),
      ];
}

class FailingAsyncApiClientRegistrar extends DiRegistrar {
  final DiResolver resolver;
  FailingAsyncApiClientRegistrar(this.resolver);

  @override
  List<DiAction> get elements => [
        asyncAction<FakeAsyncApiClient>(DiPriority.network, () async {
          // Resolve the dependency from the core layer
          final _ = resolver.get<FakeConfig>();
          // Simulate a failure during async initialization
          throw Exception('network error while initializing with config');
        }),
      ];
}
