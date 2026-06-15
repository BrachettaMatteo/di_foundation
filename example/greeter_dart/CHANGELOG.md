# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---
## [1.0.0] - 2026-06-15

### Added
- Initial CLI example demonstrating `di_foundation` integration in pure Dart
- Two-layer dependency graph (`core → service`) with `AppConfig` and `GreeterService`
- `GetItResolver` as `DiResolver` adapter for `get_it`
- `IGreeterService` interface and `GreeterService` implementation depending on `AppConfig`