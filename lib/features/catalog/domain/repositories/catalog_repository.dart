import '../entities/catalog_product.dart';

abstract class CatalogRepository {
  Future<List<CatalogProduct>> getCatalog({bool forceRefresh = false});
  void clearCache();
}

class GetCatalogUseCase {
  const GetCatalogUseCase(this._repository);
  final CatalogRepository _repository;

  Future<List<CatalogProduct>> call({bool forceRefresh = false}) =>
      _repository.getCatalog(forceRefresh: forceRefresh);
}
