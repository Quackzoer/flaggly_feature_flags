import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state_manager.dart';

/// Notifier for managing context state in Riverpod.
class ContextNotifier<C> extends Notifier<C> {
  late C _initialContext;

  void setInitialContext(C context) {
    _initialContext = context;
  }

  @override
  C build() {
    return _initialContext;
  }

  void updateContext(C newContext) {
    state = newContext;
  }
}

/// Riverpod-based state manager for feature flags.
/// Use this if you prefer Riverpod for state management instead of InheritedWidget.
///
/// **Setup:**
/// 1. Add `flutter_riverpod` to your pubspec.yaml dependencies
/// 2. Wrap your app with `ProviderScope` at the root
/// 3. Create the manager and pass it to your kit
///
/// Example:
/// ```dart
/// import 'package:flutter_riverpod/flutter_riverpod.dart';
/// import 'package:flaggly_feature_flags/adapters/riverpod_state_manager.dart';
///
/// final contextManager = createRiverpodContextManager<AppContext>(initialContext);
///
/// final kit = FeatureFlagKit<MyFeatures, AppContext>(
///   definitions: {...},
///   initialContext: initialContext,
///   stateManager: contextManager,
/// );
///
/// void main() {
///   runApp(
///     ProviderScope(
///       child: kit.stateManager.wrap(MyApp()),
///     ),
///   );
/// }
///
/// // In your widget (with Riverpod):
/// class MyWidget extends ConsumerWidget {
///   @override
///   Widget build(BuildContext context, WidgetRef ref) {
///     // Watch context changes
///     final currentContext = ref.watch(contextManager.contextProvider);
///
///     // Widgets created by kit read context automatically from state manager
///     return kit.createWidget(
///       features: [MyFeatures.isPremium],
///       child: Text('Premium only'),
///     );
///   }
/// }
///
/// // To update context from anywhere:
/// class SettingsWidget extends ConsumerWidget {
///   @override
///   Widget build(BuildContext context, WidgetRef ref) {
///     return ElevatedButton(
///       onPressed: () {
///         final newContext = currentContext.copyWith(isDarkMode: true);
///         ref.read(contextManager.contextProvider.notifier).updateContext(newContext);
///       },
///       child: Text('Toggle Dark Mode'),
///     );
///   }
/// }
/// ```
class RiverpodStateManager<C> implements FeatureFlagStateManager<C> {
  late C _currentContext;
  final C initialContext;

  /// Riverpod provider for accessing and updating context.
  /// Use this in consumer widgets:
  /// ```dart
  /// ref.watch(manager.contextProvider)  // read
  /// ref.read(manager.contextProvider.notifier).updateContext(newContext)  // update
  /// ```
  late final NotifierProvider<ContextNotifier<C>, C> contextProvider;

  late final ContextNotifier<C> _notifier;

  RiverpodStateManager(this.initialContext) {
    _currentContext = initialContext;
    contextProvider = NotifierProvider<ContextNotifier<C>, C>(
      () {
        _notifier = ContextNotifier();
        _notifier.setInitialContext(initialContext);
        return _notifier;
      },
    );
  }

  @override
  Widget wrap(Widget child) {
    // RiverpodStateManager doesn't need wrapping because ProviderScope
    // is added by the user at the root. This just returns the child as-is.
    return child;
  }

  @override
  void updateContext(C newContext) {
    // This can be called from anywhere if you have access to the manager.
    // Typically called via ref.read(manager.contextProvider.notifier).updateContext()
    _currentContext = newContext;
    _notifier.updateContext(newContext);
  }

  @override
  C getContext() {
    // This returns the current context tracked locally.
    // Can be called outside of widgets if you have access to the manager.
    return _currentContext;
  }

  @override
  C getContextWithDependency(BuildContext context) {
    // For Riverpod, dependencies are handled through the ref system,
    // so just return the context. Use contextProvider.watch() in consumer widgets.
    return _currentContext;
  }
}

/// Factory function to create a RiverpodStateManager.
///
/// Usage:
/// ```dart
/// final manager = createRiverpodContextManager<AppContext>(initialContext);
///
/// final kit = FeatureFlagKit<MyFeatures, AppContext>(
///   definitions: {...},
///   initialContext: initialContext,
///   stateManager: manager,
/// );
/// ```
RiverpodStateManager<C> createRiverpodContextManager<C>(C initialContext) {
  return RiverpodStateManager(initialContext);
}
