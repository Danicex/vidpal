// A throwaway API for trying the template:  dart run tool/mock_server.dart
// Data lives in memory and tokens are NOT verified. Never deploy this.
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final items = <String, Map<String, dynamic>>{};
  var nextId = 1;
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8080);
  stdout.writeln('Mock API on http://localhost:8080');

  await for (final request in server) {
    final parts = request.uri.pathSegments;
    final method = request.method;
    Object? reply;
    var status = 200;
    try {
      final body = await utf8.decodeStream(request);
      final data = body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(body) as Map<String, dynamic>;
      final id = parts.length == 2 ? parts[1] : null;

      if (method == 'DELETE' && request.uri.path == '/me') {
        items.clear();
        status = 204;
      } else if (method == 'POST' && request.uri.path == '/generate_script') {
        reply = {
          'scripts': [
            'Hey everyone! Today we are talking about ${data['prompt']}.',
            'That is it for today. Follow for more!',
          ],
        };
      } else if (method == 'POST' && request.uri.path == '/video') {
        stdout.writeln(const JsonEncoder.withIndent('  ').convert(data));
        reply = {'status': 'received'};
        status = 201;
      } else if (parts.isEmpty || parts[0] != 'items' || parts.length > 2) {
        status = 404;
      } else if (id == null && method == 'GET') {
        reply = items.values.toList();
      } else if (id == null && method == 'POST') {
        final newId = '${nextId++}';
        reply = items[newId] = {...data, 'id': newId};
        status = 201;
      } else if (!items.containsKey(id)) {
        status = 404;
      } else if (method == 'GET') {
        reply = items[id];
      } else if (method == 'PATCH') {
        reply = items[id!] = {...items[id]!, ...data, 'id': id};
      } else if (method == 'DELETE') {
        items.remove(id);
        status = 204;
      } else {
        status = 405;
      }
    } catch (_) {
      status = 400;
    }
    request.response.statusCode = status;
    if (reply != null) {
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(reply));
    }
    await request.response.close();
  }
}
