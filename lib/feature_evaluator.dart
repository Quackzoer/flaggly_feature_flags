import 'evaluation_result.dart';
import 'feature_requirement_final.dart';

/// Generic feature evaluator with full context type safety.
/// T = feature type, C = context type
///
/// Provides two methods:
/// 1. evaluate() - returns detailed EvaluationResult<T> (why it passed/failed)
/// 2. isEnabled() - returns just bool (simpler, uses evaluate under the hood)
///
/// Example:
/// ```dart
/// enum MyFeatures { isPremium, isAdmin }
/// class AppContext { final User user; }
///
/// final evaluator = FeatureEvaluator<MyFeatures, AppContext>(
///   definitions: {
///     MyFeatures.isPremium: (ctx) => ctx.user.isPremium,
///     MyFeatures.isAdmin: (ctx) => ctx.user.isAdmin,
///   },
///   defaultContext: appContext,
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
  /// Map of feature → evaluation function.
  /// Type C is enforced at compile time for safety.
  final Map<T, bool Function(C)> definitions;

  /// Optional default context. If provided, can be omitted from calls.
  final C? defaultContext;

  const FeatureEvaluator({
    required this.definitions,
    this.defaultContext,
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
  /// [features] is always a list (use [feature] for single value).
  /// [context] is required unless defaultContext is set.
  /// [requirement] defaults to all (all features must be true).
  /// [negate] inverts the result.
  /// [overrides] static bool overrides for specific features (higher priority than definitions).
  ///
  /// Returns EvaluationResult with detailed information about why it passed/failed.
  ///
  /// Examples:
  /// ```
  /// // Single feature
  /// evaluator.evaluate([Features.isPremium], context: ctx);
  ///
  /// // With overrides
  /// evaluator.evaluate(
  ///   [Features.isPremium, Features.isAdmin],
  ///   context: ctx,
  ///   overrides: {Features.isPremium: true},  // override this one
  /// );
  ///
  /// // Multiple with custom requirement
  /// evaluator.evaluate(
  ///   [Features.isPremium, Features.isAdmin],
  ///   context: ctx,
  ///   requirement: FeatureRequirement.custom<T, C>((results, ctx) {
  ///     return results[Features.isPremium]! || ctx.user.isAdmin;
  ///   }),
  /// );
  /// ```
  EvaluationResult<T> evaluate(
    List<T> features, {
    C? context,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
  }) {
    final ctx = _getContext(context);
    final req = requirement ?? (FeatureRequirement.all() as FeatureRequirement<T, C>);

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
    for (final feature in features) {
      // Check overrides first
      if (overrides != null && overrides.containsKey(feature)) {
        results[feature] = overrides[feature]!;
      } else {
        // Fall back to definition
        final definition = definitions[feature];
        try {
          results[feature] = definition?.call(ctx) ?? false;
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

  /// Simple boolean evaluation (uses evaluate under the hood).
  /// More convenient when you just need true/false.
  bool isEnabled(
    List<T> features, {
    C? context,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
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
  Map<T, bool> evaluateAll({C? context}) {
    final ctx = _getContext(context);
    return {
      for (final feature in definitions.keys)
        feature: isEnabled([feature], context: ctx),
    };
  }

  /// Evaluate all features, return detailed results for each.
  Map<T, EvaluationResult<T>> evaluateAllDetailed({C? context}) {
    final ctx = _getContext(context);
    return {
      for (final feature in definitions.keys)
        feature: evaluate([feature], context: ctx),
    };
  }

  /// Create a new evaluator with additional definitions overlaid (overrides).
  FeatureEvaluator<T, C> withOverrides(
    Map<T, bool Function(C)> overrides,
  ) {
    return FeatureEvaluator(
      definitions: {...definitions, ...overrides},
      defaultContext: defaultContext,
    );
  }

  /// Create a new evaluator with a different default context.
  FeatureEvaluator<T, C> withDefaultContext(C context) {
    return FeatureEvaluator(
      definitions: definitions,
      defaultContext: context,
    );
  }

  /// Build human-readable summary of evaluation result.
  String _buildSummary(
    List<T> features,
    Map<T, bool> results,
    bool enabled,
    bool negate,
  ) {
    if (features.isEmpty) return 'No features evaluated';

    if (features.length == 1) {
      final feature = features.first;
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
