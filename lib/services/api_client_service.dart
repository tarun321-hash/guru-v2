// lib/services/api_client.dart
//
// Centralized API client for gurujionline.com
//
// Replaces scattered `http.post(...)` / `http.get(...)` calls across
// passbook.dart, double_panna_page.dart, full_sangam_page.dart,
// withdraw screen, etc. with a single consistent client that:
//   - sends realistic headers (fixes bot/firewall false-positives)
//   - retries transient connection resets / timeouts with backoff
//   - closes connections instead of reusing stale keep-alive sockets
//   - maps errors into one typed exception used everywhere
//
// Usage:
//   final data = await ApiClient.post('add_wallet_api.php', {'mobile': mobile});
//   final data = await ApiClient.get('get_settings_api.php');
//
//   try {
//     final data = await ApiClient.post(...);
//   } on ApiException catch (e) {
//     // e.type is one of ApiErrorType, e.message is user-facing text
//   }

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ─── Error Type ───────────────────────────────────────────────────────────
enum ApiErrorType { noInternet, timeout, serverError, unknown }

// ─── Typed Exception ──────────────────────────────────────────────────────
class ApiException implements Exception {
  final ApiErrorType type;
  final String message;

  const ApiException(this.type, this.message);

  @override
  String toString() => 'ApiException($type): $message';
}

class ApiClient {
  ApiClient._(); // no instances, static-only

  static const String baseUrl = 'https://gurujionline.shop';

  static const Map<String, String> _defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Connection':
        'close', // avoid reusing a connection LiteSpeed may have reset
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
  };

  // ── POST ──────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> body, {
    int retries = 2,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final uri = Uri.parse('$baseUrl/$endpoint');

    for (int attempt = 0; attempt <= retries; attempt++) {
      try {
        final resp = await http
            .post(uri, headers: _defaultHeaders, body: jsonEncode(body))
            .timeout(timeout);

        return _decode(resp);
      } on SocketException {
        if (attempt == retries) {
          throw const ApiException(
            ApiErrorType.noInternet,
            'Unable to connect. Please check your internet connection and try again.',
          );
        }
      } on TimeoutException {
        if (attempt == retries) {
          throw const ApiException(
            ApiErrorType.timeout,
            'The server is taking too long to respond. Please try again.',
          );
        }
      } on FormatException {
        // Not a transient issue — don't retry, fail fast.
        throw const ApiException(
          ApiErrorType.serverError,
          'Received an unexpected response from the server.',
        );
      } on ApiException {
        rethrow;
      } catch (e) {
        if (attempt == retries) {
          throw ApiException(ApiErrorType.unknown, 'Something went wrong: $e');
        }
      }
      await _backoff(attempt);
    }
    throw const ApiException(ApiErrorType.unknown, 'Failed after retries.');
  }

  // ── GET ───────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParams,
    int retries = 2,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final uri = Uri.parse(
      '$baseUrl/$endpoint',
    ).replace(queryParameters: queryParams);

    for (int attempt = 0; attempt <= retries; attempt++) {
      try {
        final resp = await http
            .get(uri, headers: _defaultHeaders)
            .timeout(timeout);
        return _decode(resp);
      } on SocketException {
        if (attempt == retries) {
          throw const ApiException(
            ApiErrorType.noInternet,
            'Unable to connect. Please check your internet connection and try again.',
          );
        }
      } on TimeoutException {
        if (attempt == retries) {
          throw const ApiException(
            ApiErrorType.timeout,
            'The server is taking too long to respond. Please try again.',
          );
        }
      } on FormatException {
        throw const ApiException(
          ApiErrorType.serverError,
          'Received an unexpected response from the server.',
        );
      } on ApiException {
        rethrow;
      } catch (e) {
        if (attempt == retries) {
          throw ApiException(ApiErrorType.unknown, 'Something went wrong: $e');
        }
      }
      await _backoff(attempt);
    }
    throw const ApiException(ApiErrorType.unknown, 'Failed after retries.');
  }

  // ── POST (raw response, with redirect-following) ───────────────────────
  // Use this instead of post() when you need the raw http.Response —
  // e.g. to run heavy JSON parsing in compute(), inspect headers, or
  // follow redirects manually. Applies the same headers/retry/backoff.
  static Future<http.Response> postRaw(
    String endpoint,
    Map<String, dynamic> payload, {
    int retries = 2,
    Duration timeout = const Duration(seconds: 20),
    int maxRedirects = 5,
  }) async {
    Uri current = Uri.parse('$baseUrl/$endpoint');
    final encodedBody = jsonEncode(payload);

    for (int redirectHop = 0; redirectHop <= maxRedirects; redirectHop++) {
      http.Response? resp;

      for (int attempt = 0; attempt <= retries; attempt++) {
        try {
          resp = await http
              .post(current, headers: _defaultHeaders, body: encodedBody)
              .timeout(timeout);
          break;
        } on SocketException {
          if (attempt == retries) {
            throw const ApiException(
              ApiErrorType.noInternet,
              'Unable to connect. Please check your internet connection and try again.',
            );
          }
        } on TimeoutException {
          if (attempt == retries) {
            throw const ApiException(
              ApiErrorType.timeout,
              'The server is taking too long to respond. Please try again.',
            );
          }
        } catch (e) {
          if (attempt == retries) {
            throw ApiException(
              ApiErrorType.unknown,
              'Something went wrong: $e',
            );
          }
        }
        await _backoff(attempt);
      }

      final code = resp!.statusCode;
      if (code == 301 ||
          code == 302 ||
          code == 303 ||
          code == 307 ||
          code == 308) {
        final loc = resp.headers['location'];
        if (loc == null || loc.isEmpty) return resp;
        current = current.resolve(loc);
        continue;
      }
      return resp;
    }
    throw const ApiException(ApiErrorType.serverError, 'Too many redirects.');
  }

  // ── Helpers ───────────────────────────────────────────────────────────
  static Map<String, dynamic> _decode(http.Response resp) {
    if (resp.statusCode != 200) {
      throw ApiException(
        ApiErrorType.serverError,
        'Server error (${resp.statusCode}). Please try again later.',
      );
    }
    final decoded = jsonDecode(resp.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        ApiErrorType.serverError,
        'Received an unexpected response from the server.',
      );
    }
    return decoded;
  }

  static Future<void> _backoff(int attempt) {
    return Future.delayed(Duration(milliseconds: 400 * (attempt + 1)));
  }

  // ── UI helpers (optional, shared across screens) ────────────────────
  static IconData errorIcon(ApiErrorType type) {
    switch (type) {
      case ApiErrorType.noInternet:
        return Icons.wifi_off_rounded;
      case ApiErrorType.timeout:
        return Icons.timer_off_rounded;
      case ApiErrorType.serverError:
        return Icons.cloud_off_rounded;
      case ApiErrorType.unknown:
        return Icons.error_outline_rounded;
    }
  }

  static String errorTitle(ApiErrorType type) {
    switch (type) {
      case ApiErrorType.noInternet:
        return 'No Internet Connection';
      case ApiErrorType.timeout:
        return 'Connection Timed Out';
      case ApiErrorType.serverError:
        return 'Server Error';
      case ApiErrorType.unknown:
        return 'Something Went Wrong';
    }
  }
}
