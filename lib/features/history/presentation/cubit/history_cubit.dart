import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/app_exception.dart';
import '../../data/history_repository_impl.dart';

class HistoryState extends Equatable {
  const HistoryState({
    this.items = const [],
    this.currentPage = 0,
    this.pageSize = 20,
    this.hasMore = true,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.activeAccountNumber,
  });

  final List<HistoryItem> items;
  final int currentPage;
  final int pageSize;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final String? activeAccountNumber;

  HistoryState copyWith({
    List<HistoryItem>? items,
    int? currentPage,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    String? activeAccountNumber,
    bool clearError = false,
  }) {
    return HistoryState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      pageSize: pageSize,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      activeAccountNumber: activeAccountNumber ?? this.activeAccountNumber,
    );
  }

  @override
  List<Object?> get props => [
        items,
        currentPage,
        hasMore,
        isLoading,
        isLoadingMore,
        errorMessage,
        activeAccountNumber,
      ];
}

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._getHistoryUseCase) : super(const HistoryState());

  final GetHistoryUseCase _getHistoryUseCase;

  Future<void> loadInitial(String numeroCuenta) async {
    if (state.isLoading) return;
    emit(state.copyWith(
      isLoading: true,
      activeAccountNumber: numeroCuenta,
      clearError: true,
    ));

    try {
      final result = await _getHistoryUseCase(
        numeroCuenta: numeroCuenta,
        page: 0,
        limit: state.pageSize,
      );
      emit(state.copyWith(
        items: result,
        currentPage: 0,
        hasMore: result.length >= state.pageSize,
        isLoading: false,
      ));
    } on AppException catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.message));
    } catch (_) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'No se pudo consultar el historial de compras.',
      ));
    }
  }

  Future<void> loadMore() async {
    final account = state.activeAccountNumber;
    if (account == null || state.isLoading || state.isLoadingMore || !state.hasMore) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true, clearError: true));
    final nextPage = state.currentPage + 1;
    try {
      final nextItems = await _getHistoryUseCase(
        numeroCuenta: account,
        page: nextPage,
        limit: state.pageSize,
      );
      final combined = [...state.items, ...nextItems];
      emit(state.copyWith(
        items: combined,
        currentPage: nextPage,
        hasMore: nextItems.length >= state.pageSize,
        isLoadingMore: false,
      ));
    } on AppException catch (e) {
      emit(state.copyWith(isLoadingMore: false, errorMessage: e.message));
    } catch (_) {
      emit(state.copyWith(
        isLoadingMore: false,
        errorMessage: 'Error al cargar más registros.',
      ));
    }
  }

  void reset() {
    emit(const HistoryState());
  }
}
