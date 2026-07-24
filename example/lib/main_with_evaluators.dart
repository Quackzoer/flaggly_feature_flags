import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flaggly_feature_flags/flaggly_feature_flags.dart';

/// Feature flags for the example app
enum AppFeatures {
  androidOnly,
  iosOnly,
  versionCheck,
  counterMilestone,
  timerExpired,
}

/// Custom context with app-specific properties
class AppContext extends DefaultFeatureFlagContext {
  final double simVersion;
  final int counter;
  final bool timerExpired;

  AppContext({
    required this.simVersion,
    required this.counter,
    required this.timerExpired,
    super.isDebugMode = false,
  });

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
}

// ============================================================================
// Feature Evaluators - Extracted for clarity and testability
// ============================================================================

/// Type alias for feature evaluation functions
typedef FeatureEvaluator = bool Function(AppContext context, dynamic param);

/// Evaluate if device is Android
bool _evaluateAndroidOnly(AppContext ctx, dynamic _) => ctx.isAndroid;

/// Evaluate if device is iOS
bool _evaluateIosOnly(AppContext ctx, dynamic _) => ctx.isIOS;

/// Evaluate if app version is >= 2.0
bool _evaluateVersionCheck(AppContext ctx, dynamic _) => ctx.simVersion >= 2.0;

/// Evaluate if counter has reached milestone (5)
bool _evaluateCounterMilestone(AppContext ctx, dynamic _) => ctx.counter >= 5;

/// Evaluate if async timer has expired
bool _evaluateTimerExpired(AppContext ctx, dynamic _) => ctx.timerExpired;

// ============================================================================
// Feature Evaluation Factory - Maps features to evaluators
// ============================================================================

class FeatureEvaluatorFactory {
  static FeatureEvaluator get(AppFeatures feature) {
    return switch (feature) {
      AppFeatures.androidOnly => _evaluateAndroidOnly,
      AppFeatures.iosOnly => _evaluateIosOnly,
      AppFeatures.versionCheck => _evaluateVersionCheck,
      AppFeatures.counterMilestone => _evaluateCounterMilestone,
      AppFeatures.timerExpired => _evaluateTimerExpired,
    };
  }
}

// ============================================================================
// Kit Setup
// ============================================================================

late FeatureFlagKit<AppFeatures, AppContext> appKit;

void main() {
  // Create initial context
  final appVersion = DateTime.now().second % 2 == 0 ? 1.5 : 2.5;
  final initialContext = AppContext(
    simVersion: appVersion,
    counter: 0,
    timerExpired: false,
  );

  // Create kit with extracted evaluators
  appKit = FeatureFlagKit<AppFeatures, AppContext>(
    evaluate: (feature, ctx, param) {
      final evaluator = FeatureEvaluatorFactory.get(feature);
      return evaluator(ctx, param);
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
      title: 'Feature Flags Demo (with Evaluators)',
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
      appKit.updateContextValues((ctx) => ctx.copyWithValues(counter: counter));
    });
  }

  void _startTimer() {
    timer = Timer(const Duration(seconds: 3), () {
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
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Feature Flags Demo'),
              Text(
                'Extracted evaluator functions',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
              ),
            ],
          ),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _ContextCard(),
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
                  description: 'Uses _evaluateAndroidOnly()',
                  icon: Icons.android,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 12),
              appKit.createWidget(
                features: [AppFeatures.iosOnly],
                child: _FeatureCard(
                  title: '🍎 iOS Only',
                  description: 'Uses _evaluateIosOnly()',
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
                  description: 'Uses _evaluateVersionCheck()',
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
                  description: 'Uses _evaluateTimerExpired()',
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

              // Info Card
              Card(
                color: Colors.blue.withAlpha(20),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '💡 About This Example',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'This example demonstrates using extracted evaluator functions '
                        'for better code organization and testability.',
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Each feature has its own _evaluate* function that can be:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('✓ Tested independently'),
                            Text('✓ Reused in multiple features'),
                            Text('✓ Composed with other functions'),
                            Text('✓ Easier to maintain and debug'),
                          ],
                        ),
                      ),
                    ],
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

class _ContextCard extends StatefulWidget {
  const _ContextCard();

  @override
  State<_ContextCard> createState() => _ContextCardState();
}

class _ContextCardState extends State<_ContextCard> {
  late AppContext ctx;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ctx = appKit.getContext();
  }

  @override
  Widget build(BuildContext context) {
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
  }
}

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
        appKit.createWidget(
          features: [AppFeatures.counterMilestone],
          child: _FeatureCard(
            title: '🎉 Milestone Reached!',
            description: 'You reached counter value 5! (Uses _evaluateCounterMilestone)',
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

class _FeatureSummary extends StatefulWidget {
  @override
  State<_FeatureSummary> createState() => _FeatureSummaryState();
}

class _FeatureSummaryState extends State<_FeatureSummary> {
  late Map<AppFeatures, bool> results;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ctx = appKit.getContext();
    results = appKit.evaluateAll(context: ctx);
  }

  @override
  Widget build(BuildContext context) {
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
  }
}
