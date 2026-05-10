import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/country.dart';
import 'api_exception.dart';

/// Handles all HTTP communication with the RestCountries v3.1 API.
/// No HTTP logic should exist outside this class.
class CountryApiService {
  static const String _baseUrl = 'restcountries.com';
  static const Duration _timeout = Duration(seconds: 10);

  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  // -------------------------------------------------------------------------
  // Private helpers
  // -------------------------------------------------------------------------

  /// Throws [ApiException] if the response status code is not 200.
  void _checkResponse(http.Response response) {
    if (response.statusCode != 200) {
      throw ApiException(
        statusCode: response.statusCode,
        message: 'Server returned status ${response.statusCode}. '
            '${_statusMessage(response.statusCode)}',
      );
    }
  }

  String _statusMessage(int code) {
    switch (code) {
      case 400:
        return 'Bad request.';
      case 401:
        return 'Unauthorised.';
      case 403:
        return 'Forbidden.';
      case 404:
        return 'Resource not found.';
      case 429:
        return 'Too many requests — please wait and try again.';
      case 500:
        return 'Internal server error.';
      default:
        return 'Unexpected error.';
    }
  }

  // -------------------------------------------------------------------------
  // Public API methods
  // -------------------------------------------------------------------------

  /// Fetches all countries with the fields needed for the list screen.
  Future<List<Country>> fetchAllCountries() async {
    final uri = Uri.https(
      _baseUrl,
      '/v3.1/all',
      {'fields': 'name,flags,flag,region,subregion,population,cca3,capital'},
    );

    final response = await http
        .get(uri, headers: _headers)
        .timeout(_timeout);

    _checkResponse(response);

    final List<dynamic> jsonList = jsonDecode(response.body) as List<dynamic>;
    return jsonList
        .map((e) => Country.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Searches countries by [name] (common or official).
  Future<List<Country>> searchByName(String name) async {
    final uri = Uri.https(
      _baseUrl,
      '/v3.1/name/${Uri.encodeComponent(name)}',
    );

    final response = await http
        .get(uri, headers: _headers)
        .timeout(_timeout);

    _checkResponse(response);

    final List<dynamic> jsonList = jsonDecode(response.body) as List<dynamic>;
    return jsonList
        .map((e) => Country.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Fetches a single country by its ISO alpha-3 [code] (for the detail screen).
  Future<Country> fetchByCode(String code) async {
    final uri = Uri.https(
      _baseUrl,
      '/v3.1/alpha/${Uri.encodeComponent(code)}',
    );

    final response = await http
        .get(uri, headers: _headers)
        .timeout(_timeout);

    _checkResponse(response);

    // The endpoint returns a list even for a single country
    final dynamic decoded = jsonDecode(response.body);
    if (decoded is List && decoded.isNotEmpty) {
      return Country.fromJson(decoded.first as Map<String, dynamic>);
    }
    if (decoded is Map<String, dynamic>) {
      return Country.fromJson(decoded);
    }
    throw const FormatException('Unexpected data format received');
  }
}
