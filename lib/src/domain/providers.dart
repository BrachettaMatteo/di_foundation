/// Contract for supplying state management providers to the widget tree.
///
/// [T] represents the specific provider type utilized by the current framework
/// (e.g., `BlocProvider` in Flutter). Keeping [T] generic decouples this
/// interface from concrete state management libraries like `flutter_bloc`.
abstract interface class DiProviders<T extends Object> {
  /// Returns the list of state management providers to be mounted at the root of the widget tree.
  ///
  /// This is invoked by the `DependenciesInjector` orchestration layer after all
  /// DI registration phases have successfully completed.
  List<T> providers();

  /// Wraps a UI component with the state management providers.
  ///
  /// [R] represents the UI element type (e.g., `Widget` in Flutter).
  /// [child] is the target UI element to be wrapped.
  R wrap<R>({required R child});
}
