import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'api.dart';
import 'models.dart';

Dio get _dio => Api.instance.dio;

/// Drops nulls and empty strings so list filters stay optional.
Map<String, dynamic> _query(Map<String, dynamic> q) =>
    {for (final e in q.entries) if (e.value != null && e.value != '') e.key: e.value};

/// CRUD for one collection endpoint (e.g. /areas).
class Resource<T> {
  const Resource(this.path, this.parse);
  final String path;
  final T Function(Json) parse;

  Future<PageResult<T>> list({int page = 1, int pageSize = 20, String? search, Map<String, dynamic>? filters}) async {
    final r = await _dio.get<Json>(path,
        queryParameters: _query({'page': page, 'page_size': pageSize, 'search': search, ...?filters}));
    return PageResult.fromJson(r.data!, parse);
  }

  /// All items (up to [max]), e.g. for pickers.
  Future<List<T>> all({int max = 500, Map<String, dynamic>? filters}) async {
    final out = <T>[];
    for (var page = 1; out.length < max; page++) {
      final p = await list(page: page, pageSize: 100, filters: filters);
      out.addAll(p.items);
      if (page >= p.pages) break;
    }
    return out;
  }

  Future<T> get(String id) async => parse((await _dio.get<Json>('$path/$id')).data!);
  Future<T> create(Json body) async => parse((await _dio.post<Json>(path, data: body)).data!);
  Future<T> update(String id, Json body) async => parse((await _dio.patch<Json>('$path/$id', data: body)).data!);
  Future<void> delete(String id) => _dio.delete('$path/$id');
}

class Repo {
  static final areas = Resource('/areas', Area.fromJson);
  static final racks = Resource('/racks', Rack.fromJson);
  static final products = Resource('/products', Product.fromJson);
  static final labels = Resource('/labels', Label.fromJson);
  static final templates = Resource('/templates', Template.fromJson);
  static final stations = Resource('/stations', Station.fromJson);
  static final users = Resource('/users', User.fromJson);

  // ---- account
  static Future<User> me() async => User.fromJson((await _dio.get<Json>('/auth/me')).data!);
  static Future<User> updateMe(String fullName) async =>
      User.fromJson((await _dio.patch<Json>('/auth/me', data: {'full_name': fullName})).data!);
  static Future<String> changePassword(String current, String next) async {
    final r = await _dio.post<Json>('/auth/change-password', data: {'current_password': current, 'new_password': next});
    return '${r.data?['detail'] ?? 'Password updated'}';
  }

  // ---- dashboard
  static Future<DashboardStats> stats() async => DashboardStats.fromJson((await _dio.get<Json>('/dashboard/stats')).data!);
  static Future<MqttStatus> mqtt() async => MqttStatus.fromJson((await _dio.get<Json>('/system/mqtt')).data!);
  static Future<PageResult<PushJob>> jobs({String? status, int page = 1}) async {
    final r = await _dio.get<Json>('/jobs', queryParameters: _query({'status': status, 'page': page, 'page_size': 50}));
    return PageResult.fromJson(r.data!, PushJob.fromJson);
  }

  static Future<int> retryFailed() async =>
      ((await _dio.post<Json>('/labels/retry-failed')).data?['queued'] as int?) ?? 0;

  // ---- labels
  static Future<Label?> lookupLabel(String tagId) async {
    try {
      return Label.fromJson((await _dio.get<Json>('/labels/lookup', queryParameters: {'tag_id': tagId})).data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  static Future<BindResult> scanBind(Json body) async =>
      BindResult.fromJson((await _dio.post<Json>('/labels/scan-bind', data: body)).data!);
  static Future<BindResult> bind(String labelId, String productId) async =>
      BindResult.fromJson((await _dio.post<Json>('/labels/$labelId/bind', data: {'product_id': productId, 'set_location': false})).data!);
  static Future<void> unbind(String labelId) => _dio.post('/labels/$labelId/unbind');
  static Future<void> push(String labelId) => _dio.post('/labels/$labelId/push');
  static Future<List<SlotCell>> rackSlots(String rackId) async {
    final r = await _dio.get<Json>('/racks/$rackId/slots');
    return (r.data!['cells'] as List).map((e) => SlotCell.fromJson(e as Json)).toList();
  }

  // ---- products
  static Future<Product?> lookupProduct(String code) async {
    try {
      return Product.fromJson((await _dio.get<Json>('/products/lookup', queryParameters: {'code': code})).data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  static Future<List<String>> categories() async =>
      ((await _dio.get<List<dynamic>>('/products/categories')).data ?? const []).map((e) => '$e').toList();

  /// Uploads photos; returns the stored paths to put in the product's `images`.
  static Future<List<String>> uploadProductImages(List<String> filePaths) async {
    final form = FormData();
    for (final p in filePaths) {
      form.files.add(MapEntry('files', await MultipartFile.fromFile(p)));
    }
    final r = await _dio.post<Json>('/media/products', data: form);
    return ((r.data?['paths'] as List?) ?? const []).map((e) => '$e').toList();
  }

  // ---- templates
  static Future<Template> duplicateTemplate(String id) async =>
      Template.fromJson((await _dio.post<Json>('/templates/$id/duplicate')).data!);

  static Future<Template> setDefaultTemplate(String id, bool isDefault) async {
    final r = isDefault ? await _dio.post<Json>('/templates/$id/default') : await _dio.delete<Json>('/templates/$id/default');
    return Template.fromJson(r.data!);
  }

  // ---- users
  static Future<void> approveUser(String id) => _dio.post('/users/$id/approve');
  static Future<void> unblockUser(String id) => _dio.post('/users/$id/unblock');

  // ---- images that need the access token
  static final _imageCache = <String, Uint8List>{};

  static Future<Uint8List> bytes(String path, {String? cacheKey}) async {
    final key = cacheKey ?? path;
    final hit = _imageCache[key];
    if (hit != null) return hit;
    final r = await _dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes));
    final data = Uint8List.fromList(r.data!);
    if (_imageCache.length > 80) _imageCache.remove(_imageCache.keys.first);
    _imageCache[key] = data;
    return data;
  }
}
