import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

/// Thin client for the Firebase callable functions that own private account
/// identifier mappings. These lookups must not be exposed through Firestore.
class IdentifierFunctionsClient {
  IdentifierFunctionsClient({HttpClient? client}) : _client = client ?? HttpClient();

  final HttpClient _client;
  static const _region = 'us-central1';

  /// [timeout] bounds the whole round-trip: an unreachable or slow Functions host must never freeze the UI
  /// (sign-in used to wait on the OS network timeout, many seconds, before falling back).
  Future<Map<String, dynamic>> call(String name, Map<String, dynamic> data,
      {String? idToken, Duration timeout = const Duration(seconds: 8)}) async {
    try {
      return await _call(name, data, idToken: idToken).timeout(timeout);
    } on TimeoutException {
      throw const IdentifierFunctionException('The request timed out. Please try again.', 'timeout');
    }
  }

  Future<Map<String, dynamic>> _call(String name, Map<String, dynamic> data, {String? idToken}) async {
    final projectId = Firebase.app().options.projectId;
    final uri = Uri.https('$_region-$projectId.cloudfunctions.net', name);
    final request = await _client.postUrl(uri);
    request.headers.contentType = ContentType.json;
    if (idToken != null) request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
    request.write(jsonEncode({'data': data}));
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    Map<String, dynamic>? decoded;
    try {
      decoded = jsonDecode(body) as Map<String, dynamic>;
    } on FormatException {
      // Firebase may return a non-JSON 404 page when Functions are not deployed.
    }
    if (response.statusCode < 200 || response.statusCode >= 300 || decoded == null || decoded.containsKey('error')) {
      final error = decoded?['error'] as Map<String, dynamic>?;
      if (error == null && response.statusCode == HttpStatus.notFound) {
        throw const IdentifierFunctionException(
          'Username or mobile login requires deployed Firebase Functions. Sign in with your email instead.',
          'functions-not-deployed',
        );
      }
      throw IdentifierFunctionException(
        error?['message'] as String? ?? 'Could not complete the request. Please try again.',
        error?['status'] as String? ?? 'UNKNOWN',
      );
    }
    return (decoded['result'] ?? decoded['data']) as Map<String, dynamic>? ?? const {};
  }
}

class IdentifierFunctionException implements Exception {
  const IdentifierFunctionException(this.message, this.code);
  final String message;
  final String code;
  @override
  String toString() => message;
}
