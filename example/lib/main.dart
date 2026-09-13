import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flaggly_feature_flags/flaggly_feature_flags.dart';

/// Feature flags for the example app
enum AppFeatures {
  /// Shown only on Android
  androidOnly,

  /// Shown only on iOS
  iosOnly,

  /// Shown when app version is >= 2.0
  versionCheck,

  /// Shown when counter reaches 5
  counterMilestone,

  /// Shown after timer expires (async feature)
  timerExpired,
}

/// Custom context with app-specific properties
class AppContext extends DefaultFeatureFlagContext {
  /// Random app version (simulated)
  final double simVersion;

  /// Current counter value
  final int counter;

  /// Whether async timer has expired
  final bool timerExpired;

  AppContext({
    required this.simVersion,
    required this.counter,
    required this.timerExpired,
    super.isDebugMode = false,
  });

  /// Create a copy with updated fields
  AppContext copyWithValues({
    double? simVersion,
    int? counter,
    bool? timerExpired,
  }) {
    return AppContext(
      simVersion: simVersion ?? this.simVersion,
      counter: counter ?? this.counter,
      timerExpired: timerExpired ?? this.timerExpired,
      isDebugMode: isDebugMode,
    );
  }

  @override
  String toString() =>
      'AppContext(version: $simVersion, counter: $counter, timerExpired: $timerExpired, isAndroid: $isAndroid, isIOS: $isIOS)';
}

late Flaggly<AppFeatures, AppContext> appKit;

// Convenient shortcuts for widget creation (optional but recommended)
// Uncomment these at the top of your app to use shorter names in build methods:
// final featureFlagWidget = appKit.createWidget;
// final featureFlagWidgetBuilder = appKit.createWidgetBuilder;

void main() {
  // Create initial context
  final appVersion = DateTime.now().second % 2 == 0 ? 1.5 : 2.5;
  final initialContext = AppContext(
    simVersion: appVersion,
    counter: 0,
    timerExpired: false,
  );

  // Create kit
  appKit = Flaggly<AppFeatures, AppContext>(
    evaluate: (feature, ctx, param) {
      return switch (feature) {
        AppFeatures.androidOnly => ctx.isAndroid,
        AppFeatures.iosOnly => ctx.isIOS,
        AppFeatures.versionCheck => ctx.simVersion >= 2.0,
        AppFeatures.counterMilestone => ctx.counter >= 5,
        AppFeatures.timerExpired => ctx.timerExpired,
      };
    },
    initialContext: initialContext,
    features: AppFeatures.values,
  );

  // Wrap app with state manager
  runApp(appKit.stateManager.wrap(const FeatureFlagsExampleApp()));
}

class FeatureFlagsExampleApp extends StatelessWidget {
  const FeatureFlagsExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Feature Flags Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int counter = 0;
  Timer? timer;

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _incrementCounter() {
    setState(() {
      counter++;
      // Update context in kit - will trigger rebuilds for all widgets
      appKit.updateContextValues((ctx) => ctx.copyWithValues(counter: counter));
    });
  }

  void _startTimer() {
    // Start a 3-second timer
    timer = Timer(const Duration(seconds: 3), () {
      // Update context - feature becomes visible
      appKit.updateContextValues((ctx) => ctx.copyWithValues(timerExpired: true));
      _showSnackBar('Timer expired! Async feature is now visible.');
    });

    _showSnackBar('Timer started (3 seconds)...');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Builder(builder: (context) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Feature Flags Demo'),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Context Display Card
              _ContextCard(),
              const SizedBox(height: 24),

              // Platform Features
              const Text(
                'Platform Features',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              appKit.createWidget(
                features: [AppFeatures.androidOnly],
                child: _FeatureCard(
                  title: '📱 Android Only',
                  description: 'This only appears on Android devices',
                  icon: Icons.android,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 12),
              appKit.createWidget(
                features: [AppFeatures.iosOnly],
                child: _FeatureCard(
                  title: '🍎 iOS Only',
                  description: 'This only appears on iOS devices',
                  icon: Icons.apple,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 24),

              // Version Feature
              const Text(
                'Version Check',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              appKit.createWidget(
                features: [AppFeatures.versionCheck],
                child: _FeatureCard(
                  title: '🚀 Version 2.0+ Feature',
                  description:
                      'This only appears when app version is 2.0 or higher',
                  icon: Icons.star,
                  color: Colors.amber,
                ),
                fallback: _FeatureCard(
                  title: '📦 Upgrade Required',
                  description: 'This feature requires app version 2.0+',
                  icon: Icons.lock,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 24),

              // Counter Feature
              const Text(
                'Counter-Based Feature',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _CounterSection(
                counter: counter,
                onIncrement: _incrementCounter,
              ),
              const SizedBox(height: 24),

              // Async/Timer Feature
              const Text(
                'Async Feature (Timer)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              appKit.createWidget(
                features: [AppFeatures.timerExpired],
                child: _FeatureCard(
                  title: '⏰ Timer Expired!',
                  description:
                      'This appeared after the timer expired and context was updated',
                  icon: Icons.check_circle,
                  color: Colors.green,
                ),
                fallback: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    onPressed: _startTimer,
                    icon: const Icon(Icons.timer),
                    label: const Text('Start 3-Second Timer'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Feature Summary
              _FeatureSummary(),
            ],
          ),
        ),
      );
    });
  }
}

/// Displays current context values
class _ContextCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    try {
      final ctx = appKit.getContext();
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Current Context',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _ContextRow(label: 'Platform', value: ctx.isAndroid ? 'Android' : 'iOS'),
              _ContextRow(label: 'App Version', value: '${ctx.simVersion}'),
              _ContextRow(label: 'Counter', value: '${ctx.counter}'),
              _ContextRow(
                label: 'Timer Expired',
                value: ctx.timerExpired ? '✓ Yes' : '✗ No',
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text('Error in ContextCard:'),
              Text(e.toString()),
            ],
          ),
        ),
      );
    }
  }
}

/// Single row in context display
class _ContextRow extends StatelessWidget {
  final String label;
  final String value;

  const _ContextRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

/// Feature card display
class _FeatureCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const _FeatureCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color.withAlpha(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Counter section with feature flag integration
class _CounterSection extends StatelessWidget {
  final int counter;
  final VoidCallback onIncrement;

  const _CounterSection({
    required this.counter,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text(
                  'Counter Value:',
                  style: TextStyle(fontSize: 14),
                ),
                Text(
                  '$counter',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: onIncrement,
                  icon: const Icon(Icons.add),
                  label: const Text('Increment'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Feature appears when counter >= 5
        appKit.createWidget(
          features: [AppFeatures.counterMilestone],
          child: _FeatureCard(
            title: '🎉 Milestone Reached!',
            description: 'You reached counter value 5!',
            icon: Icons.celebration,
            color: Colors.purple,
          ),
          fallback: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Increment to 5 to unlock a feature (${counter < 5 ? '${5 - counter} more' : 'unlocked'})',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shows all feature states
class _FeatureSummary extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    try {
      final results = appKit.evaluateAll();

      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Feature Summary',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              for (final feature in AppFeatures.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(feature.name),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (results[feature] ?? false) ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          (results[feature] ?? false) ? '✓ Enabled' : '✗ Disabled',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    } catch (e) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text('Error in FeatureSummary:'),
              Text(e.toString()),
            ],
          ),
        ),
      );
    }
  }
}
