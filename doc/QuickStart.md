# Quick Start Guide

This guide provides a comprehensive walkthrough for integrating **DI Foundation** into your application lifecycle, setting up isolated test scopes, and managing dynamic dependency teardowns.

## Core Architecture Concepts

Initialization behavior is orchestrated via two main pillars:

1. **`DiPriority`**: A strict 5-tier architecture layer graph (`core` ➔ `network` ➔ `repository` ➔ `service` ➔ `presentation`). Tiers with higher indexes can depend on lower tiers, but reverse dependencies are strictly prohibited to avoid circular references.
2. **`DiAction`**: A record-based type definition that encapsulates the executable registration logic, its execution priority level, and an asynchronous concurrency flag (`isAsync`). Sibling async actions within the same priority level are executed concurrently during execution.

## Step-by-Step Implementation

### Step 1: Implement your Service Locator Bridge

`DI Foundation` provides an abstract interface (`DiResolver`) so you can bind any locator backend. Here is an implementation example using `GetIt`:

```dart
import 'package:di_foundation/di_foundation.dart';
import 'package:get_it/get_it.dart';

class GetItResolver implements DiResolver {
  final GetIt _get = GetIt.instance;

  @override
  void registerSingleton<T extends Object>(T instance, {String? instanceName}) {
    _get.registerSingleton<T>(instance, instanceName: instanceName);
  }

  @override
  void registerLazySingleton<T extends Object>(
    T Function() factory, {
    String? instanceName,
  }) {
    _get.registerLazySingleton<T>(factory, instanceName: instanceName);
  }

  @override
  Future<void> registerSingletonAsync<T extends Object>(
    Future<T> Function() factory, {
    String? instanceName,
  }) async {
    _get.registerSingletonAsync<T>(factory, instanceName: instanceName);
  }

  @override
  T get<T extends Object>({String? instanceName}) =>
      _get<T>(instanceName: instanceName);

  @override
  Future<T> getAsync<T extends Object>({String? instanceName}) =>
      _get.getAsync<T>(instanceName: instanceName);

  @override
  bool isRegistered<T extends Object>({String? instanceName}) =>
      _get.isRegistered<T>(instanceName: instanceName);

  @override
  bool isRegisteredByType(Type type, {String? instanceName}) =>
      _get.isRegistered(type: type, instanceName: instanceName);

  @override
  void unregister<T extends Object>({String? instanceName}) =>
      _get.unregister<T>(instanceName: instanceName);

  @override
  void unregisterByType(Type type, {String? instanceName}) =>
      _get.unregister(type: type, instanceName: instanceName);

  @override
  void resetAll() => _get.reset();

  @override
  Future<void> allReady() => _get.allReady();

  @override
  Future<void> isReady<T extends Object>({String? instanceName}) =>
      _get.isReady<T>(instanceName: instanceName);
}

```

### Step 2: Defining Modular Registrars

Extend `DiRegistrar` to declare dependencies scoped cleanly into isolated domains:

```dart
import 'package:di_foundation/di_foundation.dart';
import 'package:my_app/interfaces/storage.dart';
import 'package:my_app/services/local_storage.dart';

class CoreRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
    // Synchronous allocation
    syncAction<IStorage>(DiPriority.core, () => LocalStorage()),

    // Asynchronous allocation executed concurrently during the network phase
    asyncAction<INetworkClient>(DiPriority.network, () async => await NetworkClient.init()),
  ];
}

```

#### Named Registrations (`instanceName`)

You can register multiple implementations of the same contract type by specifying a unique `instanceName`. For example, registering two implementations of a message service (dialog-based and snackbar-based):

```dart
class PresentationRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
    syncAction<IMessageService>(
      DiPriority.presentation,
      () => DialogMessageService(),
      instanceName: 'dialog',
    ),
    syncAction<IMessageService>(
      DiPriority.presentation,
      () => SnackbarMessageService(),
      instanceName: 'snackbar',
    ),
  ];
}
```

### Step 3: Global Bootstrapper Initialization

Configure your operational container inside your main execution loop before invoking `runApp`:

```dart
import 'package:flutter/material.dart';
import 'package:di_foundation/di_foundation.dart';
import 'package:my_app/infrastructure/get_it_resolver.dart';
import 'package:my_app/registrars/core_registrar.dart';

void main() async {
  // Ensure framework bindings are alive for async native operations
  WidgetsFlutterBinding.ensureInitialized();

  final env = InjectorEnvironment.production(
    stateManagement: AppProviders(), // Your abstract provider configuration
    resolver: GetItResolver(),       // The bridge implementation declared above
    registrars: [CoreRegistrar(), FeatureRegistrar()],
    observer: ConsoleObserver(),     // Optional telemetry logger
  );

  // Safely boots all actions in order: core -> network -> repository -> service -> presentation
  await env.di.init();

  runApp(env.di.inject(child: const MyApp()));
}

```

### Step 4: Resolving Instances

Once initialized, public contracts can be resolved globally from any layer:

```dart
// Resolving explicitly via the Global Environment instance
final storage = InjectorEnvironment.instance.di.resolver.get<IStorage>();

// Resolving named instances
final dialogService =
    InjectorEnvironment.instance.di.resolver.get<IMessageService>(instanceName: 'dialog');
final snackbarService =
    InjectorEnvironment.instance.di.resolver.get<IMessageService>(instanceName: 'snackbar');

```

## Dynamic Lifecycle Management (Reset & Reinitialization)

One of the defining strengths of **DI Foundation** is its ability to perform granular teardowns. This is critical for scenario operations such as a **User Logout**, where account-sensitive data or presentation states must be destroyed without restarting the global runtime application process.

```dart
// Resets and unregisters all dependencies linked to a specific phase
InjectorEnvironment.instance.di.resetByPriority(DiPriority.presentation);

// Alternatively, completely tear down and sequentially reboot a precise tier at runtime
await InjectorEnvironment.instance.di.reinitializeByPriority(DiPriority.presentation);

```

> [!IMPORTANT]
> When resetting a lower architectural tier (e.g., `network`), ensure higher levels dependent on it (e.g., `repository`, `presentation`) are safely tracked and structurally prepared for state invalidation to avoid broken dependency references.

## Isolated Testing Scopes

To ensure tests run in isolation and avoid state contamination across your test suites, leverage the `InjectorEnvironment.test` factory configuration within your testing lifecycle setups:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:di_foundation/di_foundation.dart';

void main() {
  setUp(() {
    // Instantiates an isolated context completely independent from production
    InjectorEnvironment.test(
      stateManagement: FakeProviders(),
      resolver: FakeResolver(),
      registrars: [FakeRegistrar()],
    );
  });

  tearDown(() {
    // Wipes the entire container registration tree cleanly after each spec
    InjectorEnvironment.reset();
  });

  test('Should resolve data from fake storage contract safely', () {
    final storage = InjectorEnvironment.instance.di.resolver.get<IStorage>();
    expect(storage.isMocked, true);
  });
}

```
