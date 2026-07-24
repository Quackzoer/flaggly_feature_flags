# Flaggly Feature Flags

A type-safe, framework-agnostic feature flag library for Flutter with pluggable state management. Evaluate feature flags against context with zero runtime overhead, and keep your code clean with a single entry point.

**Key features:**
- ✅ **Type-safe** - Full type safety for features and context at compile time
- ✅ **Parameterized features** - Support for features with parameters (e.g., `isVersionHigherThan(5)`)
- ✅ **Framework-agnostic** - Works with InheritedWidget (default), Riverpod, Provider, or any state manager
- ✅ **Single entry point** - Use `kit` for everything; no need to know about state managers
- ✅ **Context management** - Global context with automatic rebuilds on updates
- ✅ **Flexible requirements** - Support for `all()`, `any()`, `some(n)`, and custom logic
- ✅ **Widget support** - Conditional rendering with `FeatureWidget` and `FeatureWidgetBuilder`
- ✅ **Zero boilerplate** - Pre-typed kits eliminate generic type parameters

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  flaggly_feature_flags: ^0.0.1
```

For Riverpod state management (optional):
```yaml
dependencies:
  flaggly_feature_flags: ^0.0.1
  flutter_riverpod: ^3.3.2
```

## Quick Start

### 1. Define Features & Context

```dart
enum MyFeatures { isPremium, isAdmin, isVersionHigherThan }

class AppContext extends DefaultFeatureFlagContext {
  final User user;
  final double appVersion;

  AppContext({
    required this.user,
    required this.appVersion,
    super.isDebugMode = false,
  });

  AppContext copyWithValues({
    User? user,
    double? appVersion,
  }) => AppContext(
    user: user ?? this.user,
    appVersion: appVersion ?? this.appVersion,
    isDebugMode: isDebugMode,
  );
}

class User {
  final String id;
  final String name;
  final bool isPremium;
  final bool isAdmin;

  User({
    required this.id,
    required this.name,
    required this.isPremium,
    required this.isAdmin,
  });
}
```

### 2. Create the Kit (Single Entry Point)

**Simple approach:**
```dart
final kit = FeatureFlagKit<MyFeatures, AppContext>(
  evaluate: (feature, ctx, param) {
    return switch (feature) {
      MyFeatures.isPremium => ctx.user.isPremium,
      MyFeatures.isAdmin => ctx.user.isAdmin,
      MyFeatures.isVersionHigherThan => ctx.appVersion >= (param as int? ?? 0),
    };
  },
  initialContext: AppContext(...),
  features: MyFeatures.values,
);
```

**Better approach: Extract evaluators for reusability & testability**
```dart
// Define typed evaluators
typedef FeatureEvaluator = bool Function(AppContext context, dynamic param);

bool _evaluateAdminFeature(AppContext ctx, dynamic _) => ctx.user.isAdmin;
bool _evaluatePremiumFeature(AppContext ctx, dynamic _) => ctx.user.isPremium;
bool _evaluateVersionFeature(AppContext ctx, dynamic param) => 
  ctx.appVersion >= (param as int? ?? 0);

// Use them in the kit
final kit = FeatureFlagKit<MyFeatures, AppContext>(
  evaluate: (feature, ctx, param) {
    return switch (feature) {
      MyFeatures.isAdmin => _evaluateAdminFeature(ctx, param),
      MyFeatures.isPremium => _evaluatePremiumFeature(ctx, param),
      MyFeatures.isVersionHigherThan => _evaluateVersionFeature(ctx, param),
    };
  },
  initialContext: AppContext(...),
  features: MyFeatures.values,
);
```

**Benefits of extracted evaluators:**
- ✨ Each feature's logic is testable independently
- ✨ Evaluators can be reused across multiple features
- ✨ Easier to maintain and debug
- ✨ Compose with other functions

See `example/lib/main_with_evaluators.dart` for a complete working example using this pattern.

### 3. Wrap Your App

```dart
void main() {
  runApp(kit.stateManager.wrap(MyApp()));
}
```

### 4. Use in Your App

```dart
// Simple check
if (kit.isEnabled([MyFeatures.isPremium])) {
  print('User is premium');
}

// Parameterized features
if (kit.isEnabled([MyFeatures.isVersionHigherThan.withParam(2)])) {
  print('App version is 2.0+');
}

// Update context
kit.updateContextValues((ctx) => ctx.copyWithValues(appVersion: 3.0));

// Conditional widget
kit.createWidget(
  features: [MyFeatures.isPremium],
  child: const Text('Premium Content'),
);
```

## Parameterized Features

Features can accept parameters for flexible evaluation:

```dart
// Define parameterized features
enum Features { minVersion, maxUsers, regionAllowed }

// Evaluate with parameters
kit.isEnabled([
  Features.minVersion.withParam(2),
  Features.regionAllowed.withParam('US'),
]);

// Can be called like functions too
kit.isEnabled([
  Features.minVersion.withParam(2),  // explicit
  Features.minVersion().withParam(2), // or without first
]);
```

## Context Updates

### Simple Update

```dart
// Update specific fields without boilerplate
kit.updateContextValues((ctx) => ctx.copyWithValues(
  appVersion: 2.5,
));
```

### Full Update

```dart
kit.updateContext(newContext);
```

## State Management

### Default: InheritedWidget

No additional dependencies:

```dart
final kit = FeatureFlagKit<MyFeatures, AppContext>(
  evaluate: (feature, ctx, param) => ...,
  initialContext: appContext,
  features: MyFeatures.values,
);

runApp(kit.stateManager.wrap(MyApp()));
```

### Riverpod (Optional)

```dart
import 'package:flaggly_feature_flags/adapters/riverpod_state_manager.dart';

final kit = FeatureFlagKit<MyFeatures, AppContext>(
  evaluate: (feature, ctx, param) => ...,
  initialContext: initialContext,
  stateManager: RiverpodStateManager(initialContext),
  features: MyFeatures.values,
);

void main() {
  runApp(
    ProviderScope(
      child: kit.stateManager.wrap(MyApp()),
    ),
  );
}

// In ConsumerWidget
class MyWidget extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Riverpod will automatically watch for context changes
    final result = kit.evaluate([MyFeatures.isPremium]);
    return Text(result.summary);
  }
}
```

## Requirements

Combine multiple features:

```dart
// All (default)
kit.isEnabled(
  [MyFeatures.isPremium, MyFeatures.isAdmin],
  requirement: kit.requirement.all,
);

// Any
kit.isEnabled(
  [MyFeatures.isPremium, MyFeatures.isAdmin],
  requirement: kit.requirement.any,
);

// At least N
kit.isEnabled([...], requirement: kit.requirement.some(2));

// Custom
kit.isEnabled([...], requirement: kit.requirement.custom((results, ctx) {
  return results[MyFeatures.isPremium]! || ctx.user.isAdmin;
}));
```

## Conditional Widgets

### Direct Usage

```dart
// Show/hide with fallback
kit.createWidget(
  features: [MyFeatures.isPremium],
  child: const Text('Premium Only'),
  fallback: const Text('Standard'),
);

// Build different content based on flag
kit.createWidgetBuilder(
  features: [MyFeatures.isPremium],
  builder: (context, enabled) => Text(enabled ? 'Premium' : 'Basic'),
);

// Negate logic
kit.createWidget(
  features: [MyFeatures.isPremium],
  negate: true,
  child: const Text('Upgrade to Premium'),
);

// Multiple features with requirements
kit.createWidget(
  features: [MyFeatures.isPremium, MyFeatures.isAdmin],
  requirement: kit.requirement.all,
  child: const Text('Admin Premium Users Only'),
);
```

### Convenient Shortcuts (Recommended)

Create shortcuts to the most-used widget methods at the top level:

```dart
// Define once at the top of your file
final FeatureFlagWidget = appKit.createWidget;
final FeatureFlagWidgetBuilder = appKit.createWidgetBuilder;

// Now use them directly in build methods - much shorter!
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FeatureFlagWidget(
          features: [MyFeatures.isPremium],
          child: const Text('Premium Only'),
        ),
        
        FeatureFlagWidgetBuilder(
          features: [MyFeatures.isDarkMode],
          builder: (context, enabled) => Text(
            enabled ? 'Dark Theme' : 'Light Theme',
          ),
        ),
      ],
    );
  }
}
```

**Benefits:**
- ✨ Shorter, more readable code
- ✨ Less typing in build methods
- ✨ Variable names are more discoverable
- ✨ Works with IDE autocomplete

## Overrides

Override feature values (useful for testing):

```dart
kit.isEnabled(
  [MyFeatures.isPremium],
  overrides: {MyFeatures.isPremium: true},
);
```

## Context Override

Use specific context for one-off checks:

```dart
kit.isEnabled([MyFeatures.isPremium], context: testContext);
```

## Testing

```dart
void testPremiumFeature() {
  final testContext = AppContext(
    user: User(
      id: '1',
      name: 'Test',
      isPremium: true,
      isAdmin: false,
    ),
    appVersion: 2.5,
  );

  expect(
    kit.isEnabled([MyFeatures.isPremium], context: testContext),
    true,
  );
}
```

## DefaultFeatureFlagContext

Extend for automatic platform/runtime properties:

```dart
class AppContext extends DefaultFeatureFlagContext {
  final User user;
  final double appVersion;

  AppContext({
    required this.user,
    required this.appVersion,
    super.isDebugMode = false,
  });
}

// Automatically available:
// - isAndroid, isIOS, isWeb, isWindows, etc.
// - isDebugMode, isRelease
// - isDarkMode, locale, appVersion (empty, override to populate)
```

## API Reference

**FeatureFlagKit<T, C>**
- `bool isEnabled(List<dynamic> features, {C? context, ...})`
- `EvaluationResult<T> evaluate(List<dynamic> features, {C? context, ...})`
- `Map<T, bool> evaluateAll({C? context})`
- `Map<T, EvaluationResult<T>> evaluateAllDetailed({C? context})`
- `void updateContext(C newContext)`
- `void updateContextValues(C Function(C) builder)` - Helper for partial updates
- `C getContext()`
- `FeatureWidget<T, C> createWidget({...})`
- `FeatureWidgetBuilder<T, C> createWidgetBuilder({...})`

**Properties:**
- `FeatureEvaluator<T, C> evaluator`
- `FeatureFlagStateManager<C> stateManager`
- `FeatureRequirementFactory<T, C> requirement`

## Example App

See the `/example` directory for a complete working app demonstrating:
- Platform detection (Android/iOS)
- Version-based features
- Counter-based features (visible at threshold)
- Async/timer-based features (context updates triggering rebuilds)
- Feature summaries

Run with:
```bash
cd example
flutter run
```

## Best Practices

1. **Define features as enums** - Type-safe and discoverable
2. **Use `DefaultFeatureFlagContext`** - Get platform properties for free
3. **Use @freezed for context** - Automatic `copyWith()` generation
4. **Keep evaluation logic simple** - Complex logic belongs in requirements
5. **Use `updateContextValues()`** - Cleaner than `getContext().copyWith()` 
6. **Test with context override** - Pass test contexts to kit methods
7. **Choose state manager wisely** - InheritedWidget for simple apps, Riverpod for reactive apps
8. **Use parameterized features** - For flexible, reusable feature checks

## License

MIT
