<p align="center">
  <img src=".github/assets/logo.svg" alt="DI Foundation logo" height="120"/>
</p>

<h1 align="center">DI Foundation</h1>

<p align="center">
    <img src="https://img.shields.io/badge/Version-0.1.3-orange?style=flat" alt="orange badge illustrated current version 0.0.3 of project"/> 
    <a href="./LICENSE.md">
      <img src="https://img.shields.io/badge/License-MIT-orange" alt="orange badge illustrated current MIT license"/>
    </a>
    <img src="https://img.shields.io/badge/Dart-%203.9.2%20-blue?style=flat" alt="blue badge illustrated current Dart version 3.9.2 for this project"/>
</p>

<p align="center">
  A robust, scalable, and orchestrated Dependency Injection architecture for Dart and Flutter.
</p>

**DI Foundation** provides a core ecosystem and interfaces to manage dependency registration, resolution, and lifecycle, ensuring secure and sequential initialization through priorities and segregated modules.

## Key Features

- **Phase-Based Initialization (Priorities):** Manages synchronous and asynchronous registration based on defined priority levels (`DiPriority`), ensuring that foundational layers are ready before dependent ones.
- **Independent Registrars (`DiRegistrar`):** Organizes dependencies into cohesive, declarative modules. It allows tracking of registered instances to selectively tear them down.
- **Granular Reset:** Supports tearing down and resetting individual priorities (e.g., clearing user session data upon logout) without affecting core services.
- **Isolated Environments (`InjectorEnvironment`):** Provides distinct configurations for production (`InjectorEnvironment.production`) and testing (`InjectorEnvironment.test`), preventing state contamination.
- **Telemetry and Observability:** Enables the use of a `DiObserver` to monitor boot times across different DI phases, component registration, and log initialization errors.
- **Provider Integration (`DiProviders`):** Offers an abstraction layer to smoothly wrap the application in the required state managers (e.g., Provider, BlocProvider).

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

  final env = InjectorEnvironment.production(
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
  InjectorEnvironment.test(
    stateManagement: FakeProviders(),
    resolver: FakeResolver(),
    registrars: [FakeRegistrar()],
  );
});

tearDown(InjectorEnvironment.reset);

```

## Dynamic Lifecycle Management (Reset)

One of the core strengths of this package is granular teardown. This is particularly useful for user logout scenarios, allowing you to remove account-related dependencies without restarting the entire application lifecycle:

```dart
// Resets and unregisters all dependencies related to a specific priority (e.g., session)
InjectorEnvironment.instance.di.resetByPriority(DiPriority.session);

// Alternatively, destroy and reinitialize a specific priority at runtime
await InjectorEnvironment.instance.di.reinitializeByPriority(DiPriority.session);
```

## Development & Automation

This project enforces high code quality standards through native Git Hooks and a centralized `Makefile`.

### Local Setup

To link the local automated validations (formatting, static analysis, test coverage, and commit message syntax checking), run the following commands once in your terminal:

```bash
# Redirect Git to read hooks from the tracked repository directory
git config core.hooksPath .githooks

# Grant execution permissions to the native hook scripts (macOS/Linux)
chmod +x .githooks/pre-commit
chmod +x .githooks/commit-msg
```

### Useful Makefile Targets

You can manage the local development lifecycle using standard `make` shortcuts:


Ecco l'aggiornamento per la sezione del tuo `README.md`.

Ho integrato i nuovi target aggiunti nel `Makefile` (`format`, `format-check`, `test` e `bump-version`), riorganizzato l'elenco in modo logico e mantenuto lo stile professionale e pulito del testo originale.

---

### Useful Makefile Targets

You can manage the local development lifecycle using standard `make` shortcuts:

* `make help` — Display all available commands and targets.
* `make get` — Install project dependencies.
* `make format` — Automatically format all Dart source code.
* `make format-check` — Verify if the project code conforms to standard formatting rules.
* `make analyze` — Run the Dart analyzer with strict fatal warning flags.
* `make test` — Run the full suite of local unit tests.
* `make coverage` — Run tests, collect coverage data, and build a structured LCOV report at `./coverage/lcov.info`.
* `make check` — Run the complete local quality pipeline (format verification, analysis, and tests).
* `make bump-version VERSION=X.Y.Z DATE=YYYY-MM-DD` — Safely update the project version across `pubspec.yaml`, `CITATION.cff`, and `README.md` badges.
* `make clean` — Wipe temporary build artifacts, system caches, and previous coverage folders.
## Contributing

Feel free to open issues or submit pull requests to contribute to the project.
