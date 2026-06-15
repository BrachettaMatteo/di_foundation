/// The Single Source of Truth for architecture and dependency orchestration in Dart and Flutter.
///
/// DI Foundation is a native ecosystem designed to centralize, govern, and inject every
/// layer of your software (from network clients to UI state managers), enforcing a strict,
/// unidirectional 5-phase startup order. It abstracts the Dependency Injection layer,
/// ensuring zero vendor lock-in by decoupling feature code from underlying DI engines.
///
/// ## Key Features
///
/// - **Rigid 5-Phase Boundaries:** Enforces a unidirectional flow of dependencies
///   (`core` → `network` → `repository` → `service` → `presentation`) via priority levels ([DiPriority]),
///   defining boot priority and preventing unregistered dependencies errors.
/// - **Zero Vendor Lock-in:** Abstracts the underlying DI engine. Switching adapters (e.g., via [DiResolver])
///   leaves the rest of your codebase 100% intact.
/// - **Modular Organization:** Groups dependencies cleanly into segregated compartments based on macro-areas
///   by extending [DiRegistrar] to declare, load, and teardown cohesive dependency groups.
/// - **Selective & Granular Reset:** Instantly clears and reinitializes entire priority levels or specific
///   modules on the fly (e.g., wiping presentation states during user logout) without restarting core services.
/// - **Environment Isolation & Testability:** Uses [InjectorEnvironment] configurations (such as production vs test)
///   for fast implementation swapping, ensuring clean setups and avoiding state contamination in unit/widget testing.
/// - **Telemetry & Observability:** Tracks precise boot times and intercepts registration stages by integrating
///   a custom [DiObserver] (such as `ConsoleObserver`).
/// - **State Provider Wrappers:** Seamlessly wraps widget trees and integrates state management via [DiProvider].
library;

import 'src/domain/observer.dart';
import 'src/domain/priority.dart';
import 'src/domain/provider.dart';
import 'src/domain/registrar.dart';
import 'src/domain/resolver.dart';
import 'src/injector_environment.dart';

export 'src/defaults/console_observer.dart';
export 'src/defaults/empty_providers.dart';
export 'src/dependency_injector.dart';
export 'src/domain/action_type.dart';
export 'src/domain/observer.dart';
export 'src/domain/priority.dart';
export 'src/domain/provider.dart';
export 'src/domain/registrar.dart';
export 'src/domain/resolver.dart';
export 'src/injector_environment.dart';
