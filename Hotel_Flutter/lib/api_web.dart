import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/browser_client.dart';
import 'package:web/web.dart' as web;

typedef RowData = Map<String, dynamic>;
RowData mapOf(dynamic value) => value is Map ? Map<String, dynamic>.from(value) : {};
List<RowData> rowsOf(dynamic value) {
  final list = value is List ? value : mapOf(value)['data'];
  return list is List ? list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
}
class ApiError implements Exception {
  final int status;
  final String message;
  const ApiError(this.status, this.message);
  @override String toString() => message;
}
class HotelApi {
  final Uri base;
  final String origin;
  final BrowserClient _client = BrowserClient()..withCredentials = true;

  HotelApi(String server, {String? statefulOrigin})
      : base = Uri.parse(server.trim().replaceFirst(RegExp(r'/+$'), '')),
        origin = Uri.base.origin {
    if (!['http', 'https'].contains(base.scheme) || base.host.isEmpty ||
        base.userInfo.isNotEmpty || (base.path.isNotEmpty && base.path != '/') ||
        base.hasQuery || base.hasFragment) {
      throw const FormatException('Укажите адрес сервера без пути, например http://localhost:8080');
    }
    // The CSRF cookie is readable only on the same host. Cookies are shared
    // across ports, but browser CORS still requires the actual page origin.
    if (base.host != Uri.base.host || base.scheme != Uri.base.scheme ||
        (base.scheme == 'http' && !['localhost', '127.0.0.1'].contains(base.host))) {
      throw const FormatException('Откройте Flutter на localhost и укажите http://localhost:8080. Для удалённого сервера нужен HTTPS на том же хосте.');
    }
  }

  String? _csrfToken() {
    for (final entry in web.document.cookie.split(';')) {
      final cookie = entry.trim();
      if (cookie.startsWith('XSRF-TOKEN=')) {
        return Uri.decodeComponent(cookie.substring('XSRF-TOKEN='.length));
      }
    }
    return null;
  }

  Future<dynamic> request(String method, String path, {RowData? data, Map<String, String>? query, Map<String,String>? headers, bool binary = false}) async {
    final uri = base.replace(path: path.startsWith('/') ? path : '/api/v1/$path', queryParameters: query);
    try {
      final req = http.Request(method, uri);
      req.followRedirects = false;
      req.headers['Accept'] = 'application/json';
      if (data != null) {
        req.headers['Content-Type'] = 'application/json';
        req.bodyBytes = utf8.encode(jsonEncode(data));
      }
      if (!['GET','HEAD','OPTIONS'].contains(method)) {
        final token = _csrfToken();
        if (token != null) req.headers['X-XSRF-TOKEN'] = token;
      }
      if (headers != null) req.headers.addAll(headers);
      final streamed = await _client.send(req).timeout(const Duration(seconds: 25));
      final res = await http.Response.fromStream(streamed).timeout(const Duration(seconds: 30));
      final bytes = res.bodyBytes;
      if (res.statusCode >= 200 && res.statusCode < 300 && binary) return bytes;
      dynamic body;
      if (bytes.isNotEmpty) { try { body = jsonDecode(utf8.decode(bytes)); } catch (_) { body = null; } }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final error = mapOf(body);
        final errors = mapOf(error['errors']).values.expand((e) => e is List ? e : [e]).join('\n');
        final friendly = switch (res.statusCode) { 401 => 'Сессия истекла. Выйдите и войдите снова.', 403 => 'Доступ запрещён.', 419 => 'Сессия CSRF истекла. Войдите снова.', 429 => 'Слишком много попыток. Повторите позже.', 502 => 'Nginx не может подключиться к backend (502).', _ => 'Ошибка HTTP ${res.statusCode}' };
        throw ApiError(res.statusCode, errors.isNotEmpty ? errors : [401,403,419,429,502].contains(res.statusCode) ? friendly : error['message']?.toString() ?? friendly);
      }
      if (res.statusCode != 204 && body == null) throw const ApiError(0, 'Сервер вернул не JSON. Проверьте адрес API.');
      return body;
    } on http.ClientException {
      throw const ApiError(0, 'Нет соединения с API. Проверьте Docker, CORS и адрес http://localhost:8080.');
    } on TimeoutException {
      throw const ApiError(0, 'Сервер не ответил вовремя.');
    }
  }

  Future<dynamic> get(String path, {Map<String,String>? query}) => request('GET', path, query: query);
  Future<RowData> authenticate(RowData data, {bool register = false}) async {
    await get('/sanctum/csrf-cookie');
    if (_csrfToken() == null) {
      throw const ApiError(419, 'Не получен CSRF cookie. Проверьте адрес localhost, cookies браузера и настройки Laravel.');
    }
    await request('POST', register ? 'register' : 'login', data: data);
    return mapOf(mapOf(await get('me'))['data']);
  }
  Future<void> logout() async { await request('POST', 'logout'); }
  void close() { _client.close(); }
  Future<List<RowData>> all(String path) async {
    final result = <RowData>[];
    for (var page = 1; page <= 200; page++) {
      final d = await get(path, query: {'page':'$page'});
      result.addAll(rowsOf(d));
      final meta = mapOf(mapOf(d)['meta']);
      final last = meta['last_page'] ?? mapOf(d)['last_page'] ?? 1;
      if (last is! num || page >= last) return result;
    }
    throw const ApiError(0, 'Слишком много страниц. Уточните выборку.');
  }
}
