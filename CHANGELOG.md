# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---
## [0.1.9] - 2026-06-15

### Fixed
- **Architecture:** Sorted disordered imports (`directives_ordering`) in `DependencyInjector`.

### Documentation
- **Examples & Guides:** Fixed outdated code examples and obsolete parameters across README, ARCHITECTURE.md, and Dart docs (Closes #17).
- **ARCHITECTURE.md:** Integrated real-world code documentation for the `EmptyProviders` pattern.

## [0.1.8] - 2026-06-15
### Fixed
- Gate release workflow on CI passing before creating GitHub release

## [0.1.7] - 2026-06-15
### Fixed
- Lower minimum Dart SDK to 3.5.0 for broader compatibility
- Remove deprecated `package_api_docs` lint rule (removed in Dart 3.7.0)

## [0.1.6] - 2026-06-15

### Fixed
- Remove nested `on:` syntax and `merged==false` condition breaking CI activation
- Remove reference to non-existent `validation` job in release workflow
- Replace inline `BODY` env var with `--notes-file` to prevent injection
- Make `reset()` and `resetAll()` async to ensure resolver cleanup completes

### Added
- Add `EmptyProviders` as semantic alias for no-op state management
- Add `greeter_dart` example for pure Dart environments

### Changed
- Normalize imports from absolute to relative within `lib/src`
- Rename `providers.dart` to `provider.dart` for naming consistency
- Make `provider` and `registrars` optional in `InjectorEnvironment`
- Add `reopened` type to PR triggers and serialize checks with fail-fast pattern
- Convert `ci` and `pr-version-verification` to `workflow_call` and remove duplicate `pull_request` main trigger
- Remove unused devcontainer packages and add `postStartCommand`

## [0.1.5] - 2026-06-13

### Added
- Add `QuickStart.md` guide for rapid onboarding.

### Changed

- update repo url
- update documentation files

## [0.1.4] - 2026-06-12

### Added

- Add GitHub Actions automated workflow to verify `pubspec.yaml` version increments and validate integrity on Pull Requests.
- Add local `bump-version` Makefile target to streamline automated version updates across secondary files.
## [0.1.3] - 2026-06-12

### Added

- Add `CONTRIBUTING.md` guide detailing workflow policies and local development guidelines.

### Fixed

- Fix missing build automation packages and user permission issues inside the Dev Container configuration.

### Changed

- Split the CI workflow into separate validation and automated release pipelines.
- Optimize the pre-commit hook to skip analysis and testing when only documentation or non-code files are modified.

## [0.1.2] - 2026-06-12

### Refactor

- update documentation

### Core Maintenance

- add protection branch
- add dev container

## [0.1.1] - 2026-06-11

### Core Maintenance

- add workflow to protect main branch (97bafd7)

## [0.1.0] - 2026-06-11

### Added

- **Phased bootstrapping** via `DiPriority` — orchestrates dependency initialization
  across logical phases, supporting both synchronous and asynchronous registrations
  with strict ordering guarantees.
- **Modular registrars** via `DiRegistrar` — isolates registration logic into
  self-contained, independently testable modules.
- **Unified resolution boundary** via `DiResolver` — abstract layer over third-party
  service locators (e.g. `get_it`), keeping library code decoupled from external APIs.
- **Structured environments** via `InjectorEnvironment` — named factories for
  production and test contexts, with singleton lifecycle management and
  reset support to prevent state leaking between tests.
- **Granular reset and reinitialization** — `resetByPriority`, `reinitializeByPriority`,
  and `resetRegistrar` allow targeted teardown of specific dependency phases
  without affecting unrelated services.
- **Lifecycle telemetry** via `DiObserver` — optional hook for boot progress tracking,
  phase timing, and error tracing during initialization.
- **Console observer** (`ConsoleObserver`) — built-in `DiObserver` implementation
  for development and debug builds.

[0.1.0]: https://github.com/your-org/di_foundation/releases/tag/v0.1.0
