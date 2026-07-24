import 'package:flutter/widgets.dart';

/// Abstract interface for state management of feature flag context.
/// Implementations handle context lifecycle, updates, and widget wrapping.
///
/// Implementations:
/// - [InheritedWidgetStateManager] - default, uses InheritedWidget
/// - [RiverpodStateManager] - use with Riverpod (separate adapter package)
abstract interface class FeatureFlagStateManager<C> {
  /// Wrap your app with the state manager provider.
  /// Call this at the root of your app.
  ///
  /// Example:
  /// ```dart
  /// runApp(kit.stateManager.wrap(MyApp()));
  /// ```
  Widget wrap(Widget child);

  /// Update the context (triggers rebuilds for widgets that depend on it).
  ///
  /// Example:
  /// ```dart
  /// kit.updateContext(currentContext.copyWith(region: 'EU'));
  /// ```
  void updateContext(C newContext);

  /// Get the current context.
  /// Note: Use this carefully outside of widgets. In widgets, prefer
  /// letting kit methods read context automatically.
  C getContext();

  /// Get context with proper dependency tracking.
  /// Use this in widgets to ensure rebuilds when context changes.
  C getContextWithDependency(BuildContext context) {
    return getContext();
  }
}

/// Default state manager using InheritedWidget.
/// No additional dependencies required.
///
/// Example:
/// ```dart
/// final kit = FeatureFlagKit<MyFeatures, AppContext>(
///   definitions: {...},
///   initialContext: appContext,
///   // stateManager: InheritedWidgetStateManager(appContext),  // optional
/// );
///
/// runApp(kit.stateManager.wrap(MyApp()));
/// ```
class InheritedWidgetStateManager<C> implements FeatureFlagStateManager<C> {
  final C initialContext;
  late final _FeatureFlagStateManagerState<C> _state;

  InheritedWidgetStateManager(this.initialContext);

  @override
  Widget wrap(Widget child) {
    return _FeatureFlagProviderWidget<C>(
      stateManager: this,
      initialContext: initialContext,
      child: child,
    );
  }

  @override
  void updateContext(C newContext) {
    _state.updateContext(newContext);
  }

  @override
  C getContext() {
    return _state.currentContext;
  }

  @override
  C getContextWithDependency(BuildContext context) {
    // Establish dependency on the InheritedWidget
    final inheritedWidget = context.dependOnInheritedWidgetOfExactType<_FeatureFlagInheritedWidget<C>>();
    return inheritedWidget?.context ?? _state.currentContext;
  }
}

/// StatefulWidget that holds the context state.
class _FeatureFlagProviderWidget<C> extends StatefulWidget {
  final InheritedWidgetStateManager<C> stateManager;
  final C initialContext;
  final Widget child;

  const _FeatureFlagProviderWidget({
    required this.stateManager,
    required this.initialContext,
    required this.child,
  });

  @override
  State<_FeatureFlagProviderWidget<C>> createState() =>
      _FeatureFlagStateManagerState<C>();
}

class _FeatureFlagStateManagerState<C>
    extends State<_FeatureFlagProviderWidget<C>> {
  late C currentContext;

  @override
  void initState() {
    super.initState();
    currentContext = widget.initialContext;
    widget.stateManager._state = this;
  }

  void updateContext(C newContext) {
    setState(() {
      currentContext = newContext;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _FeatureFlagInheritedWidget<C>(
      context: currentContext,
      child: widget.child,
    );
  }
}

/// InheritedWidget that provides context to the tree.
class _FeatureFlagInheritedWidget<C> extends InheritedWidget {
  final C context;

  const _FeatureFlagInheritedWidget({
    required this.context,
    required super.child,
  });

  @override
  bool updateShouldNotify(_FeatureFlagInheritedWidget<C> oldWidget) {
    return context != oldWidget.context;
  }
}
