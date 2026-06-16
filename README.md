<p align="center">
  <img src=".github/assets/logo.svg" alt="DI Foundation logo" height="120"/>
</p>

<h1 align="center">DI Foundation</h1>

<p align="center">
  <a href="https://github.com/BrachettaMatteo/di_foundation/actions/workflows/ci.yml">
    <img src="https://github.com/BrachettaMatteo/di_foundation/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI status badge"/>
  </a>
  <img src="https://img.shields.io/badge/Version-0.1.9-yellow?style=flat" alt="yellow badge illustrated current version 0.1.9 of project"/> 
  <a href="./LICENSE">
    <img src="https://img.shields.io/badge/license-MIT-green?style=flat" alt="MIT license badge"/>
  </a>
   <img src="https://img.shields.io/badge/Dart-%203.9.2%20-blue?style=flat" alt="Dart SDK minimum version badge"/>
   <img src="https://img.shields.io/badge/Status-Experimental-yellow?style=flat" alt="Experimental status badge"/>
</p>

<p align="center">
  <strong>The Single Source of Truth for architecture and dependency orchestration in Dart and Flutter.</strong>
</p>

<p align="center">
  <img src=".github/assets/social_preview.png" alt="DI Foundation Feature Preview" width="100%" style="border-radius: 8px;"/>
</p>


> [!WARNING]
> **Project Status: Experimental** - This package is undergoing final architectural validation. Feedback and bug reports are highly appreciated!


## What is DI Foundation?

**DI Foundation** is not just a Service Locator, but the **Single Source of Truth** for your entire application architecture. It is a native ecosystem designed to centralize, govern, and inject in a structured way every layer of your software: from network clients to repositories, domain services, up to UI state managers (BLoC, Cubit, or ViewModel).

The package abstracts the Dependency Injection layer, making your feature code independent of third-party packages and enforcing a strict and safe 5-level startup order.

### Key Architectural Benefits

- **Centralized Single Source of Truth:** Every app module (Service, Repository, etc.) is registered in segregated compartments based on macro-areas. You always know exactly where to find and modify a component's initialization.
- **Zero Vendor Lock-in:** Your features code does not depend on external packages (e.g., `GetIt`). If you decide to change the underlying DI engine, you only need to swap the `DiResolver` adapter. The rest of the codebase remains 100% intact.
- **Fast Swapping and Testability:** Switching from production to mock implementations is fast and clean, making unit/widget testing straightforward due to isolated environments.
- **Rigid 5-Phase Boundaries:** Enforces a unidirectional flow of dependencies (`core` → `network` → `repository` → `service` → `presentation`), defining boot priority and preventing unregistered dependencies errors.
- **Selective Reset (Logout Management):** Clear and reinitialize entire levels on the fly.


## Installation

Add the package as a dependency in your `pubspec.yaml` file:

```yaml
dependencies:
  di_foundation:
    git:
      url: https://github.com/BrachettaMatteo/di_foundation.git
      ref: v0.1.9
```


## Quick Start

Get up and running with **DI Foundation** in a few simple steps. For a complete, step-by-step integration guide with testing setups and lifecycle management examples, see the [Quick Start Guide](doc/QuickStart.md).

### Group Dependencies (`DiRegistrar`)

Declare application modules with dependency registration actions grouped by priority:

```dart
class CoreRegistrar extends DiRegistrar {
  @override
  List<DiAction> get elements => [
    syncAction<IStorage>(DiPriority.core, () => LocalStorage()),
    asyncAction<INetworkClient>(
      DiPriority.network,
      () async => await NetworkClient.init(),
    ),
  ];
}
```

### Boot the Environment (`InjectorEnvironment`)

Configure and initialize the runtime boot sequence in your application's `main()`:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final env = InjectorEnvironment.production(
    resolver: GetItResolver(),
    provider: AppProviders(),
    registrars: [CoreRegistrar()],
  );

  await env.di.init();
  runApp(env.di.inject(child: const MyApp()));
}
```

###  Resolve Dependencies

Resolve registered dependencies safely and decoupled from anywhere in your codebase:

```dart
final storage = InjectorEnvironment.instance.di.resolver.get<IStorage>();
```

## Advanced Features

### Granular Reset (Session & Logout Management)

Upon user logout, you can instantly clear session-specific or UI-related dependencies and state managers. This preserves the integrity of your global core modules without needing to restart the application runtime:

#### Reset By Priority
Clear all dependencies registered under a specific priority tier (e.g., clearing the entire presentation layer upon logout):
```dart
InjectorEnvironment.instance.di.resetByPriority(DiPriority.presentation);
```

#### Registrar Reset
Completely teardown and reset a single registrar module (e.g., a specific feature or session-scoped registrar):

```dart
InjectorEnvironment.instance.di.resetRegistrar(repositoryRegistrar);
```

### Telemetry and Observability
Track precise boot times and intercept registration errors by registering a custom `DiObserver` (such as the default `ConsoleObserver`).


## 🤝 Contributions & Development

We welcome suggestions and contributions from the community! 

Before opening a Pull Request, please consult our [Contribution Guidelines](CONTRIBUTING.md), which describe the development process and how to contribute to the project.

> [!NOTE]
> This project was developed with the support of AI coding assistants (Claude, GitHub Copilot, etc.) for code generation, reviews, and documentation drafting.