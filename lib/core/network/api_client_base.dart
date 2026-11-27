import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:vms_frontend/core/config/env_config.dart';
import 'package:vms_frontend/features/vehicles/data/vehicle_api_exception.dart';

class ApiClientBase {
  ApiClientBase({
    http.Client? client,
    String? baseUrl,
    this.accessTokenProvider,
  }) : client = client ?? http.Client(),
       baseUrl = (baseUrl ?? EnvConfig.apiBaseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final http.Client client;
  final String? Function()? accessTokenProvider;
  final String baseUrl;

  Uri uri(String path, [Map<String, String>? queryParameters]) {
    final parsed = Uri.parse('$baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }
    return parsed.replace(queryParameters: queryParameters);
  }

  Map<String, String> headers({bool json = false, String? accept}) {
    final map = <String, String>{'Accept': accept ?? 'application/json'};
    if (json) map['Content-Type'] = 'application/json';
    final token = accessTokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      map['Authorization'] = 'Bearer $token';
    }
    return map;
  }

  Future<http.Response> send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(EnvConfig.apiRequestTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throwApiError(response);
      }
      return response;
    } on VehicleApiException {
      rethrow;
    } on TimeoutException {
      throw VehicleApiException(
        'The server did not respond within ${EnvConfig.apiRequestTimeoutSeconds} seconds. It may still be waking up. Please try again.',
        timedOut: true,
      );
    } on http.ClientException {
      throw const VehicleApiException(
        'Could not connect to the server. Check your connection and try again.',
      );
    } on FormatException {
      throw const VehicleApiException(
        'The server returned an invalid response.',
      );
    }
  }

  Future<http.Response> sendStreamed(http.MultipartRequest request) async {
    final token = accessTokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json';

    try {
      final streamed = await client
          .send(request)
          .timeout(EnvConfig.apiRequestTimeout);
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throwApiError(response);
      }
      return response;
    } on VehicleApiException {
      rethrow;
    } on TimeoutException {
      throw VehicleApiException(
        'The server did not respond within ${EnvConfig.apiRequestTimeoutSeconds} seconds. Please try again.',
        timedOut: true,
      );
    } on http.ClientException {
      throw const VehicleApiException(
        'Could not connect to the server. Check your connection and try again.',
      );
    }
  }

  dynamic decodeResponse(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const VehicleApiException(
        'The server returned an invalid response.',
      );
    }
  }

  Never throwApiError(http.Response response) {
    String message = 'The request failed (${response.statusCode}).';
    try {
      final decoded = decodeResponse(response);
      if (decoded is Map<String, dynamic> && decoded['message'] is String) {
        message = decoded['message'] as String;
      }
    } on VehicleApiException {
      // Keep status-based message if response body is not JSON.
    }
    if (response.statusCode == 401) {
      message = 'Your session has expired. Please sign in again.';
    }
    throw VehicleApiException(message, statusCode: response.statusCode);
  }
}
