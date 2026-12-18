import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

/// Custom exception class representing all API and networking failures.
/// Converts low-level network errors, timeouts, and HTTP status codes into
/// clean, user-friendly messages for the Repository and ViewModel layers.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, [this.statusCode]);

  @override
  String toString() {
    if (statusCode != null && statusCode! > 0) {
      return 'ApiException ($statusCode): $message';
    }
    return 'ApiException: $message';
  }
}

/// Layer 4: API Service
/// Handles low-level HTTP communication using the Dart `http` package.
///
/// Testing REST API:
/// JSONPlaceholder (https://jsonplaceholder.typicode.com) is used because this
/// lab does not include a private EcoCycle backend. It supports GET, POST, PUT,
/// and DELETE with JSON bodies. It does **not** provide real user authentication
/// or permanent storage. POST/PUT/DELETE return fake success responses and the
/// public dataset resets. Authentication sessions are therefore stored locally
/// with SharedPreferences after credential checks in AuthRepository.
class ApiService {
  final String baseUrl;
  final http.Client? _customClient;
  http.Client? _lazyClient;
  http.Client get _client => _customClient ?? (_lazyClient ??= http.Client());
  final bool _hasCustomClient;

  /// 8-second timeout required by the REST API lecture.
  static const Duration timeoutDuration = Duration(seconds: 8);

  /// When true, the default (non-injected) HTTP client fails immediately.
  /// Widget/unit tests set this so they do not depend on live internet.
  /// Tests that pass a MockClient still exercise real request/response code.
  static bool skipLiveNetwork = false;

  ApiService({
    this.baseUrl = 'https://jsonplaceholder.typicode.com',
    http.Client? client,
  })  : _customClient = client,
        _hasCustomClient = client != null;

  Map<String, String> _buildHeaders({String? token}) {
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Uri _buildUri(String endpoint, [Map<String, String>? queryParams]) {
    final trimmedEndpoint = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final uri = Uri.parse('$baseUrl$trimmedEndpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  void _throwIfLiveNetworkSkipped() {
    if (skipLiveNetwork && !_hasCustomClient) {
      throw const ApiException(
        'No internet connection. Please verify your Wi-Fi or mobile data.',
        0,
      );
    }
  }

  /// Shared error conversion for SocketException, TimeoutException, FormatException.
  Never _convertNetworkError(Object error) {
    if (error is SocketException) {
      throw ApiException(
        'No internet connection. Please verify your Wi-Fi or mobile data.',
        0,
      );
    }
    if (error is TimeoutException) {
      throw ApiException(
        error.message ?? 'Network request timed out after 8 seconds.',
        408,
      );
    }
    if (error is FormatException) {
      throw ApiException('Malformed response format from server.', 0);
    }
    if (error is ApiException) {
      throw error;
    }
    throw ApiException('Unexpected networking error occurred: $error', 0);
  }

  /// HTTP GET: retrieve data from the REST server.
  Future<dynamic> get(
    String endpoint, {
    Map<String, String>? queryParams,
    String? token,
  }) async {
    _throwIfLiveNetworkSkipped();
    final uri = _buildUri(endpoint, queryParams);
    try {
      final response = await _client
          .get(uri, headers: _buildHeaders(token: token))
          .timeout(
            timeoutDuration,
            onTimeout: () => throw TimeoutException(
              'Request timed out after 8 seconds. Please check your network connection.',
            ),
          );
      return _handleResponse(response);
    } catch (error) {
      _convertNetworkError(error);
    }
  }

  /// HTTP POST: create a new resource on the REST server.
  Future<dynamic> post(
    String endpoint, {
    dynamic body,
    String? token,
  }) async {
    _throwIfLiveNetworkSkipped();
    final uri = _buildUri(endpoint);
    try {
      final encodedBody = body != null ? jsonEncode(body) : null;
      final response = await _client
          .post(
            uri,
            headers: _buildHeaders(token: token),
            body: encodedBody,
          )
          .timeout(
            timeoutDuration,
            onTimeout: () => throw TimeoutException(
              'Request timed out after 8 seconds while sending data.',
            ),
          );
      return _handleResponse(response);
    } catch (error) {
      _convertNetworkError(error);
    }
  }

  /// HTTP PUT: update an existing resource on the REST server.
  Future<dynamic> put(
    String endpoint, {
    dynamic body,
    String? token,
  }) async {
    _throwIfLiveNetworkSkipped();
    final uri = _buildUri(endpoint);
    try {
      final encodedBody = body != null ? jsonEncode(body) : null;
      final response = await _client
          .put(
            uri,
            headers: _buildHeaders(token: token),
            body: encodedBody,
          )
          .timeout(
            timeoutDuration,
            onTimeout: () => throw TimeoutException(
              'Request timed out after 8 seconds while updating data.',
            ),
          );
      return _handleResponse(response);
    } catch (error) {
      _convertNetworkError(error);
    }
  }

  /// HTTP DELETE: remove a resource on the REST server.
  Future<dynamic> delete(
    String endpoint, {
    String? token,
  }) async {
    _throwIfLiveNetworkSkipped();
    final uri = _buildUri(endpoint);
    try {
      final response = await _client
          .delete(uri, headers: _buildHeaders(token: token))
          .timeout(
            timeoutDuration,
            onTimeout: () => throw TimeoutException(
              'Request timed out after 8 seconds while deleting data.',
            ),
          );
      return _handleResponse(response);
    } catch (error) {
      _convertNetworkError(error);
    }
  }

  /// Validates HTTP status code before decoding JSON.
  dynamic _handleResponse(http.Response response) {
    final statusCode = response.statusCode;

    if (statusCode >= 200 && statusCode < 300) {
      if (response.body.isEmpty) {
        return <String, dynamic>{};
      }
      try {
        return jsonDecode(response.body);
      } catch (e) {
        throw ApiException(
          'Failed to parse server JSON response ($e).',
          statusCode,
        );
      }
    }

    switch (statusCode) {
      case 400:
        throw const ApiException(
          'Bad Request (400): The server could not understand the request.',
          400,
        );
      case 401:
        throw const ApiException(
          'Unauthorized (401): Invalid credentials or expired session.',
          401,
        );
      case 403:
        throw const ApiException(
          'Forbidden (403): You do not have permission to access this resource.',
          403,
        );
      case 404:
        throw const ApiException(
          'Not Found (404): The requested item or endpoint does not exist.',
          404,
        );
      case 408:
        throw const ApiException(
          'Request Timeout (408): The server took too long to respond.',
          408,
        );
      case 500:
      case 502:
      case 503:
        throw ApiException(
          'Server Error ($statusCode): The backend server is currently experiencing issues. Please try again later.',
          statusCode,
        );
      default:
        throw ApiException(
          'HTTP Error $statusCode: ${response.reasonPhrase ?? 'Unknown server error'}',
          statusCode,
        );
    }
  }

  void close() {
    _client.close();
  }
}
