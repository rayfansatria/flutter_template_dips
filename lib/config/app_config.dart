import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class AppConfig {
  final String appName;
  final String institutionCode;
  final Map<String, dynamic> features;
  final BrandingConfig branding;
  final ApiConfig? api;

  const AppConfig({
    required this.appName,
    required this.institutionCode,
    required this.features,
    required this.branding,
    this.api,
  });

  static const String defaultAssetPath = 'assets/config.json';

  /// Load config from remote URL (CONFIG_URL env override) with asset fallback.
  static Future<AppConfig> load({String? remoteUrl, String assetPath = defaultAssetPath}) async {
    final urlFromEnv = const String.fromEnvironment('CONFIG_URL');
    final candidateUrl = (remoteUrl?.trim().isNotEmpty ?? false)
        ? remoteUrl!.trim()
        : (urlFromEnv.isNotEmpty ? urlFromEnv : null);

    if (candidateUrl != null) {
      final remote = await _tryLoadRemote(candidateUrl);
      if (remote != null) return remote;
    }

    final configString = await rootBundle.loadString(assetPath);
    final jsonData = json.decode(configString) as Map<String, dynamic>;
    return AppConfig.fromJson(jsonData);
  }

  static Future<AppConfig?> _tryLoadRemote(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final jsonData = json.decode(response.body) as Map<String, dynamic>;
        return AppConfig.fromJson(jsonData);
      }
    } catch (e) {
      debugPrint('AppConfig remote load failed: $e');
    }
    return null;
  }

  factory AppConfig.fromJson(Map<String, dynamic> data) {
    final institution = data['institution'] as Map<String, dynamic>? ?? {};
    final branding = data['branding'] as Map<String, dynamic>? ?? {};
    final api = data['api'] as Map<String, dynamic>?;

    return AppConfig(
      appName: institution['name'] as String? ?? 'App',
      institutionCode: institution['code'] as String? ?? '',
      features: data['features'] as Map<String, dynamic>? ?? {},
      branding: BrandingConfig.fromJson(branding),
      api: api != null ? ApiConfig.fromJson(api) : null,
    );
  }

  Color get primaryColor => branding.primaryColor ?? Colors.blue;
}

class BrandingConfig {
  final Color? primaryColor;
  final String? logoUrl;

  const BrandingConfig({this.primaryColor, this.logoUrl});

  factory BrandingConfig.fromJson(Map<String, dynamic> data) {
    return BrandingConfig(
      primaryColor: _parseColor(data['primaryColor'] as String?),
      logoUrl: data['logoUrl'] as String?,
    );
  }
}

class ApiConfig {
  final String baseUrl;
  final String checkInPath;
  final String checkOutPath;

  const ApiConfig({
    required this.baseUrl,
    required this.checkInPath,
    required this.checkOutPath,
  });

  factory ApiConfig.fromJson(Map<String, dynamic> data) {
    return ApiConfig(
      baseUrl: data['baseUrl'] as String? ?? '',
      checkInPath: data['checkIn'] as String? ?? '/attendance/check-in',
      checkOutPath: data['checkOut'] as String? ?? '/attendance/check-out',
    );
  }
}

Color? _parseColor(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  var value = hex.replaceAll('#', '');
  if (value.length == 6) value = 'FF$value';
  if (value.length != 8) return null;
  final intColor = int.tryParse(value, radix: 16);
  if (intColor == null) return null;
  return Color(intColor);
}