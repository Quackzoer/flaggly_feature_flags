import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';

/// Core context class for feature flag evaluation.
/// Extend this to define your custom context with app-specific properties.
///
/// Example:
/// ```dart
/// class AppContext extends FeatureFlagContext {
///   final User user;
///   final String region;
///
///   AppContext({
///     required this.user,
///     required this.region,
///     super.isDebugMode = false,
///   });
/// }
/// ```
class FeatureFlagContext {
  const FeatureFlagContext();
}

/// Default context with common platform and runtime properties.
/// Use this directly or extend it to add custom properties.
///
/// Includes:
/// - Platform detection (isAndroid, isIOS, isWeb)
/// - Debug/Release mode
/// - Dark mode, locale, app version
///
/// Example:
/// ```dart
/// // Use directly
/// final context = DefaultFeatureFlagContext(isDebugMode: true);
///
/// // Extend with custom properties
/// class AppContext extends DefaultFeatureFlagContext {
///   final User user;
///
///   AppContext({
///     required this.user,
///     super.isDebugMode = false,
///     super.isDarkMode = false,
///   });
/// }
/// ```
class DefaultFeatureFlagContext extends FeatureFlagContext {
  /// Is running on Android platform.
  bool get isAndroid => !kIsWeb && Platform.isAndroid;

  /// Is running on iOS platform.
  bool get isIOS => !kIsWeb && Platform.isIOS;

  /// Is running on Web platform.
  bool get isWeb => kIsWeb;

  /// Is running in debug mode.
  final bool isDebugMode;

  /// Is running in release mode (opposite of isDebugMode).
  bool get isRelease => !isDebugMode;

  /// Is dark mode enabled.
  final bool isDarkMode;

  /// Current locale/language code (e.g., 'en', 'es', 'fr').
  final String? locale;

  /// App version string (e.g., '1.0.0').
  final String? appVersion;

  const DefaultFeatureFlagContext({
    this.isDebugMode = false,
    this.isDarkMode = false,
    this.locale,
    this.appVersion,
  });

  /// Create a copy with some fields updated.
  DefaultFeatureFlagContext copyWith({
    bool? isDebugMode,
    bool? isDarkMode,
    String? locale,
    String? appVersion,
  }) {
    return DefaultFeatureFlagContext(
      isDebugMode: isDebugMode ?? this.isDebugMode,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      locale: locale ?? this.locale,
      appVersion: appVersion ?? this.appVersion,
    );
  }

  @override
  String toString() {
    return 'DefaultFeatureFlagContext('
        'isAndroid: $isAndroid, '
        'isIOS: $isIOS, '
        'isWeb: $isWeb, '
        'isDebugMode: $isDebugMode, '
        'isDarkMode: $isDarkMode, '
        'locale: $locale, '
        'appVersion: $appVersion)';
  }
}
