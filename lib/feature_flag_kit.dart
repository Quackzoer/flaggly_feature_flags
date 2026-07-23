import 'package:flutter/widgets.dart';

import 'evaluation_result.dart';
import 'feature_evaluator_final.dart';
import 'feature_requirement_final.dart';
import 'feature_widget_v4.dart';

/// Pre-typed kit for a specific feature type T and context type C.
/// Eliminates boilerplate when defining your feature flags.
/// Includes pre-typed FeatureRequirement factories!
///
/// Example:
/// ```dart
/// enum MyFeatures { isPremium, isAdmin, betaFeatures }
/// class AppContext { final User user; }
///
/// typedef MyEvaluate = bool Function(AppContext);
///
/// // Create kit once
/// final kit = FeatureFlagKit<MyFeatures, AppContext>(
///   definitions: {
///     MyFeatures.isPremium: (ctx) => ctx.user.isPremium,
///     MyFeatures.isAdmin: (ctx) => ctx.user.isAdmin,
///     MyFeatures.betaFeatures: (ctx) => ctx.user.betaTester,
///   },
///   defaultContext: myAppContext,
/// );
///
/// // Use pre-typed methods (no type parameters needed!)
/// kit.isEnabled([MyFeatures.isPremium]);
///
/// kit.evaluate([MyFeatures.isPremium]).summary;
///
/// // Use pre-typed requirements
/// kit.createWidget(
///   features: [MyFeatures.isPremium, MyFeatures.isAdmin],
///   child: Text('Premium AND Admin'),
///   requirement: kit.requirement.all,  // Pre-typed!
/// );
///
/// // Direct widget creation in build()
/// @override
/// Widget build(BuildContext context) {
///   return kit.createWidget(
///     features: [MyFeatures.isPremium],
///     child: Text('Premium'),
///   );
/// }
/// ```
class FeatureFlagKit<T, C> {
  /// The evaluator with pre-applied types.
  late final FeatureEvaluator<T, C> evaluator;

  /// Default context (optional).
  final C? defaultContext;

  /// Pre-typed requirement factories (no type parameters needed!)
  late final _RequirementFactory<T, C> requirement;

  /// Create a kit with feature definitions.
  FeatureFlagKit({
    required Map<T, bool Function(C)> definitions,
    this.defaultContext,
  }) {
    evaluator = FeatureEvaluator(
      definitions: definitions,
      defaultContext: defaultContext,
    );
    requirement = _RequirementFactory<T, C>();
  }

  // ============================================================================
  // Evaluation Methods (pre-typed, no type parameters needed)
  // ============================================================================

  /// Evaluate features with pre-applied types. Returns detailed result.
  EvaluationResult<T> evaluate(
    List<T> features, {
    C? context,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
  }) {
    return evaluator.evaluate(
      features,
      context: context,
      requirement: requirement,
      negate: negate,
      overrides: overrides,
    );
  }

  /// Simple boolean: are features enabled? Uses evaluate under the hood.
  bool isEnabled(
    List<T> features, {
    C? context,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
  }) {
    return evaluator.isEnabled(
      features,
      context: context,
      requirement: requirement,
      negate: negate,
      overrides: overrides,
    );
  }

  /// Evaluate all features at once. Returns simple bool map.
  Map<T, bool> evaluateAll({C? context}) {
    return evaluator.evaluateAll(context: context);
  }

  /// Evaluate all features with detailed results.
  Map<T, EvaluationResult<T>> evaluateAllDetailed({C? context}) {
    return evaluator.evaluateAllDetailed(context: context);
  }

  // ============================================================================
  // Widget Creation (pre-typed, no type parameters needed)
  // ============================================================================

  /// Create a pre-typed FeatureWidget (works for single or multiple features).
  /// Can be called directly in build().
  ///
  /// ```dart
  /// @override
  /// Widget build(BuildContext context) {
  ///   return kit.createWidget(
  ///     features: [MyFeatures.isPremium],
  ///     child: Text('Premium only'),
  ///   );
  /// }
  /// ```
  FeatureWidget<T, C> createWidget({
    required List<T> features,
    required Widget child,
    Widget? fallback,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
  }) {
    return FeatureWidget(
      features: features,
      evaluator: evaluator,
      requirement: requirement,
      child: child,
      fallback: fallback,
      negate: negate,
      overrides: overrides,
    );
  }

  /// Create a pre-typed FeatureWidgetBuilder (works for single or multiple features).
  /// Can be called directly in build().
  FeatureWidgetBuilder<T, C> createWidgetBuilder({
    required List<T> features,
    required Widget Function(BuildContext, bool) builder,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
  }) {
    return FeatureWidgetBuilder(
      features: features,
      evaluator: evaluator,
      requirement: requirement,
      builder: builder,
      negate: negate,
      overrides: overrides,
    );
  }
}

/// Pre-typed requirement factories for use with FeatureFlagKit<T, C>.
/// Eliminates need to type generics: kit.requirement.all instead of FeatureRequirement.all<T, C>().
class _RequirementFactory<T, C> {
  /// All features must be true.
  FeatureRequirement<T, C> get all => FeatureRequirement.all();

  /// Any feature must be true.
  FeatureRequirement<T, C> get any => FeatureRequirement.any();

  /// At least N features must be true.
  FeatureRequirement<T, C> some(int count) =>
      FeatureRequirement.some(count);

  /// Custom logic with access to results and context.
  FeatureRequirement<T, C> custom(bool Function(Map<T, bool>, C) logic) {
    // Cast the dynamic-accepting factory to properly typed requirement
    return FeatureRequirement.custom(
      (results, ctx) => logic(results as Map<T, bool>, ctx as C),
    ) as FeatureRequirement<T, C>;
  }
}
