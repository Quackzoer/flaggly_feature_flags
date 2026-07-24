import 'evaluation_result.dart';
import 'feature_requirement.dart';
import 'feature_ref.dart';

/// Generic feature evaluator with full context type safety.
/// T = feature type, C = context type
///
/// Provides two methods:
/// 1. evaluate() - returns detailed `EvaluationResult<T>` (why it passed/failed)
/// 2. isEnabled() - returns just bool (simpler, uses evaluate under the hood)
///
/// Example:
/// ```dart
/// enum MyFeatures { isPremium, isAdmin, isVersionHigherThan }
/// class AppContext { final User user; final int appVersion; }
///
/// final evaluator = FeatureEvaluator<MyFeatures, AppContext>(
///   evaluate: (feature, ctx, param) {
///     return switch (feature) {
///       MyFeatures.isPremium => ctx.user.isPremium,
///       MyFeatures.isAdmin => ctx.user.isAdmin,
///       MyFeatures.isVersionHigherThan => ctx.appVersion >= (param as int? ?? 0),
///     };
///   },
///   defaultContext: appContext,
///   features: MyFeatures.values,  // for evaluateAll()
/// );
///
/// // Detailed result
/// final result = evaluator.evaluate(
///   [MyFeatures.isPremium],
///   context: ctx,
/// );
/// print(result.enabled); // bool
/// print(result.summary); // "All 1 features enabled"
///
/// // Simple boolean
/// final enabled = evaluator.isEnabled([MyFeatures.isPremium], context: ctx);
/// ```
class FeatureEvaluator<T, C> {
  /// Single evaluation function that handles all features and parameters.
  /// Returns true if the feature is enabled for the given context and parameter.
  final bool Function(T feature, C context, dynamic param) evaluateFeature;

  /// Optional default context. If provided, can be omitted from calls.
  final C? defaultContext;

  /// List of all features (used for evaluateAll/evaluateAllDetailed).
  /// Must be provided if you plan to use evaluateAll().
  final List<T>? features;

  const FeatureEvaluator({
    required this.evaluateFeature,
    this.defaultContext,
    this.features,
  });

  /// Get context or throw if not available.
  C _getContext(C? context) {
    final ctx = context ?? defaultContext;
    if (ctx == null) {
      throw StateError(
        'Context required: provide context parameter or set defaultContext',
      );
    }
    return ctx;
  }

  /// Evaluate features and return detailed result.
  /// [features] can be feature values (T) or FeatureRef for parameterized features.
  /// [context] is required unless defaultContext is set.
  /// [requirement] defaults to all (all features must be true).
  /// [negate] inverts the result.
  /// [overrides] static bool overrides for specific features (higher priority than evaluation).
  ///
  /// Returns EvaluationResult with detailed information about why it passed/failed.
  ///
  /// Examples:
  /// ```
  /// // Single static feature
  /// evaluator.evaluate([Features.isPremium], context: ctx);
  ///
  /// // With parameterized features
  /// evaluator.evaluate(
  ///   [Features.isVersionHigherThan(5)],
  ///   context: ctx,
  /// );
  ///
  /// // With overrides
  /// evaluator.evaluate(
  ///   [Features.isPremium, Features.isAdmin],
  ///   context: ctx,
  ///   overrides: {Features.isPremium: true},
  /// );
  /// ```
  EvaluationResult<T> evaluate(
    List<dynamic> features, {
    C? context,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<dynamic, bool>? overrides,
  }) {
    final ctx = _getContext(context);
    final req = requirement ?? FeatureRequirement.all();

    if (features.isEmpty) {
      final enabled = !negate;
      return EvaluationResult(
        enabled: enabled,
        results: {},
        summary: 'No features evaluated',
      );
    }

    // Evaluate each feature (overrides take priority)
    final results = <T, bool>{};
    for (final featureInput in features) {
      final (feature, param) = _extractFeatureAndParam(featureInput);

      // Check overrides first
      if (overrides != null && overrides.containsKey(feature)) {
        results[feature] = overrides[feature]!;
      } else {
        try {
          results[feature] = evaluateFeature(feature, ctx, param);
        } catch (e) {
          results[feature] = false;
        }
      }
    }

    // Apply requirement
    final requirementMet = req.evaluate(results, ctx);
    final enabled = negate ? !requirementMet : requirementMet;

    // Build summary
    final summary = _buildSummary(features, results, enabled, negate);

    return EvaluationResult(
      enabled: enabled,
      results: results,
      summary: summary,
    );
  }

  /// Extract feature and parameter from either a raw feature (T) or FeatureRef
  (T, dynamic) _extractFeatureAndParam(dynamic featureInput) {
    if (featureInput is FeatureRef) {
      return (featureInput.feature as T, featureInput.getParam());
    }
    return (featureInput as T, null);
  }

  /// Simple boolean evaluation (uses evaluate under the hood).
  /// More convenient when you just need true/false.
  bool isEnabled(
    List<dynamic> features, {
    C? context,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<dynamic, bool>? overrides,
  }) {
    return evaluate(
      features,
      context: context,
      requirement: requirement,
      negate: negate,
      overrides: overrides,
    ).enabled;
  }

  /// Evaluate all features at once, return map of results.
  /// Requires [features] to be set in constructor if calling this method.
  Map<T, bool> evaluateAll({C? context}) {
    if (features == null) {
      throw StateError(
        'features list is required to use evaluateAll(). '
        'Provide it in the FeatureEvaluator constructor.',
      );
    }
    final ctx = _getContext(context);
    return {
      for (final feature in features!)
        feature: isEnabled([feature], context: ctx),
    };
  }

  /// Evaluate all features, return detailed results for each.
  /// Requires [features] to be set in constructor if calling this method.
  Map<T, EvaluationResult<T>> evaluateAllDetailed({C? context}) {
    if (features == null) {
      throw StateError(
        'features list is required to use evaluateAllDetailed(). '
        'Provide it in the FeatureEvaluator constructor.',
      );
    }
    final ctx = _getContext(context);
    return {
      for (final feature in features!)
        feature: evaluate([feature], context: ctx),
    };
  }

  /// Create a new evaluator with a different default context.
  FeatureEvaluator<T, C> withDefaultContext(C context) {
    return FeatureEvaluator(
      evaluateFeature: evaluateFeature,
      defaultContext: context,
      features: features,
    );
  }

  /// Build human-readable summary of evaluation result.
  String _buildSummary(
    List<dynamic> features,
    Map<T, bool> results,
    bool enabled,
    bool negate,
  ) {
    if (features.isEmpty) return 'No features evaluated';

    if (features.length == 1) {
      final (feature, _) = _extractFeatureAndParam(features.first);
      final result = results[feature] ?? false;
      final status = negate ? !result : result;
      return status ? 'Feature enabled' : 'Feature disabled';
    }

    final enabledCount = results.values.where((v) => v).length;
    return enabled
        ? 'All $enabledCount of ${features.length} features enabled'
        : '$enabledCount of ${features.length} features enabled';
  }
}
