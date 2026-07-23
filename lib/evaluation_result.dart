/// Result of evaluating feature flags.
/// Contains detailed information about why a feature passed or failed.
class EvaluationResult<T> {
  /// Whether the feature(s) are enabled.
  final bool enabled;

  /// Individual results for each feature that was evaluated.
  /// Useful for debugging which specific flags passed/failed.
  final Map<T, bool> results;

  /// Human-readable summary of the evaluation.
  /// Examples:
  /// - "All 2 features enabled"
  /// - "1 of 2 features enabled (needed: all)"
  /// - "Custom requirement passed"
  /// - "Custom requirement failed"
  final String summary;

  const EvaluationResult({
    required this.enabled,
    required this.results,
    required this.summary,
  });

  @override
  String toString() => 'EvaluationResult(enabled: $enabled, summary: "$summary")';

  /// Quick check
  bool get isEnabled => enabled;

  /// Detailed breakdown
  Map<String, dynamic> toMap() => {
    'enabled': enabled,
    'results': results.toString(),
    'summary': summary,
  };
}
