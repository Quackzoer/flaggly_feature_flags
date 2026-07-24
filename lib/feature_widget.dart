import 'package:flutter/widgets.dart';
import 'feature_evaluator.dart';
import 'feature_requirement.dart';
import 'state_manager.dart';

/// Type-safe feature widget. Shows/hides child based on features.
/// T = feature type, C = context type
/// Always takes a list of features (even for single feature).
/// Reads context from state manager (or override with context parameter).
///
/// Example:
/// ```dart
/// // Single feature (pass as list with 1 item)
/// kit.createWidget(
///   features: [MyFeatures.isPremium],
///   child: Text('Premium only'),
/// )
///
/// // Multiple features
/// kit.createWidget(
///   features: [MyFeatures.isPremium, MyFeatures.isAdmin],
///   requirement: kit.requirement.all,
///   child: Text('Premium AND Admin'),
/// )
/// ```
class FeatureWidget<T, C> extends StatelessWidget {
  /// Features to check (always a list, even for single feature).
  /// Can contain raw feature values (T) or FeatureRef for parameterized features.
  final List<dynamic> features;

  /// The evaluator with type-safe context.
  final FeatureEvaluator<T, C> evaluator;

  /// State manager (provides context).
  final FeatureFlagStateManager<C> stateManager;

  /// How to combine multiple features. Defaults to all.
  final FeatureRequirement<T, C>? requirement;

  /// Widget shown if feature(s) are enabled.
  final Widget child;

  /// Widget shown if feature(s) are disabled. Defaults to empty.
  final Widget? fallback;

  /// If true, logic is inverted (show when disabled).
  final bool negate;

  /// Static overrides for specific features (higher priority than definitions).
  final Map<dynamic, bool>? overrides;

  /// Override context (optional). If not provided, reads from state manager.
  final C? overrideContext;

  const FeatureWidget({
    super.key,
    required this.features,
    required this.evaluator,
    required this.stateManager,
    required this.child,
    this.fallback,
    this.requirement,
    this.negate = false,
    this.overrides,
    this.overrideContext,
  });

  @override
  Widget build(BuildContext context) {
    // Use getContextWithDependency to properly depend on InheritedWidget changes
    final ctx = overrideContext ?? stateManager.getContextWithDependency(context);

    final shouldShow = evaluator.isEnabled(
      features,
      context: ctx,
      requirement: requirement,
      negate: negate,
      overrides: overrides,
    );

    if (shouldShow) {
      return child;
    }
    return fallback ?? const SizedBox.shrink();
  }
}

/// Builder variant: widget tree always built, behavior depends on features.
/// T = feature type, C = context type
/// Always takes a list of features (even for single feature).
/// Reads context from state manager (or override with context parameter).
///
/// Example:
/// ```dart
/// kit.createWidgetBuilder(
///   features: [MyFeatures.isPremium],
///   builder: (context, enabled) => Text(
///     enabled ? 'Premium Price' : 'Standard Price',
///     style: TextStyle(color: enabled ? Colors.green : Colors.grey),
///   ),
/// )
/// ```
class FeatureWidgetBuilder<T, C> extends StatelessWidget {
  /// Features to check (always a list, even for single feature).
  /// Can contain raw feature values (T) or FeatureRef for parameterized features.
  final List<dynamic> features;

  /// The evaluator with type-safe context.
  final FeatureEvaluator<T, C> evaluator;

  /// State manager (provides context).
  final FeatureFlagStateManager<C> stateManager;

  /// How to combine multiple features. Defaults to all.
  final FeatureRequirement<T, C>? requirement;

  /// Builder receives the enabled state.
  final Widget Function(BuildContext, bool) builder;

  /// If true, enabled state is inverted.
  final bool negate;

  /// Static overrides for specific features (higher priority than definitions).
  final Map<dynamic, bool>? overrides;

  /// Override context (optional). If not provided, reads from state manager.
  final C? overrideContext;

  const FeatureWidgetBuilder({
    super.key,
    required this.features,
    required this.evaluator,
    required this.stateManager,
    required this.builder,
    this.requirement,
    this.negate = false,
    this.overrides,
    this.overrideContext,
  });

  @override
  Widget build(BuildContext context) {
    // Use getContextWithDependency to properly depend on InheritedWidget changes
    final enabled = evaluator.isEnabled(
      features,
      context: overrideContext ?? stateManager.getContextWithDependency(context),
      requirement: requirement,
      negate: negate,
      overrides: overrides,
    );

    return builder(context, enabled);
  }
}
