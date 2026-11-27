import 'dart:convert';

import 'package:flutter/services.dart';

class AppConfig {
  const AppConfig({required this.apiBaseUrl});

  final String apiBaseUrl;

  static Future<AppConfig> load() async {
    final contents =
        await rootBundle.loadString('assets/config/app_config.json');
    final decoded = jsonDecode(contents);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('App config must be a JSON object.');
    }

    final rawBaseUrl = decoded['apiBaseUrl'];
    if (rawBaseUrl is! String || rawBaseUrl.trim().isEmpty) {
      throw const FormatException('apiBaseUrl must be a non-empty URL.');
    }

    final uri = Uri.tryParse(rawBaseUrl.trim());
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'apiBaseUrl must be an absolute HTTP or HTTPS URL without a query or fragment.',
      );
    }

    final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
    return AppConfig(
      apiBaseUrl: uri.replace(path: path).toString().replaceFirst(RegExp(r'/$'), ''),
    );
  }
}
