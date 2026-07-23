import 'package:flutter/widgets.dart';
import 'feature_evaluator_final.dart';
import 'feature_requirement_final.dart';

/// Type-safe feature widget. Shows/hides child based on features.
/// T = feature type, C = context type
/// Always takes a list of features (even for single feature).
///
/// Example:
/// ```dart
/// // Single feature (pass as list with 1 item)
/// FeatureWidget<MyFeatures, AppContext>(
///   features: [MyFeatures.isPremium],
///   evaluator: evaluator,
///   child: Text('Premium only'),
/// )
///
/// // Multiple features
/// FeatureWidget<MyFeatures, AppContext>(
///   features: [MyFeatures.isPremium, MyFeatures.isAdmin],
///   evaluator: evaluator,
///   requirement: FeatureRequirement.all<MyFeatures, AppContext>(),
///   child: Text('Premium AND Admin'),
/// )
/// ```
class FeatureWidget<T, C> extends StatelessWidget {
  /// Features to check (always a list, even for single feature).
  final List<T> features;

  /// The evaluator with type-safe context.
  final FeatureEvaluator<T, C> evaluator;

  /// How to combine multiple features. Defaults to all.
  final FeatureRequirement<T, C>? requirement;

  /// Widget shown if feature(s) are enabled.
  final Widget child;

  /// Widget shown if feature(s) are disabled. Defaults to empty.
  final Widget? fallback;

  /// If true, logic is inverted (show when disabled).
  final bool negate;

  /// Static overrides for specific features (higher priority than definitions).
  final Map<T, bool>? overrides;

  const FeatureWidget({
    Key? key,
    required this.features,
    required this.evaluator,
    this.requirement,
    required this.child,
    this.fallback,
    this.negate = false,
    this.overrides,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final shouldShow = evaluator.isEnabled(
      features,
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
///
/// Example:
/// ```dart
/// FeatureWidgetBuilder<MyFeatures, AppContext>(
///   features: [MyFeatures.isPremium],
///   evaluator: evaluator,
///   builder: (context, enabled) => Text(
///     enabled ? 'Premium Price' : 'Standard Price',
///     style: TextStyle(color: enabled ? Colors.green : Colors.grey),
///   ),
/// )
/// ```
class FeatureWidgetBuilder<T, C> extends StatelessWidget {
  /// Features to check (always a list, even for single feature).
  final List<T> features;

  /// The evaluator with type-safe context.
  final FeatureEvaluator<T, C> evaluator;

  /// How to combine multiple features. Defaults to all.
  final FeatureRequirement<T, C>? requirement;

  /// Builder receives the enabled state.
  final Widget Function(BuildContext, bool) builder;

  /// If true, enabled state is inverted.
  final bool negate;

  /// Static overrides for specific features (higher priority than definitions).
  final Map<T, bool>? overrides;

  const FeatureWidgetBuilder({
    Key? key,
    required this.features,
    required this.evaluator,
    this.requirement,
    required this.builder,
    this.negate = false,
    this.overrides,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final enabled = evaluator.isEnabled(
      features,
      requirement: requirement,
      negate: negate,
      overrides: overrides,
    );

    return builder(context, enabled);
  }
}
