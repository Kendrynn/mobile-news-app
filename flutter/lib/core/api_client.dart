import 'dart:convert';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

typedef Json = Map<String, dynamic>;

int number(Object? value) => int.tryParse('$value') ?? 0;

String str(Object? value) => value?.toString() ?? '';

List<String> articleImages(Json article) {
  final raw = article['images'];
  if (raw is List) {
    final list = raw
        .map((e) => str(e).trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (list.isNotEmpty) return list;
  }
  final single = str(article['image_url']).trim();
  return single.isEmpty ? [] : [single];
}

class ArticlePageResult {
  final List<Json> items;
  final bool hasMore;
  final int total;

  const ArticlePageResult({
    required this.items,
    required this.hasMore,
    required this.total,
  });
}

class Api {
  static const _tokenKey = 'newshub_auth_token';

  static const _envBase = String.fromEnvironment('API_URL');

  static String get base {
    if (_envBase.isNotEmpty) {
      return _envBase;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/newshub_api/index.php';
    }
    return 'http://localhost/newshub_api/index.php';
  }

  String? token;
  Json? user;

  String get role => str(user?['role']);
  bool get member => role == 'member';
  bool get admin => role == 'admin';

  Future<void> _saveToken(String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.isEmpty) {
        await prefs.remove(_tokenKey);
      } else {
        await prefs.setString(_tokenKey, value);
      }
    } catch (_) {
      // Abaikan jika penyimpanan lokal belum tersedia (mis. saat widget test).
    }
  }

  Future<bool> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_tokenKey);
      if (saved == null || saved.isEmpty) {
        return false;
      }

      token = saved;
      final res = await request('GET', 'profile');
      user = Map<String, dynamic>.from(res['data'] as Map);
      return true;
    } catch (e) {
      final message = '$e';
      if (message.contains('HTTP 401')) {
        token = null;
        user = null;
        await _saveToken(null);
      }
      return false;
    }
  }

  Future<Json> request(
    String method,
    String action, {
    int? id,
    Map<String, String>? params,
    Json? body,
  }) async {
    final uri = Uri.parse(base).replace(
      queryParameters: {
        'action': action,
        if (id != null) 'id': '$id',
        ...?params,
      },
    );

    final req = http.Request(method, uri);
    req.headers['Content-Type'] = 'application/json';
    if (token != null) {
      req.headers['X-Auth-Token'] = token!;
    }
    if (body != null) {
      req.body = jsonEncode(body);
    }

    final res = await (() async => http.Response.fromStream(await req.send()))()
        .timeout(const Duration(seconds: 15));

    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      throw Exception('Respons bukan JSON. Periksa URL dan PHP.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Respons tidak valid');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}: ${decoded['message']}');
    }
    return decoded;
  }

  Future<List<Json>> list(
    String action, {
    int? id,
    Map<String, String>? params,
  }) async {
    final res = await request('GET', action, id: id, params: params);
    return (res['data'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<ArticlePageResult> articlesPage({
    String query = '',
    int? categoryId,
    String sort = 'latest',
    int page = 1,
    int limit = 10,
  }) async {
    final res = await request(
      'GET',
      'articles',
      params: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (categoryId != null && categoryId > 0) 'category_id': '$categoryId',
        'sort': sort,
        'page': '$page',
        'limit': '$limit',
      },
    );

    final items = (res['data'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final meta = res['meta'] is Map
        ? Map<String, dynamic>.from(res['meta'] as Map)
        : const <String, dynamic>{};

    return ArticlePageResult(
      items: items,
      hasMore: meta['has_more'] == true,
      total: number(meta['total']),
    );
  }

  Future<Json> detail(int id) async {
    final res = await request('GET', 'articles', id: id);
    return Map<String, dynamic>.from(res['data'] as Map);
  }

  Future<void> login(String email, String password) async {
    final res = await request(
      'POST',
      'login',
      body: {'email': email, 'password': password},
    );
    user = Map<String, dynamic>.from(res['user'] as Map);
    token = res['token'] as String;
    await _saveToken(token);
  }

  Future<void> register(String name, String email, String password) async {
    await request(
      'POST',
      'register',
      body: {'name': name, 'email': email, 'password': password},
    );
  }

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    await request(
      'PUT',
      'password',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
  }

  Future<void> logout() async {
    try {
      await request('POST', 'logout');
    } finally {
      token = null;
      user = null;
      await _saveToken(null);
    }
  }
}

final api = Api();
