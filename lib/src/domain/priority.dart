/// Represents the initialization priority levels within the Dependency Injection (DI) container.
///
/// The order of the enum values defines a strict layered architecture dependency graph.
/// Registrations at a higher tier (larger index) are permitted to depend on lower tiers,
/// but reverse dependencies are strictly prohibited to prevent circular references.
enum DiPriority {
  /// Core infrastructural components with zero external dependencies.
  /// Examples: Local storage drivers, encrypted session storage, device info.
  core,

  /// Network configuration layers.
  /// Typically depends on [core] (e.g., fetching a bearer token from session).
  /// Examples: HTTP clients, interceptors, WebSocket managers.
  network,

  /// Data layer abstraction components.
  /// Typically depends on both [network] and [core] for remote and local data sourcing.
  /// Examples: API repositories, local cache database repositories.
  repository,

  /// Domain business logic layer components.
  /// Typically depends on [repository] to orchestrate business rules.
  /// Examples: Use Cases, Domain Services, Validators.
  service,

  /// UI State management and presentation presentation layers.
  /// Can depend on components from all previous layers.
  /// Examples: BLoCs, Cubits, ChangeNotifiers, ViewModels.
  presentation,
}
