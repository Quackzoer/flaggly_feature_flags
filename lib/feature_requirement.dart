/// How to combine multiple feature results.
/// T = feature type, C = context type
abstract class FeatureRequirement<T, C> {
  /// Evaluate the requirement given results and context.
  bool evaluate(Map<T, bool> results, C context);

  /// All features must be true.
  /// Type parameters are inferred from context.
  factory FeatureRequirement.all() => _AllRequirement();

  /// Any feature must be true.
  /// Type parameters are inferred from context.
  factory FeatureRequirement.any() => _AnyRequirement();

  /// Some N of M features must be true.
  /// Type parameters are inferred from context.
  factory FeatureRequirement.some(int count) => _SomeRequirement(count);

  /// Custom logic: you provide the evaluation function.
  /// Has access to individual flag results AND context.
  /// Example:
  /// ```dart
  /// kit.requirement.custom((results, ctx) {
  ///   if (ctx.user.isAdmin) return results[MyFeatures.a]!;
  ///   return results[MyFeatures.a]! && results[MyFeatures.b]!;
  /// })
  /// ```
  factory FeatureRequirement.custom(
    bool Function(Map<dynamic, bool>, dynamic) logic,
  ) =>
      _CustomRequirement(logic);
}

class _AllRequirement<T, C> implements FeatureRequirement<T, C> {
  @override
  bool evaluate(Map<T, bool> results, C context) {
    if (results.isEmpty) return true;
    return results.values.every((v) => v);
  }
}

class _AnyRequirement<T, C> implements FeatureRequirement<T, C> {
  @override
  bool evaluate(Map<T, bool> results, C context) {
    if (results.isEmpty) return false;
    return results.values.any((v) => v);
  }
}

class _SomeRequirement<T, C> implements FeatureRequirement<T, C> {
  final int count;

  _SomeRequirement(this.count);

  @override
  bool evaluate(Map<T, bool> results, C context) {
    return results.values.where((v) => v).length >= count;
  }
}

class _CustomRequirement<T, C> implements FeatureRequirement<T, C> {
  final bool Function(Map<T, bool>, C) logic;

  _CustomRequirement(this.logic);

  @override
  bool evaluate(Map<T, bool> results, C context) => logic(results, context);
}
