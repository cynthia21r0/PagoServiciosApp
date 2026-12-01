import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/app_exception.dart';
import '../../domain/catalog_filters.dart';
import '../../domain/entities/catalog_product.dart';
import '../../domain/repositories/catalog_repository.dart';

class ActiveFilterPill extends Equatable {
  const ActiveFilterPill({required this.key, required this.label});

  final String key;
  final String label;

  @override
  List<Object?> get props => [key, label];
}

class CatalogState extends Equatable {
  const CatalogState({
    this.allProducts = const [],
    this.filteredProducts = const [],
    this.visibleProducts = const [],
    this.categoryOptions = const [],
    this.subcategoryOptions = const [],
    this.serviceOptions = const [],
    this.selectedCategoryId = 'all',
    this.selectedSubcategoryId = 'all',
    this.selectedService = 'Todos',
    this.chargeType = ChargeTypeFilter.all,
    this.priceRange = PriceRangeFilter.all,
    this.sortBy = CatalogSortOption.nameAsc,
    this.searchQuery = '',
    this.onlyAvailable = false,
    this.currentPage = 1,
    this.pageSize = 20,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<CatalogProduct> allProducts;
  final List<CatalogProduct> filteredProducts;
  final List<CatalogProduct> visibleProducts;
  final List<CatalogFilterOption> categoryOptions;
  final List<CatalogFilterOption> subcategoryOptions;
  final List<CatalogFilterOption> serviceOptions;
  final String selectedCategoryId;
  final String selectedSubcategoryId;
  final String selectedService;
  final ChargeTypeFilter chargeType;
  final PriceRangeFilter priceRange;
  final CatalogSortOption sortBy;
  final String searchQuery;
  final bool onlyAvailable;
  final int currentPage;
  final int pageSize;
  final bool isLoading;
  final String? errorMessage;

  bool get hasMore => visibleProducts.length < filteredProducts.length;

  int get activeAdvancedCount {
    var count = 0;
    if (selectedService != 'Todos') count++;
    if (chargeType != ChargeTypeFilter.all) count++;
    if (priceRange != PriceRangeFilter.all) count++;
    if (sortBy != CatalogSortOption.nameAsc) count++;
    if (onlyAvailable) count++;
    return count;
  }

  List<ActiveFilterPill> get activeFilterPills {
    final pills = <ActiveFilterPill>[];
    if (searchQuery.trim().isNotEmpty) {
      pills.add(ActiveFilterPill(
        key: 'search',
        label: 'Búsqueda: "${searchQuery.trim()}"',
      ));
    }
    if (selectedCategoryId != 'all') {
      final cat = _findCategory(selectedCategoryId);
      if (cat != null) {
        pills.add(ActiveFilterPill(key: 'category', label: cat.label));
      }
    }
    if (selectedSubcategoryId != 'all') {
      final cat = _findCategory(selectedCategoryId);
      final sub = cat == null ? null : _findSubcategory(cat, selectedSubcategoryId);
      if (sub != null) {
        pills.add(ActiveFilterPill(key: 'subcategory', label: sub.label));
      }
    }
    if (selectedService != 'Todos') {
      pills.add(ActiveFilterPill(key: 'service', label: selectedService));
    }
    if (chargeType != ChargeTypeFilter.all) {
      pills.add(ActiveFilterPill(key: 'chargeType', label: chargeType.label));
    }
    if (priceRange != PriceRangeFilter.all) {
      pills.add(ActiveFilterPill(key: 'priceRange', label: priceRange.label));
    }
    if (onlyAvailable) {
      pills.add(const ActiveFilterPill(
        key: 'onlyAvailable',
        label: 'Solo disponibles',
      ));
    }
    return pills;
  }

  CatalogState copyWith({
    List<CatalogProduct>? allProducts,
    List<CatalogProduct>? filteredProducts,
    List<CatalogProduct>? visibleProducts,
    List<CatalogFilterOption>? categoryOptions,
    List<CatalogFilterOption>? subcategoryOptions,
    List<CatalogFilterOption>? serviceOptions,
    String? selectedCategoryId,
    String? selectedSubcategoryId,
    String? selectedService,
    ChargeTypeFilter? chargeType,
    PriceRangeFilter? priceRange,
    CatalogSortOption? sortBy,
    String? searchQuery,
    bool? onlyAvailable,
    int? currentPage,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CatalogState(
      allProducts: allProducts ?? this.allProducts,
      filteredProducts: filteredProducts ?? this.filteredProducts,
      visibleProducts: visibleProducts ?? this.visibleProducts,
      categoryOptions: categoryOptions ?? this.categoryOptions,
      subcategoryOptions: subcategoryOptions ?? this.subcategoryOptions,
      serviceOptions: serviceOptions ?? this.serviceOptions,
      selectedCategoryId: selectedCategoryId ?? this.selectedCategoryId,
      selectedSubcategoryId:
          selectedSubcategoryId ?? this.selectedSubcategoryId,
      selectedService: selectedService ?? this.selectedService,
      chargeType: chargeType ?? this.chargeType,
      priceRange: priceRange ?? this.priceRange,
      sortBy: sortBy ?? this.sortBy,
      searchQuery: searchQuery ?? this.searchQuery,
      onlyAvailable: onlyAvailable ?? this.onlyAvailable,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        allProducts,
        filteredProducts,
        visibleProducts,
        categoryOptions,
        subcategoryOptions,
        serviceOptions,
        selectedCategoryId,
        selectedSubcategoryId,
        selectedService,
        chargeType,
        priceRange,
        sortBy,
        searchQuery,
        onlyAvailable,
        currentPage,
        isLoading,
        errorMessage,
      ];
}

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this._getCatalogUseCase) : super(const CatalogState());

  final GetCatalogUseCase _getCatalogUseCase;

  Future<void> loadCatalog({bool forceRefresh = false}) async {
    if (state.isLoading) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final products = await _getCatalogUseCase(forceRefresh: forceRefresh);
      _applyFilters(
        allProducts: products,
        selectedCategoryId: state.selectedCategoryId,
        selectedSubcategoryId: state.selectedSubcategoryId,
        selectedService: state.selectedService,
        chargeType: state.chargeType,
        priceRange: state.priceRange,
        sortBy: state.sortBy,
        searchQuery: state.searchQuery,
        onlyAvailable: state.onlyAvailable,
        page: 1,
      );
    } on AppException catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.message));
    } catch (_) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'No se pudo cargar el catálogo de productos.',
      ));
    }
  }

  void updateSearch(String query) {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: state.selectedCategoryId,
      selectedSubcategoryId: state.selectedSubcategoryId,
      selectedService: state.selectedService,
      chargeType: state.chargeType,
      priceRange: state.priceRange,
      sortBy: state.sortBy,
      searchQuery: query.trim(),
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void selectCategory(String categoryId) {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: categoryId,
      selectedSubcategoryId: 'all',
      selectedService: 'Todos',
      chargeType: state.chargeType,
      priceRange: state.priceRange,
      sortBy: state.sortBy,
      searchQuery: state.searchQuery,
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void selectSubcategory(String subcategoryId) {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: state.selectedCategoryId,
      selectedSubcategoryId: subcategoryId,
      selectedService: 'Todos',
      chargeType: state.chargeType,
      priceRange: state.priceRange,
      sortBy: state.sortBy,
      searchQuery: state.searchQuery,
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void selectService(String serviceName) {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: state.selectedCategoryId,
      selectedSubcategoryId: state.selectedSubcategoryId,
      selectedService: serviceName,
      chargeType: state.chargeType,
      priceRange: state.priceRange,
      sortBy: state.sortBy,
      searchQuery: state.searchQuery,
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void selectChargeType(ChargeTypeFilter type) {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: state.selectedCategoryId,
      selectedSubcategoryId: state.selectedSubcategoryId,
      selectedService: state.selectedService,
      chargeType: type,
      priceRange:
          type == ChargeTypeFilter.open ? PriceRangeFilter.all : state.priceRange,
      sortBy: state.sortBy,
      searchQuery: state.searchQuery,
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void selectPriceRange(PriceRangeFilter range) {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: state.selectedCategoryId,
      selectedSubcategoryId: state.selectedSubcategoryId,
      selectedService: state.selectedService,
      chargeType: state.chargeType,
      priceRange: range,
      sortBy: state.sortBy,
      searchQuery: state.searchQuery,
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void selectSort(CatalogSortOption sort) {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: state.selectedCategoryId,
      selectedSubcategoryId: state.selectedSubcategoryId,
      selectedService: state.selectedService,
      chargeType: state.chargeType,
      priceRange: state.priceRange,
      sortBy: sort,
      searchQuery: state.searchQuery,
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void toggleOnlyAvailable(bool value) {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: state.selectedCategoryId,
      selectedSubcategoryId: state.selectedSubcategoryId,
      selectedService: state.selectedService,
      chargeType: state.chargeType,
      priceRange: state.priceRange,
      sortBy: state.sortBy,
      searchQuery: state.searchQuery,
      onlyAvailable: value,
      page: 1,
    );
  }

  void removeFilter(String key) {
    switch (key) {
      case 'search':
        updateSearch('');
        break;
      case 'category':
        selectCategory('all');
        break;
      case 'subcategory':
        selectSubcategory('all');
        break;
      case 'service':
        selectService('Todos');
        break;
      case 'chargeType':
        selectChargeType(ChargeTypeFilter.all);
        break;
      case 'priceRange':
        selectPriceRange(PriceRangeFilter.all);
        break;
      case 'onlyAvailable':
        toggleOnlyAvailable(false);
        break;
    }
  }

  void clearFilters() {
    _applyFilters(
      allProducts: state.allProducts,
      selectedCategoryId: 'all',
      selectedSubcategoryId: 'all',
      selectedService: 'Todos',
      chargeType: ChargeTypeFilter.all,
      priceRange: PriceRangeFilter.all,
      sortBy: CatalogSortOption.nameAsc,
      searchQuery: '',
      onlyAvailable: false,
      page: 1,
    );
  }

  void loadNextPage() {
    if (!state.hasMore) return;
    final nextPage = state.currentPage + 1;
    final end =
        (nextPage * state.pageSize).clamp(0, state.filteredProducts.length);
    emit(state.copyWith(
      currentPage: nextPage,
      visibleProducts: state.filteredProducts.sublist(0, end),
    ));
  }

  void _applyFilters({
    required List<CatalogProduct> allProducts,
    required String selectedCategoryId,
    required String selectedSubcategoryId,
    required String selectedService,
    required ChargeTypeFilter chargeType,
    required PriceRangeFilter priceRange,
    required CatalogSortOption sortBy,
    required String searchQuery,
    required bool onlyAvailable,
    required int page,
  }) {
    // 1. Base filters (search, availability, charge type, price range)
    final baseFiltered = allProducts.where((p) {
      if (onlyAvailable && !p.isAvailable) return false;
      if (!matchesChargeType(p, chargeType)) return false;
      if (!matchesPriceRange(p, priceRange)) return false;
      if (!matchesSearchQuery(p, searchQuery)) return false;
      return true;
    }).toList();

    // 2. Category counts (Nivel 1)
    final catCounts = <String, int>{};
    for (final p in baseFiltered) {
      final catId = classifyCatalogProduct(p).categoryId;
      catCounts[catId] = (catCounts[catId] ?? 0) + 1;
    }
    final categoryOptions = kCatalogCategories
        .map((c) => CatalogFilterOption(
              id: c.id,
              label: c.label,
              count: c.id == 'all' ? baseFiltered.length : (catCounts[c.id] ?? 0),
            ))
        .where(
            (c) => c.id == 'all' || c.count > 0 || c.id == selectedCategoryId)
        .toList();

    // 3. Category scope
    final categoryFiltered = selectedCategoryId == 'all'
        ? baseFiltered
        : baseFiltered
            .where((p) => classifyCatalogProduct(p).categoryId == selectedCategoryId)
            .toList();

    // 4. Subcategory counts (Nivel 2)
    final catDef = _findCategory(selectedCategoryId);
    final subcategoryOptions = <CatalogFilterOption>[];
    if (catDef != null && catDef.subcategories.isNotEmpty) {
      final subCounts = <String, int>{};
      for (final p in categoryFiltered) {
        final subId = classifyCatalogProduct(p).subcategoryId;
        subCounts[subId] = (subCounts[subId] ?? 0) + 1;
      }
      final subs = catDef.subcategories
          .map((s) => CatalogFilterOption(
                id: s.id,
                label: s.label,
                count: subCounts[s.id] ?? 0,
              ))
          .where((s) => s.count > 0 || s.id == selectedSubcategoryId)
          .toList();
      if (subs.isNotEmpty) {
        subcategoryOptions.add(CatalogFilterOption(
          id: 'all',
          label: 'Todas',
          count: categoryFiltered.length,
        ));
        subcategoryOptions.addAll(subs);
      }
    }

    // 5. Subcategory scope
    final subcategoryFiltered = selectedSubcategoryId == 'all'
        ? categoryFiltered
        : categoryFiltered
            .where((p) =>
                classifyCatalogProduct(p).subcategoryId == selectedSubcategoryId)
            .toList();

    // 6. Service / Brand options (Nivel 3)
    final serviceCounts = <String, int>{};
    for (final p in subcategoryFiltered) {
      final srv = p.category;
      serviceCounts[srv] = (serviceCounts[srv] ?? 0) + 1;
    }
    final serviceOptions = serviceCounts.entries
        .map((e) => CatalogFilterOption(id: e.key, label: e.key, count: e.value))
        .toList()
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));

    final effectiveService = selectedService == 'Todos' ||
            serviceCounts.containsKey(selectedService)
        ? selectedService
        : 'Todos';

    // 7. Service scope & sort
    final scoped = effectiveService == 'Todos'
        ? subcategoryFiltered
        : subcategoryFiltered
            .where((p) => p.category == effectiveService)
            .toList();
    final sorted = sortCatalogProducts(scoped, sortBy);

    final end = (page * state.pageSize).clamp(0, sorted.length);
    emit(state.copyWith(
      allProducts: allProducts,
      filteredProducts: sorted,
      visibleProducts: sorted.sublist(0, end),
      categoryOptions: categoryOptions,
      subcategoryOptions: subcategoryOptions,
      serviceOptions: serviceOptions,
      selectedCategoryId: selectedCategoryId,
      selectedSubcategoryId: selectedSubcategoryId,
      selectedService: effectiveService,
      chargeType: chargeType,
      priceRange: priceRange,
      sortBy: sortBy,
      searchQuery: searchQuery,
      onlyAvailable: onlyAvailable,
      currentPage: page,
      isLoading: false,
      clearError: true,
    ));
  }

  void reset() {
    emit(const CatalogState());
  }
}

CatalogCategoryDef? _findCategory(String id) {
  for (final c in kCatalogCategories) {
    if (c.id == id) return c;
  }
  return null;
}

CatalogSubcategoryDef? _findSubcategory(CatalogCategoryDef cat, String id) {
  for (final s in cat.subcategories) {
    if (s.id == id) return s;
  }
  return null;
}
