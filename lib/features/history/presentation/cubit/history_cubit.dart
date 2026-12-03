import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/app_exception.dart';
import '../../data/history_repository_impl.dart';

enum HistoryStatusFilter { all, successful, rejected, pending }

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
    this.statusFilter = HistoryStatusFilter.all,
    this.searchQuery = '',
  });

  final List<HistoryItem> items;
  final int currentPage;
  final int pageSize;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final String? activeAccountNumber;
  final HistoryStatusFilter statusFilter;
  final String searchQuery;

  List<HistoryItem> get filteredItems {
    final q = searchQuery.trim().toLowerCase();
    return items.where((item) {
      final matchesFilter = switch (statusFilter) {
        HistoryStatusFilter.all => true,
        HistoryStatusFilter.successful => item.isSuccessful,
        HistoryStatusFilter.rejected => item.isRejected,
        HistoryStatusFilter.pending => item.isPending,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return item.producto.toLowerCase().contains(q) ||
          item.upc.toLowerCase().contains(q) ||
          item.folioTransaccion.toString().contains(q) ||
          (item.numAutorizacion?.toLowerCase().contains(q) ?? false) ||
          (item.motivoRechazo?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  HistoryState copyWith({
    List<HistoryItem>? items,
    int? currentPage,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    String? activeAccountNumber,
    HistoryStatusFilter? statusFilter,
    String? searchQuery,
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
      statusFilter: statusFilter ?? this.statusFilter,
      searchQuery: searchQuery ?? this.searchQuery,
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
        statusFilter,
        searchQuery,
      ];
}

class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._getHistoryUseCase) : super(const HistoryState());

  final GetHistoryUseCase _getHistoryUseCase;
  final List<HistoryItem> _localRejectedAttempts = [];

  Future<void> loadInitial(String numeroCuenta) async {
    if (state.isLoading) return;
    if (state.activeAccountNumber != null &&
        state.activeAccountNumber != numeroCuenta) {
      _localRejectedAttempts.clear();
    }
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
        soloExitosas: false,
      );
      final merged = _mergeWithLocalRejected(result);
      emit(state.copyWith(
        items: merged,
        currentPage: 0,
        hasMore: result.length >= state.pageSize,
        isLoading: false,
      ));
    } on AppException catch (e) {
      emit(state.copyWith(
        items: _mergeWithLocalRejected(const []),
        isLoading: false,
        errorMessage: e.message,
      ));
    } catch (_) {
      emit(state.copyWith(
        items: _mergeWithLocalRejected(const []),
        isLoading: false,
        errorMessage: 'No se pudo consultar el historial de operaciones.',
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
        soloExitosas: false,
      );
      final backendExisting = state.items.where((i) => !i.localOnly).toList();
      final merged = _mergeWithLocalRejected([...backendExisting, ...nextItems]);
      emit(state.copyWith(
        items: merged,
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

  void recordRejectedAttempt({
    required String upc,
    required String producto,
    required double monto,
    required String motivoRechazo,
    String? codigoProveedor,
    String? referencia,
    String? servicio,
    String? leyenda,
    String? urlLogo,
  }) {
    final localItem = HistoryItem(
      folioTransaccion: -DateTime.now().millisecondsSinceEpoch,
      upc: upc,
      producto: producto,
      monto: monto,
      estatus: 'RECHAZADA',
      fecha: DateTime.now(),
      motivoRechazo: motivoRechazo,
      codigoProveedor: codigoProveedor,
      referencia: referencia,
      servicio: servicio,
      leyenda: leyenda,
      urlLogo: urlLogo,
      localOnly: true,
    );
    _localRejectedAttempts.insert(0, localItem);
    final backendExisting = state.items.where((i) => !i.localOnly).toList();
    emit(state.copyWith(items: _mergeWithLocalRejected(backendExisting)));
  }

  void setStatusFilter(HistoryStatusFilter filter) {
    emit(state.copyWith(statusFilter: filter));
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query.trim()));
  }

  List<HistoryItem> _mergeWithLocalRejected(List<HistoryItem> backendItems) {
    const fiveMinutesSeconds = 5 * 60;
    const sixHoursSeconds = 6 * 60 * 60;

    final enrichedBackend = List<HistoryItem>.from(backendItems);
    final uniqueLocals = <HistoryItem>[];

    for (final local in _localRejectedAttempts) {
      final matchedIdx = enrichedBackend.indexWhere((remote) {
        if (!remote.isRejected) return false;
        final sameProduct = remote.producto.trim().toLowerCase() ==
            local.producto.trim().toLowerCase();
        final sameAmount = (remote.monto - local.monto).abs() <= 0.01;
        if (!sameProduct || !sameAmount) return false;
        if (remote.fecha != null && local.fecha != null) {
          final diffSec = remote.fecha!.difference(local.fecha!).inSeconds.abs();
          return diffSec <= fiveMinutesSeconds ||
              (diffSec - sixHoursSeconds).abs() <= fiveMinutesSeconds;
        }
        return true;
      });

      if (matchedIdx >= 0) {
        final remote = enrichedBackend[matchedIdx];
        if ((remote.motivoRechazo == null || remote.motivoRechazo!.isEmpty) &&
                local.motivoRechazo != null ||
            (remote.leyenda == null || remote.leyenda!.isEmpty) &&
                local.leyenda != null) {
          enrichedBackend[matchedIdx] = HistoryItem(
            folioTransaccion: remote.folioTransaccion,
            upc: remote.upc,
            producto: remote.producto,
            monto: remote.monto,
            estatus: remote.estatus,
            numAutorizacion: remote.numAutorizacion,
            fecha: remote.fecha,
            motivoRechazo: (remote.motivoRechazo != null &&
                    remote.motivoRechazo!.isNotEmpty)
                ? remote.motivoRechazo
                : local.motivoRechazo,
            codigoProveedor: remote.codigoProveedor ?? local.codigoProveedor,
            referencia: remote.referencia ?? local.referencia,
            servicio: remote.servicio ?? local.servicio,
            leyenda: (remote.leyenda != null && remote.leyenda!.isNotEmpty)
                ? remote.leyenda
                : local.leyenda,
            urlLogo: remote.urlLogo ?? local.urlLogo,
          );
        }
      } else {
        uniqueLocals.add(local);
      }
    }

    final combined = [...uniqueLocals, ...enrichedBackend];
    combined.sort((a, b) {
      final da = a.fecha ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = b.fecha ?? DateTime.fromMillisecondsSinceEpoch(0);
      return db.compareTo(da);
    });
    return combined;
  }

  void reset() {
    _localRejectedAttempts.clear();
    emit(const HistoryState());
  }
}
