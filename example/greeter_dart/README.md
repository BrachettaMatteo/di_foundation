# greeter

A minimal pure-Dart CLI example demonstrating how to integrate `di_foundation`
without Flutter or any UI framework.

## What it does

Boots a two-layer dependency graph (`core → service`) and prints a formatted
greeting to the console using `ConsoleObserver` to trace the boot sequence.

## Run

```bash
dart run
```

## Structure

```
greeter/
├── bin/
│   └── main.dart                   # entry point
└── lib/
    ├── di/
    │   ├── registrars/
    │   │   ├── core_registrar.dart  # AppConfig — DiPriority.core
    │   │   └── service_registrar.dart # GreeterService — DiPriority.service
    │   └── get_it_resolver.dart     # DiResolver for get_it
    └── core/
        ├── app_config.dart          # app-level config value object
        └── service/
            ├── i_greeter_service.dart   # interface
            └── greeter_service.dart     # implementation
```

## Key concepts

| Concept | File |
|---|---|
| `DiResolver` adapter | `get_it_resolver.dart` |
| DiRegistrar | `core_registrar.dart`, `service_registrar.dart` |
| Phased boot | `main.dart` |
| Layer dependency | `GreeterService` depends on `AppConfig` |
