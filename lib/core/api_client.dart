import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.offline = false, this.status});

  final String message;
  final bool offline;
  final int? status;

  @override
  String toString() => message;
}

/// Talks to your REST API and attaches the user's token to every request.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.getToken,
    http.Client? client,
  }) : _http = client ?? http.Client();

  final String baseUrl;
  final Future<String> Function() getToken;
  final http.Client _http;

  Future<dynamic> get(String path) => _send('GET', path);
  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    Duration timeout = const Duration(seconds: 15),
  }) => _send('POST', path, body, timeout);
  Future<dynamic> patch(String path, Map<String, dynamic> body) =>
      _send('PATCH', path, body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
    Duration timeout = const Duration(seconds: 15),
  ]) async {
    final http.Response response;
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      request.headers['Authorization'] = 'Bearer ${await getToken()}';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      response = await http.Response.fromStream(
        await _http.send(request).timeout(timeout),
      ).timeout(timeout);
    } on SocketException {
      throw ApiException('No internet connection', offline: true);
    } on http.ClientException {
      throw ApiException('Could not reach the server', offline: true);
    } on TimeoutException {
      throw ApiException('The server took too long to reply', offline: true);
    } catch (_) {
      throw ApiException('Something went wrong. Please try again.');
    }

    final status = response.statusCode;
    if (status < 200 || status >= 300) {
      throw ApiException(
        status == 401
            ? 'Your session has expired. Sign in again.'
            : 'Request failed ($status)',
        status: status,
      );
    }
    if (response.body.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException('The server sent an invalid reply', status: status);
    }
  }
}
