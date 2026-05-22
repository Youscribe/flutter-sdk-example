import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

abstract class Api {
  static String? authToken;
  static String? identifier;
  static String? userId;

  static Future<String> signInWithIdentifierAndPassword(
    String identifier,
    String password,
  ) async {
    HttpClient httpClient = HttpClient();
    String authToken = '';
    try {
      HttpClientRequest request = await httpClient.postUrl(
        Uri.parse('https://api-mobile.youscribe.com/v1/auth/sign-in'),
      );
      request.headers.set('Content-Type', 'application/json');
      request.add(
        utf8.encode(
          jsonEncode({'identifier': identifier, 'password': password}),
        ),
      );
      HttpClientResponse response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode != 200) {
        throw HttpException(
          'Sign-in failed with status ${response.statusCode}: $responseBody',
        );
      }

      final Map<String, dynamic> responseData =
          jsonDecode(responseBody) as Map<String, dynamic>;
      authToken = responseData['token'] as String? ?? '';

      if (authToken.isEmpty) {
        throw const FormatException(
          'The sign-in response did not contain a token.',
        );
      }

      Api.authToken = authToken;
      Api.identifier = identifier;
      Api.userId = (responseData['id'] as Object?)?.toString();
    } catch (e) {
      debugPrint('Error during sign-in: $e');
      rethrow;
    } finally {
      httpClient.close();
    }
    return authToken;
  }

  static Future<void> signOut() async {
    Api.authToken = null;
    Api.identifier = null;
    Api.userId = null;
  }
}
