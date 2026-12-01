import 'package:equatable/equatable.dart';

class PurchaseRequest extends Equatable {
  const PurchaseRequest({
    required this.numeroCuenta,
    required this.idProducto,
    required this.idServicio,
    required this.telefonoOreferencia,
    this.monto,
    required this.passwordOPin,
    required this.claveIdempotencia,
  });

  final String numeroCuenta;
  final String idProducto;
  final String idServicio;
  final String telefonoOreferencia;
  final double? monto;
  final String passwordOPin;
  final String claveIdempotencia;

  Map<String, dynamic> toJson() => {
        'numeroCuenta': numeroCuenta.trim(),
        'idProducto': idProducto.trim(),
        'idServicio': idServicio.trim(),
        'telefonoOreferencia': telefonoOreferencia.trim(),
        if (monto != null) 'monto': double.parse(monto!.toStringAsFixed(2)),
        'passwordOPin': passwordOPin.trim(),
        'claveIdempotencia': claveIdempotencia,
      };

  @override
  List<Object?> get props => [
        numeroCuenta,
        idProducto,
        idServicio,
        telefonoOreferencia,
        monto,
        claveIdempotencia,
      ];
}

enum TransactionOutcomeType {
  success,
  pending,
  rejected,
  communicationError,
  timeout,
}

class PurchaseResponse extends Equatable {
  const PurchaseResponse({
    required this.folioTransaccion,
    required this.numeroCuenta,
    required this.claveIdempotencia,
    required this.upc,
    this.idTxGestoPago,
    this.numAutorizacion,
    required this.producto,
    required this.monto,
    this.saldoAnterior,
    this.nuevoSaldo,
    this.fecha,
    required this.estatus,
    required this.mensaje,
  });

  final int folioTransaccion;
  final String numeroCuenta;
  final String claveIdempotencia;
  final String upc;
  final String? idTxGestoPago;
  final String? numAutorizacion;
  final String producto;
  final double monto;
  final double? saldoAnterior;
  final double? nuevoSaldo;
  final DateTime? fecha;
  final String estatus;
  final String mensaje;

  bool get isSuccessful => estatus.toUpperCase() == 'EXITOSA';
  bool get isPending =>
      estatus.toUpperCase() == 'PENDIENTE' ||
      estatus.toUpperCase() == 'PENDIENTE_CONCILIACION';

  factory PurchaseResponse.fromJson(Map<String, dynamic> json) => PurchaseResponse(
        folioTransaccion: (json['folioTransaccion'] as num?)?.toInt() ?? 0,
        numeroCuenta: json['numeroCuenta']?.toString() ?? '',
        claveIdempotencia: json['claveIdempotencia']?.toString() ?? '',
        upc: json['upc']?.toString() ?? '',
        idTxGestoPago: json['idTxGestoPago']?.toString(),
        numAutorizacion: json['numAutorizacion']?.toString(),
        producto: json['producto']?.toString() ?? '',
        monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
        saldoAnterior: (json['saldoAnterior'] as num?)?.toDouble(),
        nuevoSaldo: (json['nuevoSaldo'] as num?)?.toDouble(),
        fecha: json['fecha'] != null ? DateTime.tryParse(json['fecha'].toString()) : null,
        estatus: json['estatus']?.toString() ?? '',
        mensaje: json['mensaje']?.toString() ?? '',
      );

  @override
  List<Object?> get props => [folioTransaccion, claveIdempotencia, estatus, upc];
}

class TransactionTicket extends Equatable {
  const TransactionTicket({
    required this.titulo,
    required this.folio,
    required this.upc,
    this.numeroAutorizacion,
    this.idTransaccionProveedor,
    required this.servicio,
    required this.producto,
    this.urlLogo,
    required this.referenciaOTelefono,
    required this.monto,
    this.saldoDisponible,
    required this.numeroCuenta,
    this.fechaOperacion,
    required this.estatus,
    this.mensaje,
    this.codigoRespuesta,
    this.leyenda,
    required this.emisor,
  });

  final String titulo;
  final int folio;
  final String upc;
  final String? numeroAutorizacion;
  final String? idTransaccionProveedor;
  final String servicio;
  final String producto;
  final String? urlLogo;
  final String referenciaOTelefono;
  final double monto;
  final double? saldoDisponible;
  final String numeroCuenta;
  final DateTime? fechaOperacion;
  final String estatus;
  final String? mensaje;
  final String? codigoRespuesta;
  final String? leyenda;
  final String emisor;

  String? resolvedLogoUrl(String apiBaseUrl) {
    final raw = urlLogo?.trim() ?? '';
    if (raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    final path = raw.startsWith('/') ? raw : '/$raw';
    return '$apiBaseUrl$path';
  }

  factory TransactionTicket.fromJson(Map<String, dynamic> json) => TransactionTicket(
        titulo: json['titulo']?.toString() ?? 'Comprobante de Operación',
        folio: (json['folio'] as num?)?.toInt() ?? 0,
        upc: json['upc']?.toString() ?? '',
        numeroAutorizacion: json['numeroAutorizacion']?.toString(),
        idTransaccionProveedor: json['idTransaccionProveedor']?.toString(),
        servicio: json['servicio']?.toString() ?? '',
        producto: json['producto']?.toString() ?? '',
        urlLogo: json['urlLogo']?.toString(),
        referenciaOTelefono: json['referenciaOTelefono']?.toString() ?? '',
        monto: (json['monto'] as num?)?.toDouble() ?? 0.0,
        saldoDisponible: (json['saldoDisponible'] as num?)?.toDouble(),
        numeroCuenta: json['numeroCuenta']?.toString() ?? '',
        fechaOperacion: json['fechaOperacion'] != null
            ? DateTime.tryParse(json['fechaOperacion'].toString())
            : null,
        estatus: json['estatus']?.toString() ?? '',
        mensaje: json['mensaje']?.toString(),
        codigoRespuesta: json['codigoRespuesta']?.toString(),
        leyenda: json['leyenda']?.toString(),
        emisor: json['emisor']?.toString() ?? 'GestoPago',
      );

  @override
  List<Object?> get props => [folio, upc, estatus, monto, urlLogo];
}
