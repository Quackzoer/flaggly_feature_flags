import 'package:flutter/widgets.dart';

// Import riverpod types dynamically to avoid hard dependency
// Users must add flutter_riverpod to pubspec.yaml to use this adapter

import '../state_manager.dart';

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
/// final kit = FeatureFlagKit<MyFeatures, AppContext>(
///   definitions: {...},
///   initialContext: initialContext,
///   stateManager: createRiverpodStateManager<AppContext>(initialContext),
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
///     // Widgets created by kit read context automatically
///     return kit.createWidget(
///       features: [MyFeatures.isPremium],
///       child: Text('Premium only'),
///     );
///   }
/// }
///
/// // To update context:
/// // Access the provider and update it from a Riverpod consumer
/// // final manager = RiverpodStateManager<AppContext>(initialContext);
/// // ref.read(manager.contextProvider.notifier).state = newContext;
/// ```
class RiverpodStateManager<C> implements FeatureFlagStateManager<C> {
  final C initialContext;
  final dynamic contextProvider;
  final dynamic contextNotifier;

  RiverpodStateManager({
    required this.initialContext,
    required this.contextProvider,
    required this.contextNotifier,
  });

  @override
  Widget wrap(Widget child) {
    // RiverpodStateManager doesn't need wrapping because ProviderScope
    // is added by the user at the root. This just returns the child as-is.
    return child;
  }

  @override
  void updateContext(C newContext) {
    throw UnsupportedError(
      'RiverpodStateManager requires access to WidgetRef to update context. '
      'Inside a ConsumerWidget, use: '
      'ref.read(manager.contextProvider.notifier).state = newContext',
    );
  }

  @override
  C getContext() {
    throw UnsupportedError(
      'RiverpodStateManager requires access to WidgetRef to read context. '
      'Inside a ConsumerWidget, use: '
      'ref.watch(manager.contextProvider)',
    );
  }
}

/// Factory function to create a RiverpodStateManager.
/// This helps with type inference when creating the manager.
///
/// Usage:
/// ```dart
/// final manager = createRiverpodStateManager<AppContext>(initialContext);
/// ```
///
/// Note: This is a simple factory. For actual usage with Riverpod,
/// consider creating the StateNotifierProvider in your own code
/// and passing context through ref.watch() in consumer widgets.
RiverpodStateManager<C> createRiverpodStateManager<C>(C initialContext) {
  // This is a template - actual implementation requires flutter_riverpod
  // and should be created like:
  // final contextProvider = StateNotifierProvider<ContextNotifier<C>, C>(
  //   (ref) => ContextNotifier<C>(initialContext),
  // );
  throw UnimplementedError(
    'To use RiverpodStateManager, add flutter_riverpod to pubspec.yaml '
    'and create the provider in your code. See documentation above.',
  );
}
