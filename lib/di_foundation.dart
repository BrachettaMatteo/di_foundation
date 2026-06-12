/// A robust, scalable, and orchestrated dependency injection framework for Dart and Flutter.
///
/// DI Foundation provides a core ecosystem and interfaces to manage dependency
/// registration, resolution, and lifecycle, ensuring secure and sequential
/// initialization through priorities and segregated modules.
///
/// ## Key Features
///
/// - **Phase-Based Initialization:** Manage synchronous and asynchronous registration
///   based on priority levels ([DiPriority]), ensuring foundational layers are fully
///   loaded before dependent features boot.
/// - **Modular Organization:** Group dependencies cleanly by extending [DiRegistrar] to
///   declare, load, and teardown cohesive dependency groups.
/// - **Lifecycle & Granular Teardown:** Reset specific dependency scopes (e.g. logging out
///   a user session) via priority resets, without restarting or affecting core services.
/// - **Environment Isolation:** Use [InjectorEnvironment] configurations (such as production vs test)
///   to ensure clean setup patterns and avoid state contamination in unit testing.
/// - **Telemetry & Observability:** Listen to boot times and registration stages via
///   [DiObserver] integrations like [ConsoleObserver].
/// - **State Provider Wrappers:** Seamlessly wrap widget trees using [DiProviders].
library;

import 'src/defaults/console_observer.dart';
import 'src/domain/observer.dart';
import 'src/domain/priority.dart';
import 'src/domain/providers.dart';
import 'src/domain/registrar.dart';
import 'src/injector_environment.dart';

export 'src/defaults/console_observer.dart';
export 'src/dependency_injector.dart';
export 'src/domain/action_type.dart';
export 'src/domain/observer.dart';
export 'src/domain/priority.dart';
export 'src/domain/providers.dart';
export 'src/domain/registrar.dart';
export 'src/domain/resolver.dart';
export 'src/injector_environment.dart';
