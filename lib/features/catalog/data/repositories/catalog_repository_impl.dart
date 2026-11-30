import '../../../../core/config/app_config.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/catalog_product.dart';
import '../../domain/repositories/catalog_repository.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this._client, {Duration? cacheTtl})
      : _cacheTtl = cacheTtl ?? AppConfig.catalogCacheTtl;

  final DioClient _client;
  final Duration _cacheTtl;

  List<CatalogProduct>? _cache;
  DateTime? _cacheTimestamp;

  @override
  Future<List<CatalogProduct>> getCatalog({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _cache != null &&
        _cacheTimestamp != null &&
        now.difference(_cacheTimestamp!) < _cacheTtl) {
      return _cache!;
    }

    final response = await _client.get<List<dynamic>>(ApiEndpoints.catalog);
    final raw = response.data ?? const [];
    final items = raw
        .whereType<Map<String, dynamic>>()
        .map(CatalogProduct.fromJson)
        .toList();

    _cache = items;
    _cacheTimestamp = now;
    return items;
  }

  @override
  void clearCache() {
    _cache = null;
    _cacheTimestamp = null;
  }
}
