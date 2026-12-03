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
    this.motivoRechazo,
    this.codigoProveedor,
    this.referencia,
    this.servicio,
    this.leyenda,
    this.urlLogo,
    this.localOnly = false,
  });

  final int folioTransaccion;
  final String upc;
  final String producto;
  final double monto;
  final String estatus;
  final String? numAutorizacion;
  final DateTime? fecha;
  final String? motivoRechazo;
  final String? codigoProveedor;
  final String? referencia;
  final String? servicio;
  final String? leyenda;
  final String? urlLogo;
  final bool localOnly;

  String get normalizedStatus => estatus.trim().toUpperCase();

  bool get isSuccessful => normalizedStatus == 'EXITOSA';

  bool get isRejected =>
      normalizedStatus == 'RECHAZADA' ||
      normalizedStatus == 'FALLIDA' ||
      normalizedStatus == 'ERROR' ||
      normalizedStatus == 'CANCELADA';

  bool get isPending =>
      normalizedStatus == 'PENDIENTE' || normalizedStatus == 'EN_PROCESO';

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    final rawAuth = json['numAutorizacion']?.toString().trim();
    final cleanAuth = (rawAuth != null && rawAuth.isNotEmpty) ? rawAuth : null;
    return HistoryItem(
      folioTransaccion: (json['folioTransaccion'] as num?)?.toInt() ?? 0,
      upc: json['upc']?.toString() ?? '',
      producto: json['producto']?.toString() ?? '',
      monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
      estatus: json['estatus']?.toString() ?? 'PENDIENTE',
      numAutorizacion: cleanAuth,
      fecha: json['fecha'] != null
          ? DateTime.tryParse(json['fecha'].toString())
          : null,
      motivoRechazo: (json['motivoRechazo'] ??
              json['mensajeError'] ??
              json['mensaje'] ??
              json['detalle'])
          ?.toString(),
      codigoProveedor: json['codigoProveedor']?.toString(),
      referencia: (json['referencia'] ?? json['telefono'])?.toString(),
      servicio: json['servicio']?.toString(),
      leyenda: (json['leyenda'] ?? json['legend'])?.toString(),
      urlLogo: json['urlLogo']?.toString(),
    );
  }

  @override
  List<Object?> get props => [
        folioTransaccion,
        upc,
        producto,
        estatus,
        monto,
        motivoRechazo,
        localOnly,
      ];
}

abstract class HistoryRepository {
  Future<List<HistoryItem>> getSuccessfulHistory({
    required String numeroCuenta,
    int page = 0,
    int limit = 20,
    bool soloExitosas = false,
  });
}

class GetHistoryUseCase {
  const GetHistoryUseCase(this._repository);
  final HistoryRepository _repository;

  Future<List<HistoryItem>> call({
    required String numeroCuenta,
    int page = 0,
    int limit = 20,
    bool soloExitosas = false,
  }) =>
      _repository.getSuccessfulHistory(
        numeroCuenta: numeroCuenta,
        page: page,
        limit: limit,
        soloExitosas: soloExitosas,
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
    bool soloExitosas = false,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.transactionHistory,
      data: {
        'numeroCuenta': numeroCuenta,
        'limite': limit,
        'pagina': page,
        'soloExitosas': soloExitosas,
      },
    );
    final raw = response.data?['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(HistoryItem.fromJson)
        .toList();
  }
}
