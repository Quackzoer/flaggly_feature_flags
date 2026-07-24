# Flaggly Feature Flags

A type-safe, framework-agnostic feature flag library for Flutter with pluggable state management. Evaluate feature flags against context with zero runtime overhead, and keep your code clean with a single entry point.

**Key features:**
- ✅ **Type-safe** - Full type safety for features and context at compile time
- ✅ **Framework-agnostic** - Works with InheritedWidget (default), Riverpod, Provider, or any state manager
- ✅ **Single entry point** - Use `kit` for everything; no need to know about state managers
- ✅ **Context management** - Global context with partial updates via `copyWith()`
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
enum MyFeatures { isPremium, isAdmin, betaFeatures }

class AppContext {
  final User user;
  final String region;
  final bool isDarkMode;

  AppContext({
    required this.user,
    required this.region,
    this.isDarkMode = false,
  });

  AppContext copyWith({
    User? user,
    String? region,
    bool? isDarkMode,
  }) => AppContext(
    user: user ?? this.user,
    region: region ?? this.region,
    isDarkMode: isDarkMode ?? this.isDarkMode,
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

```dart
final kit = FeatureFlagKit<MyFeatures, AppContext>(
  definitions: {
    MyFeatures.isPremium: (ctx) => ctx.user.isPremium,
    MyFeatures.isAdmin: (ctx) => ctx.user.isAdmin,
    MyFeatures.betaFeatures: (ctx) => ctx.user.isPremium && ctx.isDarkMode,
  },
  initialContext: AppContext(
    user: User(
      id: '123',
      name: 'John',
      isPremium: true,
      isAdmin: false,
    ),
    region: 'US',
  ),
);
```

### 3. Wrap Your App

```dart
void main() {
  runApp(kit.stateManager.wrap(MyApp()));
}
```

### 4. Use in Your App

```dart
if (kit.isEnabled([MyFeatures.isPremium])) {
  print('User is premium');
}

kit.updateContext(kit.getContext().copyWith(isDarkMode: true));

kit.createWidget(
  features: [MyFeatures.isPremium],
  child: const Text('Premium Content'),
);
```

## State Management

### Default: InheritedWidget

No additional dependencies:

```dart
final kit = FeatureFlagKit<MyFeatures, AppContext>(
  definitions: {...},
  initialContext: appContext,
);

runApp(kit.stateManager.wrap(MyApp()));
```

### Riverpod (Optional)

```dart
import 'package:flaggly_feature_flags/adapters/riverpod_state_manager.dart';

final contextManager = createRiverpodContextManager<AppContext>(initialContext);

final kit = FeatureFlagKit<MyFeatures, AppContext>(
  definitions: {...},
  initialContext: initialContext,
  stateManager: contextManager,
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
    final ctx = ref.watch(contextManager.contextProvider);
    return kit.createWidget(
      features: [MyFeatures.isPremium],
      child: Text('Region: ${ctx.region}'),
    );
  }
}

// Update context
class SettingsButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton(
      onPressed: () {
        final current = ref.read(contextManager.contextProvider);
        ref.read(contextManager.contextProvider.notifier)
          .updateContext(current.copyWith(isDarkMode: true));
      },
      child: const Text('Toggle Dark Mode'),
    );
  }
}
```

## Requirements

Combine multiple features:

```dart
// All (default)
kit.isEnabled([MyFeatures.isPremium, MyFeatures.isAdmin], requirement: kit.requirement.all);

// Any
kit.isEnabled([MyFeatures.isPremium, MyFeatures.isAdmin], requirement: kit.requirement.any);

// At least N
kit.isEnabled([...], requirement: kit.requirement.some(2));

// Custom
kit.isEnabled([...], requirement: kit.requirement.custom((results, ctx) {
  return results['isPremium']! || ctx.user.isAdmin;
}));
```

## Conditional Widgets

```dart
// Show/hide
kit.createWidget(
  features: [MyFeatures.isPremium],
  child: const Text('Premium Only'),
  fallback: const Text('Standard'),
);

// Build different content
kit.createWidgetBuilder(
  features: [MyFeatures.isDarkMode],
  builder: (context, enabled) => Text(enabled ? 'Dark' : 'Light'),
);

// Negate
kit.createWidget(
  features: [MyFeatures.isPremium],
  negate: true,
  child: const Text('Upgrade to Premium'),
);
```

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
    user: User(id: '1', name: 'Test', isPremium: true, isAdmin: false),
    region: 'US',
  );

  expect(
    kit.isEnabled([MyFeatures.isPremium], context: testContext),
    true,
  );
}
```

## DefaultFeatureFlagContext

Use for platform/runtime properties:

```dart
class AppContext extends DefaultFeatureFlagContext {
  final User user;

  AppContext({
    required this.user,
    super.isDebugMode = false,
  });
}

// Automatically available:
// - isAndroid, isIOS, isWeb
// - isDebugMode, isRelease
// - isDarkMode, locale, appVersion
```

## API Reference

**FeatureFlagKit<T, C>**
- `bool isEnabled(List<T> features, {C? context, ...})`
- `EvaluationResult<T> evaluate(List<T> features, {C? context, ...})`
- `Map<T, bool> evaluateAll({C? context})`
- `Map<T, EvaluationResult<T>> evaluateAllDetailed({C? context})`
- `void updateContext(C newContext)`
- `C getContext()`
- `FeatureWidget<T, C> createWidget({...})`
- `FeatureWidgetBuilder<T, C> createWidgetBuilder({...})`

**Properties:**
- `FeatureEvaluator<T, C> evaluator`
- `FeatureFlagStateManager<C> stateManager`
- `FeatureRequirementFactory<T, C> requirement`

## Best Practices

1. Define features as enums
2. Use @freezed for context (automatic copyWith)
3. Keep definitions simple
4. Use requirements for complex logic
5. Test with context override
6. Use InheritedWidget for simple apps, Riverpod for reactive apps

## License

MIT
