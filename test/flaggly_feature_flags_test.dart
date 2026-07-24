import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flaggly_feature_flags/flaggly_feature_flags.dart';

void main() {
  group('EvaluationResult', () {
    test('creates with all required fields', () {
      final result = EvaluationResult<String>(
        enabled: true,
        results: {'feature1': true, 'feature2': false},
        summary: 'Test summary',
      );

      expect(result.enabled, true);
      expect(result.isEnabled, true);
      expect(result.results, {'feature1': true, 'feature2': false});
      expect(result.summary, 'Test summary');
    });

    test('toString returns formatted string', () {
      final result = EvaluationResult<String>(
        enabled: false,
        results: {},
        summary: 'Feature disabled',
      );

      expect(result.toString(), contains('EvaluationResult'));
      expect(result.toString(), contains('false'));
      expect(result.toString(), contains('Feature disabled'));
    });

    test('toMap returns dictionary representation', () {
      final result = EvaluationResult<int>(
        enabled: true,
        results: {1: true, 2: false},
        summary: 'Mixed results',
      );

      final map = result.toMap();
      expect(map['enabled'], true);
      expect(map['summary'], 'Mixed results');
      expect(map.containsKey('results'), true);
    });
  });

  group('FeatureRequirement', () {
    test('all() requires all features to be true', () {
      final requirement = FeatureRequirement.all();

      expect(requirement.evaluate({'a': true, 'b': true}, 'ctx'), true);
      expect(requirement.evaluate({'a': true, 'b': false}, 'ctx'), false);
      expect(requirement.evaluate({'a': false}, 'ctx'), false);
      expect(requirement.evaluate({}, 'ctx'), true); // Empty = all true
    });

    test('any() requires any feature to be true', () {
      final requirement = FeatureRequirement.any();

      expect(requirement.evaluate({'a': true, 'b': false}, 'ctx'), true);
      expect(requirement.evaluate({'a': false, 'b': true}, 'ctx'), true);
      expect(requirement.evaluate({'a': false, 'b': false}, 'ctx'), false);
      expect(requirement.evaluate({}, 'ctx'), false); // Empty = no true
    });

    test('some() requires N features to be true', () {
      final requirement = FeatureRequirement.some(2);

      expect(requirement.evaluate({'a': true, 'b': true}, 'ctx'), true);
      expect(requirement.evaluate({'a': true, 'b': true, 'c': false}, 'ctx'), true);
      expect(requirement.evaluate({'a': true, 'b': false, 'c': false}, 'ctx'), false);
      expect(requirement.evaluate({'a': false}, 'ctx'), false);
    });

    test('custom() uses provided logic', () {
      final requirement = FeatureRequirement.custom(
        (results, ctx) => (results['a'] ?? false) || ctx == 'admin',
      );

      expect(requirement.evaluate({'a': true}, 'user'), true);
      expect(requirement.evaluate({'a': false}, 'admin'), true);
      expect(requirement.evaluate({'a': false}, 'user'), false);
    });
  });

  group('FeatureEvaluator', () {
    late FeatureEvaluator<String, Map<String, dynamic>> evaluator;

    setUp(() {
      evaluator = FeatureEvaluator<String, Map<String, dynamic>>(
        definitions: {
          'premium': (ctx) => ctx['isPremium'] as bool,
          'admin': (ctx) => ctx['isAdmin'] as bool,
          'betaTester': (ctx) => ctx['betaTester'] as bool,
        },
      );
    });

    test('evaluate returns detailed result for single feature', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': false};
      final result = evaluator.evaluate(['premium'], context: ctx);

      expect(result.enabled, true);
      expect(result.results['premium'], true);
      expect(result.summary, contains('enabled'));
    });

    test('evaluate returns false when feature is disabled', () {
      final ctx = {'isPremium': false, 'isAdmin': false, 'betaTester': false};
      final result = evaluator.evaluate(['premium'], context: ctx);

      expect(result.enabled, false);
      expect(result.summary, contains('disabled'));
    });

    test('evaluate with multiple features and all() requirement', () {
      final ctx = {'isPremium': true, 'isAdmin': true, 'betaTester': false};
      final result = evaluator.evaluate(
        ['premium', 'admin'],
        context: ctx,
        requirement: FeatureRequirement.all(),
      );

      expect(result.enabled, true);
      expect(result.results['premium'], true);
      expect(result.results['admin'], true);
    });

    test('evaluate with multiple features and any() requirement', () {
      final ctx = {'isPremium': false, 'isAdmin': true, 'betaTester': false};
      final result = evaluator.evaluate(
        ['premium', 'admin'],
        context: ctx,
        requirement: FeatureRequirement.any(),
      );

      expect(result.enabled, true);
      expect(result.results['premium'], false);
      expect(result.results['admin'], true);
    });

    test('evaluate with negate flag inverts result', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': false};
      final result = evaluator.evaluate(
        ['premium'],
        context: ctx,
        negate: true,
      );

      expect(result.enabled, false);
    });

    test('evaluate with overrides takes priority', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': false};
      final result = evaluator.evaluate(
        ['premium', 'admin'],
        context: ctx,
        overrides: {'premium': false},
        requirement: FeatureRequirement.any(),
      );

      expect(result.results['premium'], false); // Overridden
      expect(result.results['admin'], false);
      expect(result.enabled, false);
    });

    test('evaluate with empty features list', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': false};
      final result = evaluator.evaluate([], context: ctx);

      expect(result.enabled, true);
      expect(result.results.isEmpty, true);
    });

    test('isEnabled returns simple boolean', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': false};

      expect(evaluator.isEnabled(['premium'], context: ctx), true);
      expect(evaluator.isEnabled(['admin'], context: ctx), false);
    });

    test('evaluateAll evaluates all features', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final results = evaluator.evaluateAll(context: ctx);

      expect(results['premium'], true);
      expect(results['admin'], false);
      expect(results['betaTester'], true);
      expect(results.length, 3);
    });

    test('evaluateAllDetailed returns detailed results for all features', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final results = evaluator.evaluateAllDetailed(context: ctx);

      expect(results['premium']!.enabled, true);
      expect(results['admin']!.enabled, false);
      expect(results['betaTester']!.enabled, true);
    });

    test('throws StateError when context is required but not provided', () {
      final evaluatorNoDefault = FeatureEvaluator<String, Map<String, dynamic>>(
        definitions: {
          'feature': (ctx) => ctx['value'] as bool,
        },
      );

      expect(
        () => evaluatorNoDefault.evaluate(['feature']),
        throwsStateError,
      );
    });

    test('uses defaultContext when context not provided', () {
      final defaultCtx = {'isPremium': true, 'isAdmin': false, 'betaTester': false};
      final evaluatorWithDefault = FeatureEvaluator<String, Map<String, dynamic>>(
        definitions: {
          'premium': (ctx) => ctx['isPremium'] as bool,
        },
        defaultContext: defaultCtx,
      );

      final result = evaluatorWithDefault.evaluate(['premium']);
      expect(result.enabled, true);
    });

    test('withOverrides creates new evaluator with additional definitions', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': false};
      final newEvaluator = evaluator.withOverrides({
        'premium': (ctx) => false, // Override
        'newFeature': (ctx) => true,
      });

      expect(newEvaluator.evaluate(['premium'], context: ctx).enabled, false);
      expect(newEvaluator.evaluate(['newFeature'], context: ctx).enabled, true);
    });

    test('withDefaultContext creates new evaluator with different default', () {
      final newCtx = {'isPremium': true, 'isAdmin': true, 'betaTester': true};
      final newEvaluator = evaluator.withDefaultContext(newCtx);

      final result = newEvaluator.evaluate(['admin']);
      expect(result.enabled, true);
    });

    test('handles definition returning null gracefully', () {
      final evaluatorWithNull = FeatureEvaluator<String, Map<String, dynamic>>(
        definitions: {
          'feature': (ctx) => (ctx['value']),
        },
      );

      final ctx = {'value': null};
      final result = evaluatorWithNull.evaluate(['feature'], context: ctx);
      expect(result.enabled, false); // Null defaults to false
    });

    test('handles definition throwing exception', () {
      final evaluatorWithThrow = FeatureEvaluator<String, Map<String, dynamic>>(
        definitions: {
          'feature': (ctx) => throw Exception('Error in definition'),
        },
      );

      final result = evaluatorWithThrow.evaluate(['feature'], context: {});
      expect(result.enabled, false); // Exception defaults to false
    });
  });

  group('FeatureFlagKit', () {
    late FeatureFlagKit<String, Map<String, dynamic>> kit;

    setUp(() {
      kit = FeatureFlagKit<String, Map<String, dynamic>>(
        definitions: {
          'premium': (ctx) => ctx['isPremium'] as bool,
          'admin': (ctx) => ctx['isAdmin'] as bool,
          'betaTester': (ctx) => ctx['betaTester'] as bool,
        },
        initialContext: {'isPremium': true, 'isAdmin': false, 'betaTester': true},
      );
    });

    test('creates with evaluator initialized', () {
      expect(kit.evaluator, isNotNull);
      expect(kit.stateManager, isNotNull);
      expect(kit.requirement, isNotNull);
    });

    test('evaluate delegates to evaluator', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final result = kit.evaluate(['premium'], context: ctx);
      expect(result.enabled, true);
    });

    test('isEnabled returns boolean', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      expect(kit.isEnabled(['premium'], context: ctx), true);
      expect(kit.isEnabled(['admin'], context: ctx), false);
    });

    test('evaluateAll returns all features', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final results = kit.evaluateAll(context: ctx);
      expect(results.length, 3);
      expect(results['premium'], true);
      expect(results['admin'], false);
      expect(results['betaTester'], true);
    });

    test('evaluateAllDetailed returns detailed results', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final results = kit.evaluateAllDetailed(context: ctx);
      expect(results['premium']!.enabled, true);
      expect(results['admin']!.enabled, false);
    });

    test('requirement.all pre-typed factory', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final req = kit.requirement.all;
      final result = kit.evaluate(
        ['premium', 'admin'],
        context: ctx,
        requirement: req,
      );
      expect(result.enabled, false); // admin is false
    });

    test('requirement.any pre-typed factory', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final req = kit.requirement.any;
      final result = kit.evaluate(
        ['premium', 'admin'],
        context: ctx,
        requirement: req,
      );
      expect(result.enabled, true); // premium is true
    });

    test('requirement.some pre-typed factory', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final req = kit.requirement.some(2);
      final result = kit.evaluate(
        ['premium', 'admin', 'betaTester'],
        context: ctx,
        requirement: req,
      );
      expect(result.enabled, true); // 2 features are true
    });

    test('requirement.custom pre-typed factory', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      final req = kit.requirement.custom((results, ctx) {
        return (results['admin'] ?? false) || (results['betaTester'] ?? false);
      });
      final result = kit.evaluate(
        ['admin', 'betaTester'],
        context: ctx,
        requirement: req,
      );
      expect(result.enabled, true);
    });

    test('createWidget creates FeatureWidget with pre-typed params', () {
      final widget = kit.createWidget(
        features: ['premium'],
        child: const Text('Premium'),
      );

      expect(widget, isA<FeatureWidget>());
      expect(widget.features, ['premium']);
    });

    test('createWidgetBuilder creates FeatureWidgetBuilder', () {
      final widget = kit.createWidgetBuilder(
        features: ['premium'],
        builder: (context, enabled) => Text(enabled ? 'Yes' : 'No'),
      );

      expect(widget, isA<FeatureWidgetBuilder>());
    });

    test('supports multiple features with different requirements', () {
      final ctx = {'isPremium': true, 'isAdmin': false, 'betaTester': true};
      expect(
        kit.evaluate(['premium', 'admin'], context: ctx, requirement: kit.requirement.all).enabled,
        false,
      );
      expect(
        kit.evaluate(['premium', 'admin'], context: ctx, requirement: kit.requirement.any).enabled,
        true,
      );
    });
  });

  group('FeatureWidget', () {
    test('creates widget with all required properties', () {
      final evaluator = FeatureEvaluator<String, String>(
        definitions: {'feature': (ctx) => true},
        defaultContext: 'test',
      );
      final stateManager = InheritedWidgetStateManager('test');

      final widget = FeatureWidget<String, String>(
        features: ['feature'],
        evaluator: evaluator,
        stateManager: stateManager,
        requirement: FeatureRequirement.all(),
        fallback: const Text('Fallback'),
        negate: false,
        child: const Text('Child'),
      );

      expect(widget.features, ['feature']);
      expect(widget.child, isA<Text>());
      expect(widget.fallback, isA<Text>());
      expect(widget.negate, false);
    });

    test('widget configuration persists', () {
      final evaluator = FeatureEvaluator<String, String>(
        definitions: {'premium': (ctx) => ctx == 'admin'},
        defaultContext: 'admin',
      );
      final stateManager = InheritedWidgetStateManager('admin');

      final widget = FeatureWidget<String, String>(
        features: ['premium'],
        evaluator: evaluator,
        stateManager: stateManager,
        negate: true,
        overrides: {'premium': true},
        child: const Text('Premium Content'),
      );

      expect(widget.negate, true);
      expect(widget.overrides, {'premium': true});
    });
  });

  group('FeatureWidgetBuilder', () {
    test('creates widget with all required properties', () {
      final evaluator = FeatureEvaluator<String, String>(
        definitions: {'feature': (ctx) => true},
        defaultContext: 'test',
      );
      final stateManager = InheritedWidgetStateManager('test');

      final widget = FeatureWidgetBuilder<String, String>(
        features: ['feature'],
        evaluator: evaluator,
        stateManager: stateManager,
        builder: (context, enabled) => Text(enabled ? 'Enabled' : 'Disabled'),
      );

      expect(widget.features, ['feature']);
      expect(widget.builder, isA<Function>());
    });
  });

  group('Integration tests', () {
    test('complete feature flag flow with map context', () {
      // Define feature flags as strings
      const premiumFeature = 'premium';
      const adminFeature = 'admin';
      const betaTesterFeature = 'betaTester';

      final kit = FeatureFlagKit<String, Map<String, bool>>(
        definitions: {
          premiumFeature: (user) => user[premiumFeature] ?? false,
          adminFeature: (user) => user[adminFeature] ?? false,
          betaTesterFeature: (user) => user[betaTesterFeature] ?? false,
        },
        initialContext: {premiumFeature: false, adminFeature: false, betaTesterFeature: false},
      );

      final premiumAdmin = {
        premiumFeature: true,
        adminFeature: true,
        betaTesterFeature: false,
      };
      final regularUser = {
        premiumFeature: false,
        adminFeature: false,
        betaTesterFeature: true,
      };

      // Premium admin can access both
      expect(
        kit.evaluate(
          [premiumFeature, adminFeature],
          context: premiumAdmin,
        ).enabled,
        true,
      );

      // Regular user only has beta access
      expect(
        kit.isEnabled([premiumFeature], context: regularUser),
        false,
      );
      expect(
        kit.isEnabled([betaTesterFeature], context: regularUser),
        true,
      );
    });

    test('mixed requirements and overrides', () {
      final evaluator = FeatureEvaluator<String, Map<String, bool>>(
        definitions: {
          'feature1': (ctx) => ctx['feature1'] ?? false,
          'feature2': (ctx) => ctx['feature2'] ?? false,
          'feature3': (ctx) => ctx['feature3'] ?? false,
        },
        defaultContext: {
          'feature1': false,
          'feature2': false,
          'feature3': false,
        },
      );

      // Override one feature
      final result = evaluator.evaluate(
        ['feature1', 'feature2', 'feature3'],
        overrides: {'feature1': true},
        requirement: FeatureRequirement.any(),
      );

      expect(result.enabled, true);
      expect(result.results['feature1'], true); // Overridden
      expect(result.results['feature2'], false);
      expect(result.results['feature3'], false);
    });
  });
}
