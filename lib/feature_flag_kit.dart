import 'package:flutter/widgets.dart';

import 'evaluation_result.dart';
import 'feature_evaluator.dart';
import 'feature_requirement.dart';
import 'feature_widget.dart';
import 'state_manager.dart';

/// Pre-typed kit for a specific feature type T and context type C.
/// Single entry point for the entire library.
/// Handles context management, evaluation, and widget creation.
///
/// Example:
/// ```dart
/// enum MyFeatures { isPremium, isAdmin, betaFeatures }
///
/// class AppContext extends DefaultFeatureFlagContext {
///   final User user;
///   AppContext({required this.user, super.isDebugMode = false});
/// }
///
/// // Create kit once
/// final kit = FeatureFlagKit<MyFeatures, AppContext>(
///   definitions: {
///     MyFeatures.isPremium: (ctx) => ctx.user.isPremium,
///     MyFeatures.isAdmin: (ctx) => ctx.user.isAdmin,
///     MyFeatures.betaFeatures: (ctx) => ctx.user.betaTester,
///   },
///   initialContext: myAppContext,
/// );
///
/// // Wrap your app with the state manager
/// runApp(kit.stateManager.wrap(MyApp()));
///
/// // Use pre-typed methods (context read automatically from state manager)
/// kit.isEnabled([MyFeatures.isPremium]);
///
/// kit.evaluate([MyFeatures.isPremium]).summary;
///
/// // Update context
/// kit.updateContext(currentContext.copyWith(region: 'EU'));
///
/// // Use pre-typed requirements
/// kit.createWidget(
///   features: [MyFeatures.isPremium, MyFeatures.isAdmin],
///   child: Text('Premium AND Admin'),
///   requirement: kit.requirement.all,
/// );
/// ```
class FeatureFlagKit<T, C> {
  /// The evaluator with pre-applied types.
  late final FeatureEvaluator<T, C> evaluator;

  /// State manager (handles context lifecycle and updates).
  late final FeatureFlagStateManager<C> stateManager;

  /// Pre-typed requirement factories (no type parameters needed!)
  late final FeatureRequirementFactory<T, C> requirement;

  /// Create a kit with feature definitions.
  /// [stateManager] defaults to [InheritedWidgetStateManager] if not provided.
  FeatureFlagKit({
    required Map<T, bool Function(C)> definitions,
    required C initialContext,
    FeatureFlagStateManager<C>? stateManager,
  }) {
    evaluator = FeatureEvaluator(
      definitions: definitions,
      defaultContext: initialContext,
    );
    this.stateManager = stateManager ?? InheritedWidgetStateManager(initialContext);
    requirement = FeatureRequirementFactory<T, C>();
  }

  // ============================================================================
  // Context Management
  // ============================================================================

  /// Get the current context from the state manager.
  C getContext() => stateManager.getContext();

  /// Update the context in the state manager (triggers rebuilds).
  void updateContext(C newContext) => stateManager.updateContext(newContext);

  // ============================================================================
  // Evaluation Methods (pre-typed, no type parameters needed)
  // ============================================================================

  /// Evaluate features with pre-applied types. Returns detailed result.
  /// Reads context from state manager, or use [context] to override.
  EvaluationResult<T> evaluate(
    List<T> features, {
    C? context,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
  }) {
    return evaluator.evaluate(
      features,
      context: context ?? stateManager.getContext(),
      requirement: requirement,
      negate: negate,
      overrides: overrides,
    );
  }

  /// Simple boolean: are features enabled? Uses evaluate under the hood.
  /// Reads context from state manager, or use [context] to override.
  bool isEnabled(
    List<T> features, {
    C? context,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
  }) {
    return evaluator.isEnabled(
      features,
      context: context ?? stateManager.getContext(),
      requirement: requirement,
      negate: negate,
      overrides: overrides,
    );
  }

  /// Evaluate all features at once. Returns simple bool map.
  /// Reads context from state manager, or use [context] to override.
  Map<T, bool> evaluateAll({C? context}) {
    return evaluator.evaluateAll(context: context ?? stateManager.getContext());
  }

  /// Evaluate all features with detailed results.
  /// Reads context from state manager, or use [context] to override.
  Map<T, EvaluationResult<T>> evaluateAllDetailed({C? context}) {
    return evaluator.evaluateAllDetailed(context: context ?? stateManager.getContext());
  }

  // ============================================================================
  // Widget Creation (pre-typed, no type parameters needed)
  // ============================================================================

  /// Create a pre-typed FeatureWidget (works for single or multiple features).
  /// Context is read from state manager (or override with [context]).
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
    C? context,
  }) {
    return FeatureWidget(
      features: features,
      evaluator: evaluator,
      stateManager: stateManager,
      requirement: requirement,
      fallback: fallback,
      negate: negate,
      overrides: overrides,
      overrideContext: context,
      child: child,
    );
  }

  /// Create a pre-typed FeatureWidgetBuilder (works for single or multiple features).
  /// Context is read from state manager (or override with [context]).
  /// Can be called directly in build().
  FeatureWidgetBuilder<T, C> createWidgetBuilder({
    required List<T> features,
    required Widget Function(BuildContext, bool) builder,
    FeatureRequirement<T, C>? requirement,
    bool negate = false,
    Map<T, bool>? overrides,
    C? context,
  }) {
    return FeatureWidgetBuilder(
      features: features,
      evaluator: evaluator,
      stateManager: stateManager,
      requirement: requirement,
      builder: builder,
      negate: negate,
      overrides: overrides,
      overrideContext: context,
    );
  }
}

/// Pre-typed requirement factories for use with FeatureFlagKit.
/// Eliminates need to type generics: kit.requirement.all instead of FeatureRequirement.all().
class FeatureRequirementFactory<T, C> {
  /// All features must be true.
  FeatureRequirement<T, C> get all => FeatureRequirement.all();

  /// Any feature must be true.
  FeatureRequirement<T, C> get any => FeatureRequirement.any();

  /// At least N features must be true.
  FeatureRequirement<T, C> some(int count) =>
      FeatureRequirement.some(count);

  /// Custom logic with access to results and context.
  FeatureRequirement<T, C> custom(bool Function(Map<T, bool>, C) logic) {
    return FeatureRequirement.custom(
      (results, ctx) => logic(results as Map<T, bool>, ctx as C),
    );
  }
}
