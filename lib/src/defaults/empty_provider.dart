import '../../di_foundation.dart';

/// A no-op implementation of [DiProvider] for pure Dart applications.
/// Since there is no widget tree to wrap, this simply passes through
/// the child unchanged.
class EmptyProvider<P extends Object> implements DiProvider<P> {
  /// Default constructor
  const EmptyProvider();

  @override
  List<P> providers() => [];

  @override
  R wrap<R>({required R child}) => child;
}
