import 'package:equatable/equatable.dart';

class CatalogProduct extends Equatable {
  const CatalogProduct({
    required this.id,
    required this.servicio,
    required this.nombreProducto,
    required this.idServicio,
    required this.idProducto,
    required this.idCatTipoServicio,
    required this.tipoFront,
    required this.hasDigitoVerificador,
    required this.precioRaw,
    required this.showAyuda,
    required this.tipoReferencia,
    required this.legend,
    required this.urlLogo,
  });

  final String id;
  final String servicio;
  final String nombreProducto;
  final String idServicio;
  final String idProducto;
  final String idCatTipoServicio;
  final String tipoFront;
  final String hasDigitoVerificador;
  final String precioRaw;
  final String showAyuda;
  final String tipoReferencia;
  final String legend;
  final String urlLogo;

  bool get isOpenAmount => tipoFront.trim() != '1';

  bool get isReferencePayment {
    final cat = idCatTipoServicio.trim();
    return cat == '10' || cat == '11';
  }

  double? get fixedPrice {
    final parsed = double.tryParse(precioRaw.trim());
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  bool get isAvailable => isOpenAmount || fixedPrice != null;

  String get category => servicio.trim().isEmpty ? 'Otros' : servicio.trim();

  String get targetFieldLabel {
    if (isReferencePayment || isOpenAmount) {
      return 'Número de referencia o cuenta de servicio';
    }
    return 'Teléfono móvil (10 dígitos)';
  }

  String resolveLogoUrl(String apiBaseUrl) {
    if (urlLogo.startsWith('http://') || urlLogo.startsWith('https://')) {
      return urlLogo;
    }
    if (urlLogo.isNotEmpty) {
      final path = urlLogo.startsWith('/') ? urlLogo : '/$urlLogo';
      return '$apiBaseUrl$path';
    }
    return '$apiBaseUrl/gestopago/logo/${idServicio.isEmpty ? '79' : idServicio}';
  }

  factory CatalogProduct.fromJson(Map<String, dynamic> json) => CatalogProduct(
        id: json['id']?.toString() ?? '',
        servicio: json['servicio']?.toString() ?? '',
        nombreProducto: json['nombreProducto']?.toString() ?? '',
        idServicio: json['idServicio']?.toString() ?? '',
        idProducto: json['idProducto']?.toString() ?? '',
        idCatTipoServicio: json['idCatTipoServicio']?.toString() ?? '',
        tipoFront: json['tipoFront']?.toString() ?? '1',
        hasDigitoVerificador: json['hasDigitoVerificador']?.toString() ?? 'false',
        precioRaw: json['precio']?.toString() ?? '',
        showAyuda: json['showAyuda']?.toString() ?? 'false',
        tipoReferencia: json['tipoReferencia']?.toString() ?? '',
        legend: json['legend']?.toString() ?? '',
        urlLogo: json['urlLogo']?.toString() ?? '',
      );

  @override
  List<Object?> get props => [idProducto, idServicio, nombreProducto, precioRaw];
}
