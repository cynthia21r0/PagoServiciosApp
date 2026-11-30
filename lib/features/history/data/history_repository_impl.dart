import 'package:equatable/equatable.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';

class HistoryItem extends Equatable {
  const HistoryItem({
    required this.folioTransaccion,
    required this.upc,
    required this.producto,
    required this.monto,
    required this.estatus,
    this.numAutorizacion,
    this.fecha,
  });

  final int folioTransaccion;
  final String upc;
  final String producto;
  final double monto;
  final String estatus;
  final String? numAutorizacion;
  final DateTime? fecha;

  bool get isSuccessful => estatus.toUpperCase() == 'EXITOSA';

  factory HistoryItem.fromJson(Map<String, dynamic> json) => HistoryItem(
        folioTransaccion: (json['folioTransaccion'] as num?)?.toInt() ?? 0,
        upc: json['upc']?.toString() ?? '',
        producto: json['producto']?.toString() ?? '',
        monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
        estatus: json['estatus']?.toString() ?? '',
        numAutorizacion: json['numAutorizacion']?.toString(),
        fecha: json['fecha'] != null ? DateTime.tryParse(json['fecha'].toString()) : null,
      );

  @override
  List<Object?> get props => [folioTransaccion, upc, estatus, monto];
}

abstract class HistoryRepository {
  Future<List<HistoryItem>> getSuccessfulHistory({
    required String numeroCuenta,
    int page = 0,
    int limit = 20,
  });
}

class GetHistoryUseCase {
  const GetHistoryUseCase(this._repository);
  final HistoryRepository _repository;

  Future<List<HistoryItem>> call({
    required String numeroCuenta,
    int page = 0,
    int limit = 20,
  }) =>
      _repository.getSuccessfulHistory(
        numeroCuenta: numeroCuenta,
        page: page,
        limit: limit,
      );
}

class HistoryRepositoryImpl implements HistoryRepository {
  const HistoryRepositoryImpl(this._client);

  final DioClient _client;

  @override
  Future<List<HistoryItem>> getSuccessfulHistory({
    required String numeroCuenta,
    int page = 0,
    int limit = 20,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.transactionHistory,
      data: {
        'numeroCuenta': numeroCuenta,
        'limite': limit,
        'pagina': page,
        'soloExitosas': true,
      },
    );
    final raw = response.data?['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(HistoryItem.fromJson)
        .where((item) => item.isSuccessful)
        .toList();
  }
}
