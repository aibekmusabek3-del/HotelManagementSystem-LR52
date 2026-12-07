import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
  final HttpClient _client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  final Map<String, Cookie> _cookies = {};
  HotelApi(String server, {String? statefulOrigin})
      : base = Uri.parse(server.trim().replaceFirst(RegExp(r'/+$'), '')),
        origin = statefulOrigin ?? (Uri.parse(server).scheme == 'http' && ['localhost','127.0.0.1','10.0.2.2'].contains(Uri.parse(server).host) ? 'http://localhost:${Uri.parse(server).port}' : Uri.parse(server).origin) {
    if (!['http','https'].contains(base.scheme) || base.host.isEmpty || base.userInfo.isNotEmpty || (base.path.isNotEmpty && base.path != '/') || base.hasQuery || base.hasFragment) {
      throw const FormatException('Укажите адрес сервера без пути, например http://localhost:8080');
    }
    if (base.scheme == 'http' && !['localhost','127.0.0.1','10.0.2.2'].contains(base.host)) {
      throw const FormatException('Для удалённого сервера используйте HTTPS. HTTP разрешён только для локальной разработки.');
    }
  }
  Future<dynamic> request(String method, String path, {RowData? data, Map<String, String>? query, Map<String,String>? headers, bool binary = false}) async {
    final uri = base.replace(path: path.startsWith('/') ? path : '/api/v1/$path', queryParameters: query);
    try {
      final req = await _client.openUrl(method, uri).timeout(const Duration(seconds: 15));
      req.followRedirects = false;
      req.headers.set('Accept', 'application/json');
      req.headers.set('Origin', origin);
      req.headers.set('Referer', '$origin/');
      req.cookies.addAll(_cookies.values.where((c) => (!c.secure || uri.scheme == 'https') && (c.expires == null || c.expires!.isAfter(DateTime.now())) && (c.path == null || uri.path.startsWith(c.path!))));
      final token = _cookies['XSRF-TOKEN'];
      if (token != null && !['GET','HEAD','OPTIONS'].contains(method)) {
        req.headers.set('X-XSRF-TOKEN', Uri.decodeComponent(token.value));
      }
      headers?.forEach((key, value) => req.headers.set(key, value));
      if (data != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(data)));
      }
      final res = await req.close().timeout(const Duration(seconds: 25));
      for (final c in res.cookies) {
        if ((c.maxAge != null && c.maxAge! <= 0) || (c.expires != null && c.expires!.isBefore(DateTime.now()))) { _cookies.remove(c.name); }
        else { _cookies[c.name] = c; }
      }
      final bytes = await res.fold<List<int>>([], (a, b) => a..addAll(b)).timeout(const Duration(seconds: 30));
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
    } on SocketException { throw const ApiError(0, 'Нет соединения с сервером. Проверьте Docker, адрес и порт.'); }
    on TimeoutException { throw const ApiError(0, 'Сервер не ответил вовремя.'); }
  }
  Future<dynamic> get(String path, {Map<String,String>? query}) => request('GET', path, query: query);
  Future<RowData> authenticate(RowData data, {bool register = false}) async {
    _cookies.clear();
    await get('/sanctum/csrf-cookie');
    await request('POST', register ? 'register' : 'login', data: data);
    return mapOf(mapOf(await get('me'))['data']);
  }
  Future<void> logout() async { try { await request('POST','logout'); } finally { _cookies.clear(); } }
  void close() { _cookies.clear(); _client.close(force: true); }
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
