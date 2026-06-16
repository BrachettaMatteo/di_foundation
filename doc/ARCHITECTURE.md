# ARCHITECTURE.md — DI Foundation

> This document provides a comprehensive architectural overview of **di_foundation**.
> It is designed to allow AI assistants and developers to fully understand the project's
> structure, design decisions, public API, and internal mechanics from a single file.

## Project Identity | Field | Value |
|-------|-------|
| **Name** | `di_foundation` |
| **Version** | `0.1.5` |
| **SDK** | Dart `^3.9.2` |
| **License** | MIT |
| **Status** | Experimental |
| **Dependencies** | **Zero** runtime dependencies |
| **Dev Dependencies** | `test`, `lints`, `coverage`, `commitlint_cli` |
| **Repository** | [github.com/BrachettaMatteo/di_foundation](https://github.com/BrachettaMatteo/di_foundation) |

### What it is

**DI Foundation** is a **framework-agnostic dependency injection orchestrator** for Dart and Flutter.
It is NOT a Service Locator itself — it **governs** any underlying Service Locator (e.g., `get_it`)
through an abstraction layer (`DiResolver`), enforcing a strict 5-phase startup order and modular
dependency organization.

### Core Philosophy **Single Source of Truth** — Every dependency is declared in segregated `DiRegistrar` modules.
2. **Zero Vendor Lock-in** — Feature code never imports `get_it` or any third-party DI library. Swap the `DiResolver` adapter and the entire codebase stays intact.
3. **Rigid Layered Architecture** — Dependencies flow strictly `core → network → repository → service → presentation`.
4. **Selective Lifecycle** — Reset/reinitialize entire layers or individual modules at runtime (e.g., logout).
5. **Observability** — Full boot telemetry via pluggable `DiObserver`.

## Directory Structure 
```
di_foundation/
├── lib/
│   ├── di_foundation.dart              # Barrel file — public API exports
│   └── src/
│       ├── defaults/
│       │   └── console_observer.dart   # Default DiObserver: prints to console
│       ├── domain/
│       │   ├── action_type.dart        # DiAction typedef (record type)
│       │   ├── observer.dart           # DiObserver interface
│       │   ├── priority.dart           # DiPriority enum (5 levels)
│       │   ├── provider.dart           # DiProvider<T> interface
│       │   ├── registrar.dart          # DiRegistrar abstract class
│       │   └── resolver.dart           # DiResolver interface
│       ├── dependency_injector.dart    # DependencyInjector<P> — orchestration engine
│       └── injector_environment.dart   # InjectorEnvironment<P> — singleton environment
├── test/
│   ├── dependency_injector_test.dart   # Unit tests for DependencyInjector
│   ├── injector_environment_test.dart  # Unit tests for InjectorEnvironment
│   ├── domain/
│   │   ├── registrar_test.dart         # Unit tests for DiRegistrar
│   │   └── resolver_test.dart          # Unit tests for DiResolver contract
│   └── fakes/
│       ├── fake_observer.dart          # Test spy implementing DiObserver
│       ├── fake_resolver.dart          # In-memory DiResolver for testing
│       └── fixtures.dart               # Fake types and registrar configurations
├── doc/
│   └── QuickStart.md                   # Step-by-step integration guide
├── example/
│   └── plan.md                         # Example projects plan (not yet implemented)
├── pubspec.yaml
├── analysis_options.yaml
├── CHANGELOG.md
├── CONTRIBUTING.md
├── README.md
└── Makefile                            # Dev automation (test, coverage, lint)
```

## API Reference All core components are exported through the main barrel file.

### `DiPriority` (enum) 
Defines the strict 5-phase sequential boot pipeline.

* **Invariants:** Higher tiers may depend on lower tiers; reverse or cross-layer dependencies strictly fail static analysis or runtime injection.
* **Values:** `core` → `network` → `repository` → `service` → `presentation`.

### `DiAction` (typedef — record type) - A single registration action. Produced by `DiRegistrar`'s builder methods.

```dart
typedef DiAction = ({
  Future<void> Function(DiResolver resolver, {DiObserver? observer}) action,
  DiPriority priority,
  bool isAsync,
});

```

### `DiResolver` (abstract interface) - The **Service Locator abstraction**. Concrete implementations wrap third-party DI libraries.

| Method | Description |
| --- | --- |
| `registerSingleton<T>(T instance, {String? instanceName})` | Eager singleton (pre-instantiated) |
| `registerLazySingleton<T>(T Function() factory, {String? instanceName})` | Lazy singleton (created on first `get()`) |
| `registerSingletonAsync<T>(Future<T> Function() factory, {String? instanceName})` | Async singleton (I/O init) |
| `get<T>({String? instanceName})` | Sync resolution (throws `StateError` if not found) |
| `getAsync<T>({String? instanceName})` | Async resolution (awaits readiness) |
| `isRegistered<T>({String? instanceName})` | Check by static type |
| `isRegisteredByType(Type, {String? instanceName})` | Check by runtime `Type` |
| `unregister<T>({String? instanceName})` | Remove by static type |
| `unregisterByType(Type, {String? instanceName})` | Remove by runtime `Type` |
| `resetAll()` | Clear entire container |
| `allReady()` | Await all async singletons |
| `isReady<T>({String? instanceName})` | Await a specific async singleton |

**Key design:** supports **named instances** (`instanceName`) for multiple registrations of the same type.

### `DiRegistrar` (abstract class) 
The **modular registration unit**. Each concrete registrar declares a cohesive group of dependencies.

#### Must override:

```dart
List<DiAction> get elements;

```

#### Builder methods (provided by base class):

| Method | Registration Type | `isAsync` |
| --- | --- | --- |
| `syncAction<T>(DiPriority, T Function() factory, {String? instanceName})` | `registerLazySingleton` | `false` |
| `syncEagerAction<T>({required DiPriority priority, required T instance, String? instanceName})` | `registerSingleton` | `false` |
| `asyncAction<T>(DiPriority, Future<T> Function() factory, {String? instanceName})` | `registerSingletonAsync` | `true` |

#### Internal mechanics:

* **Ownership tracking:** Every registration creates a `_DiOwnerKey(Type, instanceName?)` stored in `_owned` map.
* **`reset(resolver, {priority?})`:** Unregisters owned types. If `priority` is specified, only that layer is removed.
* Named instances are tracked independently — two `IStorage` under different names coexist and reset independently.

#### Example:

```dart
class CoreRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
    syncAction<IStorage>(DiPriority.core, () => LocalStorage()),
    syncAction<IStorage>(DiPriority.core, () => SecureStorage(), instanceName: 'secure'),
    asyncAction<INetworkClient>(DiPriority.network, () async => await NetworkClient.init()),
  ];
}
```

### `DiObserver` (abstract interface) - Lifecycle telemetry hooks. Fully optional.

| Callback | When |
| --- | --- |
| `onPhaseStart(DiPriority)` | Before sync registrations begin for a phase |
| `onPhaseComplete(DiPriority, Duration)` | After both sync + async registrations complete |
| `onRegister(Type, DiPriority, {required bool isAsync})` | Each successful registration |
| `onReset(Type)` | Each unregistration during reset |
| `onError(Object, StackTrace, DiPriority)` | Unhandled error in a phase |

### `ConsoleObserver` (default implementation) - A ready-to-use `DiObserver` that prints formatted telemetry to stdout:

```
[DI] ▶ core
[DI]   + IStorage
[DI]   + INetworkClient
[DI] ✓ core — 12ms
```

### `DiProvider<T>` (abstract interface) - Wraps the widget tree with state management providers. Generic over the provider type `T`.

```dart
abstract interface class DiProvider<T extends Object> {
  List<T> providers();                    // List of state providers to mount
  R wrap<R>({required R child});          // Wrap a widget tree with providers
}
```

**Usage context:** In Flutter, `T` could be `BlocProvider`, `ChangeNotifierProvider`, etc.
In pure Dart, a no-op implementation returns the child as-is.

### `DependencyInjector<P>` (class) - The **central orchestration engine**. Coordinates phased boot, resolution, reset, and re-init.

#### Constructor:

```dart
DependencyInjector({ 
  required DiResolver resolver,
  DiProvider<P>? provider,
  List<DiRegistrar>? registrars,
  DiObserver? observer,
})
```

#### Key methods:

| Method | Description |
| --- | --- |
| `Future<void> init()` | Sequential boot across all 5 `DiPriority` phases |
| `DiResolver get resolver` | Exposes the underlying resolver for manual resolution |
| `R inject<R>({required R child})` | Wraps child with `DiProvider.wrap()` |
| `void resetByPriority(DiPriority)` | Teardown all registrations at a specific priority |
| `Future<void> reinitializeByPriority(DiPriority)` | Reset + re-register a priority layer |
| `void resetRegistrar(DiRegistrar)` | Full reset of a single registrar (all its priorities) |

#### `init()` boot sequence per phase: ```

for each DiPriority:

1. observer.onPhaseStart(priority)
2. registrar.register(priority, resolver)     ← sync registrations
3. await resolver.allReady()                   ← sync barrier
4. await registrar.registerAsync(priority, ...) ← async registrations (parallel)
5. await resolver.allReady()                   ← async barrier
6. observer.onPhaseComplete(priority, elapsed)

```

Errors are caught, forwarded to `observer.onError()`, then rethrown.

### `InjectorEnvironment<P>` (final class — singleton) A controlled singleton wrapper around `DependencyInjector`. Provides two named constructors for different runtime contexts.

#### Factories:

| Factory | Purpose |
|---------|---------|
| `InjectorEnvironment.production(...)` | Production/dev runtime. Accepts `onPreInit` callback (e.g., `WidgetsFlutterBinding.ensureInitialized`). |
| `InjectorEnvironment.test(...)` | Test runtime. Skips pre-init hooks. |

#### Shared parameters:

```dart
{ 
  required List<DiRegistrar> registrars,
  DiResolver resolver,
  DiProvider<P>? provider,
  DiObserver? observer,
  DependencyInjector<P>? customDi,  // Override with custom injector
}

```

#### Global access:

```dart
InjectorEnvironment.instance       // Throws StateError if not initialized
InjectorEnvironment.instance.di    // The DependencyInjector instance
InjectorEnvironment.reset()        // Nullify singleton (required in test tearDown)

```

## Architecture Diagrams ### Dependency Flow (Boot Order)

```mermaid
graph LR
    A["core"] --> B["network"]
    B --> C["repository"]
    C --> D["service"]
    D --> E["presentation"]
    
    style A fill:#4CAF50,color:#fff
    style B fill:#2196F3,color:#fff
    style C fill:#FF9800,color:#fff
    style D fill:#9C27B0,color:#fff
    style E fill:#F44336,color:#fff

```

### Class Relationships

```mermaid
classDiagram
    direction TB

    class InjectorEnvironment~P~ {
        -static _instance
        +static instance
        +DependencyInjector~P~ di
        +production() InjectorEnvironment
        +test() InjectorEnvironment
        +static reset()
    }

    class DependencyInjector~P~ {
        -DiProvider~P~ _DiProvider
        -List~DiRegistrar~ _registrars
        -DiResolver _resolver
        -DiObserver? _observer
        +init() Future~void~
        +inject~R~(child) R
        +resolver DiResolver
        +resetByPriority(DiPriority)
        +reinitializeByPriority(DiPriority)
        +resetRegistrar(DiRegistrar)
    }

    class DiResolver {
        <<interface>>
        +registerSingleton~T~()
        +registerLazySingleton~T~()
        +registerSingletonAsync~T~()
        +get~T~() T
        +getAsync~T~() Future~T~
        +isRegistered~T~() bool
        +unregister~T~()
        +resetAll()
        +allReady() Future~void~
    }

    class DiRegistrar {
        <<abstract>>
        +elements List~DiAction~
        -_owned Map
        +register(priority, resolver)
        +registerAsync(priority, resolver)
        +reset(resolver, priority?)
        #syncAction~T~() DiAction
        #syncEagerAction~T~() DiAction
        #asyncAction~T~() DiAction
    }

    class DiProvider~T~ {
        <<interface>>
        +providers() List~T~
        +wrap~R~(child) R
    }

    class DiObserver {
        <<interface>>
        +onPhaseStart(DiPriority)
        +onPhaseComplete(DiPriority, Duration)
        +onRegister(Type, DiPriority, bool)
        +onReset(Type)
        +onError(Object, StackTrace, DiPriority)
    }

    class DiPriority {
        <<enum>>
        core
        network
        repository
        service
        presentation
    }

    InjectorEnvironment --> DependencyInjector : owns
    DependencyInjector --> DiResolver : uses
    DependencyInjector --> DiRegistrar : orchestrates
    DependencyInjector --> DiProvider : wraps UI
    DependencyInjector --> DiObserver : notifies
    DiRegistrar --> DiPriority : categorizes actions
    DiRegistrar --> DiResolver : registers into

```

### Boot Sequence

```mermaid
sequenceDiagram
    participant main
    participant Env as InjectorEnvironment
    participant DI as DependencyInjector
    participant Obs as DiObserver
    participant Reg as DiRegistrar[]
    participant Res as DiResolver

    main->>Env: .production(provider, resolver, registrars, observer)
    Env->>Env: onPreInit?.call()
    Env->>DI: new DependencyInjector(...)
    main->>DI: await init()

    loop for each DiPriority
        DI->>Obs: onPhaseStart(priority)
        loop for each registrar
            DI->>Reg: register(priority, resolver)
            Reg->>Res: registerLazySingleton / registerSingleton
            Reg->>Obs: onRegister(Type, priority)
        end
        DI->>Res: await allReady()
        DI->>Reg: await registerAsync(priority, resolver)
        Reg->>Res: registerSingletonAsync
        DI->>Res: await allReady()
        DI->>Obs: onPhaseComplete(priority, elapsed)
    end

    main->>DI: inject(child: MyApp())
    DI->>DI: _DiProvider.wrap(child: MyApp())

```

## Key Design Patterns ### Ownership Tracking (`_DiOwnerKey`)

Each `DiRegistrar` tracks its own registrations with a `_DiOwnerKey(Type, instanceName?)` composite key mapped to `DiPriority`. This enables:

* **Granular reset:** `resetByPriority()` only removes types owned at that priority.
* **Module isolation:** `resetRegistrar()` clears only that registrar's types.
* **Named instance support:** Two registrations of `IStorage` with different names are independent.

### Record Types for Actions

`DiAction` is a Dart 3 record type, not a class. This keeps it lightweight and immutable:

```dart
typedef DiAction = ({
  Future<void> Function(DiResolver, {DiObserver?}) action,
  DiPriority priority,
  bool isAsync,
});

```

### No Runtime Dependencies

The package has **zero runtime dependencies**. This is intentional:

* `DiResolver` is an interface — the consumer brings their own `get_it` adapter.
* `DiProvider` is generic — the consumer brings their own `provider` / `flutter_bloc` wrapper.
* Only `test`, `lints`, `coverage`, and `commitlint_cli` are dev dependencies.

## Test Architecture
### Test Fakes
| Fake | File | Purpose |
| --- | --- | --- |
| `FakeResolver` | [`test/fakes/fake_resolver.dart`](https://www.google.com/search?q=test/fakes/fake_resolver.dart) | In-memory `DiResolver` using `Map<_Key, Object>` — no third-party deps |
| `FakeObserver` | [`test/fakes/fake_observer.dart`](https://www.google.com/search?q=test/fakes/fake_observer.dart) | Test spy recording all lifecycle events in ordered lists |
| Fixtures | [`test/fakes/fixtures.dart`](https://www.google.com/search?q=test/fakes/fixtures.dart) | Fake types (`FakeStorage`, `FakeService`, etc.) and preconfigured registrars |

### Fixture Registrars

| Registrar | What it tests |
| --- | --- |
| `FullStackRegistrar` | One sync type per priority (all 5 levels) |
| `CoreOnlyRegistrar` | Single-layer registration |
| `AsyncServiceRegistrar` | Async factory at service level |
| `FailingRegistrar` | Async factory that throws — error propagation path |
| `MixedCoreRegistrar` | Sync + async at the same priority |
| `MultiImplRegistrar` | Two `FakeStorage` with different `instanceName` — named instances |
| `EagerRegistrar` | `syncEagerAction` with named instances |
| `ConfigRegistrar` | Core config for cross-layer dependency tests |
| `FailingAsyncApiClientRegistrar` | Fails at network while depending on core — multi-level error test |

### Test Files

| File | Coverage Target |
| --- | --- |
| [`test/dependency_injector_test.dart`](https://www.google.com/search?q=test/dependency_injector_test.dart) | `init()`, observer events, `resetByPriority()`, `reinitializeByPriority()`, `resetRegistrar()`, resolver exposure |
| [`test/injector_environment_test.dart`](https://www.google.com/search?q=test/injector_environment_test.dart) | Singleton lifecycle, production/test factories, `reset()`, `StateError` on uninitialized access |
| [`test/domain/registrar_test.dart`](https://www.google.com/search?q=test/domain/registrar_test.dart) | Action builders, ownership tracking, partial reset, named instances |
| [`test/domain/resolver_test.dart`](https://www.google.com/search?q=test/domain/resolver_test.dart) | `FakeResolver` contract compliance — all `DiResolver` methods |

### EmptyProviders Pattern For pure Dart applications (non-Flutter) or testing environments where there is no widget tree to wrap, use the `EmptyProviders` implementation. This pattern simply passes through the child unchanged and returns an empty list of dependencies.

```dart
import '../../di_foundation.dart';

/// A no-op implementation of [DiProvider] for pure Dart applications.
/// Since there is no widget tree to wrap, this simply passes through
/// the child unchanged.
class EmptyProviders<P extends Object> implements DiProvider<P> {
  /// Default constructor
  const EmptyProviders();

  @override
  List<P> providers() => [];

  @override
  R wrap<R>({required R child}) => child;
}

```

This ensures that the Dependency Injection foundation remains fully functional even in environments completely detached from Flutter's UI rendering pipeline.

## Integration Points 
### Implementing `DiResolver` (Service Locator Adapter)

The consumer creates a concrete `DiResolver` wrapping their preferred DI library:

```dart
// Example: GetIt adapter
class GetItResolver implements DiResolver {
  final _locator = GetIt.instance;

  @override
  void registerSingleton<T extends Object>(T instance, {String? instanceName}) =>
      _locator.registerSingleton<T>(instance, instanceName: instanceName);

  @override
  T get<T extends Object>({String? instanceName}) =>
      _locator.get<T>(instanceName: instanceName);

  // ... all other DiResolver methods delegating to GetIt
}

```

### Implementing `DiProvider<T>` (State Management Wrapper)

The consumer creates a `DiProvider` that wraps the widget tree with their state management:

```dart
// Example: flutter_bloc
class AppProviders implements DiProvider<BlocProvider> {
  @override
  List<BlocProvider> providers() => [
    BlocProvider<NotesCubit>(create: (_) => NotesCubit(repo: InjectorEnvironment.instance.di.resolver.get<INoteRepository>())),
  ];

  @override
  R wrap<R>({required R child}) =>
      MultiBlocProvider(providers: providers(), child: child as Widget) as R;
}

```

### Creating `DiRegistrar` Modules

```dart
class RepositoryRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
    syncAction<INoteRepository>(
      DiPriority.repository,
      () => NoteRepositoryImpl(
        apiClient: InjectorEnvironment.instance.di.resolver.get<IApiClient>(),
      ),
    ),
  ];
}

```

### Application Entry Point

```dart
void main() async {
  final env = InjectorEnvironment.production(
    provider: AppProviders(),
    resolver: GetItResolver(),
    registrars: [
      CoreRegistrar(),
      NetworkRegistrar(),
      RepositoryRegistrar(),
      ServiceRegistrar(),
      PresentationRegistrar(),
    ],
    observer: kDebugMode ? ConsoleObserver() : null,
    onPreInit: WidgetsFlutterBinding.ensureInitialized,
  );

  await env.di.init();
  runApp(env.di.inject(child: const MyApp()));
}

```

## Development Workflow 

### Makefile Commands Reference 

| Target | Command | Description |
| :--- | :--- | :--- |
| **Fetch Dependencies** | `make get` | Fetches package dependencies (`dart pub get`). |
| **Format Code** | `make format` | Formats Dart source code in the current directory. |
| **Format Check** | `make format-check` | Checks if code formatting is correct without modifying files. |
| **Lint / Analyze** | `make analyze` | Runs static analysis treating warnings as fatal errors. |
| **Run Tests** | `make test` | Runs project unit tests. |
| **Coverage** | `make coverage` | Runs tests and generates a readable LCOV coverage report. |
| **Full Validation** | `make check` | Sequentially runs format check, static analysis, and unit tests. |
| **Clean Project** | `make clean` | Removes build artifacts, caches, and temporary files. |
| **Bump Version** | `make bump-version VERSION=M.m.p DATE=yyyy-mm-dd` | Automates updating project version and release date across tracked files. |

### Commit conventions

Uses `commitlint_cli` with conventional commits (`feat:`, `fix:`, `docs:`, etc.).
Git hooks are configured in `.githooks/`.

## Current Limitations & Future Work * **No built-in `DiResolver` implementation** — consumers must bring their own adapter (by design).

* **Flutter Examples Pending** — Only `example/greeter_dart` is currently available to showcase pure Dart usage using the `EmptyProviders` pattern. Flutter-specific UI integration examples will be added in a future release.
* **No scoped/transient registrations** — The framework currently supports singleton patterns only (lazy, eager, and asynchronous).
* **No auto-dispose** — Automated lifecycle management is not built-in; consumers must manually manage instances using `resetByPriority()` or `resetRegistrar()`.