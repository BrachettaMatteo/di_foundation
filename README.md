<h1 align="center">
  DI Foundation
</h1>
<p align="center">
    <img src="https://img.shields.io/badge/Version-0.0.1-orange?style=flat" alt="orange badge illustrated current version 0.0.1 of project"/> 
    <a href="./LICENSE.md">
    <img src="https://img.shields.io/badge/License-MIT-orange" alt="orange badge illustrated current MIT license"/>
    </a>
    <img src="https://img.shields.io/badge/Dart-%203.9.2%20-blue?style=flat" alt="blue badge illustrated current Dart version 3.9.2  for this project"/>
</p>

<p align="center">
  A robust, scalable, and orchestrated Dependency Injection architecture for Dart and Flutter.
</p>

**DI Foundation** provides a core ecosystem and interfaces to manage dependency registration, resolution, and lifecycle, ensuring secure and sequential initialization through priorities and segregated modules.

## Key Features

* **Phase-Based Initialization (Priorities):** Manages synchronous and asynchronous registration based on defined priority levels (`DiPriority`), ensuring that foundational layers are ready before dependent ones.
* **Independent Registrars (`DiRegistrar`):** Organizes dependencies into cohesive, declarative modules. It allows tracking of registered instances to selectively tear them down.
* **Granular Reset:** Supports tearing down and resetting individual priorities (e.g., clearing user session data upon logout) without affecting core services.
* **Isolated Environments (`AppEnvironment`):** Provides distinct configurations for production (`AppEnvironment.production`) and testing (`AppEnvironment.test`), preventing state contamination.
* **Telemetry and Observability:** Enables the use of a `DiObserver` to monitor boot times across different DI phases, component registration, and log initialization errors.
* **Provider Integration (`DiProviders`):** Offers an abstraction layer to smoothly wrap the application in the required state managers (e.g., Provider, BlocProvider).

## Getting Started

### 1. Defining Registrars

Create your modules by extending `DiRegistrar` and declaring your dependencies:

```dart
class CoreRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
    syncAction<IStorage>(DiPriority.core, () => LocalStorage()),
    asyncAction<INetworkClient>(DiPriority.core, () async => await NetworkClient.init()),
  ];
}

```

### 2. Environment Configuration

In your `main.dart`, configure and initialize the environment before calling `runApp`:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final env = AppEnvironment.production(
    stateManagement: AppProviders(), // Define state providers
    resolver: GetItResolver(),       // Your resolver implementation (e.g., using GetIt)
    registrars: [CoreRegistrar(), FeatureRegistrar()],
    observer: ConsoleObserver(),     // Optional, useful for debugging
  );

  // Initialize all dependencies in order of priority
  await env.di.init();
  
  runApp(env.di.inject(child: const MyApp()));
}

```

### 3. Usage in Testing

For testing purposes, utilize the dedicated environment to isolate the context and easily clean it up using `tearDown`:

```dart
setUp(() {
  AppEnvironment.test(
    stateManagement: FakeProviders(),
    resolver: FakeResolver(),
    registrars: [FakeRegistrar()],
  );
});

tearDown(AppEnvironment.reset);

```

## Dynamic Lifecycle Management (Reset)

One of the core strengths of this package is granular teardown. This is particularly useful for user logout scenarios, allowing you to remove account-related dependencies without restarting the entire application lifecycle:

```dart
// Resets and unregisters all dependencies related to a specific priority (e.g., session)
AppEnvironment.instance.di.resetByPriority(DiPriority.session);

// Alternatively, destroy and reinitialize a specific priority at runtime
await AppEnvironment.instance.di.reinitializeByPriority(DiPriority.session);

```

## Contributing

Feel free to open issues or submit pull requests to contribute to the project.
