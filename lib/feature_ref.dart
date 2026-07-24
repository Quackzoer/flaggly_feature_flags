/// Sealed base for type-safe feature references (static or parameterized).
/// Works with enums to provide compile-time type safety while supporting parameters.
sealed class FeatureRef<T> {
  final T feature;

  FeatureRef(this.feature);

  /// Get the parameter if this is a parameterized feature, null otherwise
  dynamic getParam();
}

/// Static feature with no parameters
class _StaticFeature<T> extends FeatureRef<T> {
  _StaticFeature(super.feature);

  @override
  dynamic getParam() => null;

  @override
  String toString() => 'FeatureRef.static($feature)';
}

/// Parameterized feature with a value
class _ParameterizedFeature<T> extends FeatureRef<T> {
  final dynamic param;

  _ParameterizedFeature(super.feature, this.param);

  @override
  dynamic getParam() => param;

  @override
  String toString() => 'FeatureRef.withParam($feature, $param)';
}

/// Extension on any type to provide convenient callable syntax for creating FeatureRef.
/// Allows using values as functions to create FeatureRef instances.
///
/// Example:
/// ```dart
/// enum MyFeatures { isPremium, isVersionHigherThan, isRegionAllowed }
///
/// // Static (no parameters)
/// kit.isEnabled([MyFeatures.isPremium()]);
///
/// // Parameterized
/// kit.isEnabled([
///   MyFeatures.isVersionHigherThan(5),
///   MyFeatures.isRegionAllowed('EU'),
/// ]);
/// ```
extension FeatureCallable<T> on T {
  /// Create a static feature reference (no parameters)
  FeatureRef<T> call() => _StaticFeature(this);

  /// Create a parameterized feature reference with a parameter
  FeatureRef<T> withParam(dynamic param) => _ParameterizedFeature(this, param);
}
