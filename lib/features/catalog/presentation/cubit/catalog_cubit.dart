import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/catalog_product.dart';
import '../../domain/repositories/catalog_repository.dart';

class CatalogState extends Equatable {
  const CatalogState({
    this.allProducts = const [],
    this.filteredProducts = const [],
    this.visibleProducts = const [],
    this.categories = const [],
    this.selectedCategory = 'Todos',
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
  final List<String> categories;
  final String selectedCategory;
  final String searchQuery;
  final bool onlyAvailable;
  final int currentPage;
  final int pageSize;
  final bool isLoading;
  final String? errorMessage;

  bool get hasMore => visibleProducts.length < filteredProducts.length;

  CatalogState copyWith({
    List<CatalogProduct>? allProducts,
    List<CatalogProduct>? filteredProducts,
    List<CatalogProduct>? visibleProducts,
    List<String>? categories,
    String? selectedCategory,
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
      categories: categories ?? this.categories,
      selectedCategory: selectedCategory ?? this.selectedCategory,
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
        categories,
        selectedCategory,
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
      final categorySet = <String>{'Todos'};
      for (final p in products) {
        categorySet.add(p.category);
      }
      final sortedCats = categorySet.toList()
        ..sort((a, b) {
          if (a == 'Todos') return -1;
          if (b == 'Todos') return 1;
          return a.compareTo(b);
        });

      _applyFilters(
        allProducts: products,
        categories: sortedCats,
        selectedCategory: sortedCats.contains(state.selectedCategory)
            ? state.selectedCategory
            : 'Todos',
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
      categories: state.categories,
      selectedCategory: state.selectedCategory,
      searchQuery: query.trim(),
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void selectCategory(String category) {
    _applyFilters(
      allProducts: state.allProducts,
      categories: state.categories,
      selectedCategory: category,
      searchQuery: state.searchQuery,
      onlyAvailable: state.onlyAvailable,
      page: 1,
    );
  }

  void toggleOnlyAvailable(bool value) {
    _applyFilters(
      allProducts: state.allProducts,
      categories: state.categories,
      selectedCategory: state.selectedCategory,
      searchQuery: state.searchQuery,
      onlyAvailable: value,
      page: 1,
    );
  }

  void loadNextPage() {
    if (!state.hasMore) return;
    final nextPage = state.currentPage + 1;
    final end = (nextPage * state.pageSize).clamp(0, state.filteredProducts.length);
    emit(state.copyWith(
      currentPage: nextPage,
      visibleProducts: state.filteredProducts.sublist(0, end),
    ));
  }

  void _applyFilters({
    required List<CatalogProduct> allProducts,
    required List<String> categories,
    required String selectedCategory,
    required String searchQuery,
    required bool onlyAvailable,
    required int page,
  }) {
    final q = searchQuery.trim().toLowerCase();
    final filtered = allProducts.where((p) {
      if (selectedCategory != 'Todos' && p.category != selectedCategory) {
        return false;
      }
      if (onlyAvailable && !p.isAvailable) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchName = p.nombreProducto.toLowerCase().contains(q);
        final matchService = p.servicio.toLowerCase().contains(q);
        final matchLegend = p.legend.toLowerCase().contains(q);
        if (!matchName && !matchService && !matchLegend) return false;
      }
      return true;
    }).toList();

    final end = (page * state.pageSize).clamp(0, filtered.length);
    emit(state.copyWith(
      allProducts: allProducts,
      categories: categories,
      filteredProducts: filtered,
      visibleProducts: filtered.sublist(0, end),
      selectedCategory: selectedCategory,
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
