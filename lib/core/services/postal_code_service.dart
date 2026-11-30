import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import '../config/app_config.dart';
import '../validators/backend_validators.dart';

class PostalCodeLookupResult extends Equatable {
  const PostalCodeLookupResult({
    required this.codigoPostal,
    required this.pais,
    required this.estadoNombre,
    required this.estadoEnum,
    required this.municipio,
    required this.ciudad,
    required this.localidad,
    required this.colonias,
  });

  final String codigoPostal;
  final String pais;
  final String estadoNombre;
  final String estadoEnum;
  final String municipio;
  final String ciudad;
  final String localidad;
  final List<String> colonias;

  @override
  List<Object?> get props => [
        codigoPostal,
        pais,
        estadoNombre,
        estadoEnum,
        municipio,
        ciudad,
        localidad,
        colonias,
      ];
}

class PostalCodeException implements Exception {
  const PostalCodeException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PostalCodeService {
  PostalCodeService({Dio? dio, String? apiUrl, String? apiKey})
      : _apiUrl = apiUrl ?? AppConfig.postaliaApiUrl,
        _apiKey = apiKey ?? AppConfig.postaliaApiKey,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 12),
                headers: const {'Accept': 'application/json'},
              ),
            );

  final Dio _dio;
  final String _apiUrl;
  final String _apiKey;
  final Map<String, PostalCodeLookupResult> _cache = {};

  static const List<MapEntry<String, String>> estadosMexico = [
    MapEntry('AGUASCALIENTES', 'Aguascalientes'),
    MapEntry('BAJA_CALIFORNIA', 'Baja California'),
    MapEntry('BAJA_CALIFORNIA_SUR', 'Baja California Sur'),
    MapEntry('CAMPECHE', 'Campeche'),
    MapEntry('CHIAPAS', 'Chiapas'),
    MapEntry('CHIHUAHUA', 'Chihuahua'),
    MapEntry('CIUDAD_DE_MEXICO', 'Ciudad de México'),
    MapEntry('COAHUILA', 'Coahuila'),
    MapEntry('COLIMA', 'Colima'),
    MapEntry('DURANGO', 'Durango'),
    MapEntry('ESTADO_DE_MEXICO', 'Estado de México'),
    MapEntry('GUANAJUATO', 'Guanajuato'),
    MapEntry('GUERRERO', 'Guerrero'),
    MapEntry('HIDALGO', 'Hidalgo'),
    MapEntry('JALISCO', 'Jalisco'),
    MapEntry('MICHOACAN', 'Michoacán'),
    MapEntry('MORELOS', 'Morelos'),
    MapEntry('NAYARIT', 'Nayarit'),
    MapEntry('NUEVO_LEON', 'Nuevo León'),
    MapEntry('OAXACA', 'Oaxaca'),
    MapEntry('PUEBLA', 'Puebla'),
    MapEntry('QUERETARO', 'Querétaro'),
    MapEntry('QUINTANA_ROO', 'Quintana Roo'),
    MapEntry('SAN_LUIS_POTOSI', 'San Luis Potosí'),
    MapEntry('SINALOA', 'Sinaloa'),
    MapEntry('SONORA', 'Sonora'),
    MapEntry('TABASCO', 'Tabasco'),
    MapEntry('TAMAULIPAS', 'Tamaulipas'),
    MapEntry('TLAXCALA', 'Tlaxcala'),
    MapEntry('VERACRUZ', 'Veracruz'),
    MapEntry('YUCATAN', 'Yucatán'),
    MapEntry('ZACATECAS', 'Zacatecas'),
  ];

  Future<PostalCodeLookupResult> lookup(String rawCp) async {
    final cp = rawCp.replaceAll(RegExp(r'\D'), '');
    if (cp.length != 5) {
      throw const PostalCodeException(
        'Ingresa un código postal válido de 5 dígitos.',
      );
    }

    final cached = _cache[cp];
    if (cached != null) return cached;

    try {
      final base = _apiUrl.endsWith('/')
          ? _apiUrl.substring(0, _apiUrl.length - 1)
          : _apiUrl;

      final headers = <String, String>{'Accept': 'application/json'};
      if (_apiKey.trim().isNotEmpty) {
        headers['Authorization'] = 'Bearer ${_apiKey.trim()}';
      }

      final response = await _dio.get<dynamic>(
        '$base/$cp',
        options: Options(headers: headers),
      );

      final parsed = _parseResponse(cp, response.data);
      _cache[cp] = parsed;
      return parsed;
    } on PostalCodeException {
      rethrow;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404) {
        throw PostalCodeException(
          'No se encontró información para el código postal $cp.',
        );
      }
      if (status == 401 || status == 403) {
        throw const PostalCodeException(
          'Error de autenticación con el servicio de códigos postales.',
        );
      }
      if (status == 429) {
        throw const PostalCodeException(
          'Se alcanzó el límite de consultas de código postal. Intenta en unos segundos.',
        );
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw const PostalCodeException(
          'Tiempo de espera agotado al consultar el código postal.',
        );
      }
      throw const PostalCodeException(
        'No fue posible consultar el código postal. Puedes llenar la dirección manualmente.',
      );
    } catch (_) {
      throw const PostalCodeException(
        'No fue posible interpretar los datos del código postal.',
      );
    }
  }

  PostalCodeLookupResult _parseResponse(String cp, dynamic raw) {
    Map<String, dynamic> map;
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is Map<String, dynamic>) {
        map = raw['data'] as Map<String, dynamic>;
      } else {
        map = raw;
      }
    } else {
      throw PostalCodeException(
        'No se encontró información para el código postal $cp.',
      );
    }

    final estadoRaw =
        (map['estado'] ?? map['state'] ?? map['entidad'] ?? '').toString().trim();
    final municipioRaw =
        (map['municipio'] ?? map['alcaldia'] ?? map['municipality'] ?? '')
            .toString()
            .trim();
    final ciudadRaw =
        (map['ciudad'] ?? map['city'] ?? map['localidad'] ?? municipioRaw)
            .toString()
            .trim();
    final localidadRaw =
        (map['localidad'] ?? map['zona'] ?? ciudadRaw).toString().trim();
    final paisRaw = (map['pais'] ?? 'México').toString().trim();

    final coloniasRaw = map['colonias'] ?? map['asentamientos'] ?? const [];
    final colonias = <String>[];
    if (coloniasRaw is List) {
      for (final item in coloniasRaw) {
        String name = '';
        if (item is String) {
          name = item.trim();
        } else if (item is Map) {
          name = (item['nombre'] ?? item['colonia'] ?? item['asentamiento'] ?? '')
              .toString()
              .trim();
        }
        if (name.isNotEmpty) {
          final formatted = BackendValidators.toTitleCase(name);
          if (!colonias.contains(formatted)) {
            colonias.add(formatted);
          }
        }
      }
    }

    final estadoEnum = mapStateNameToEnum(estadoRaw);
    if (estadoEnum.isEmpty && municipioRaw.isEmpty && colonias.isEmpty) {
      throw PostalCodeException(
        'No se encontró información para el código postal $cp.',
      );
    }

    return PostalCodeLookupResult(
      codigoPostal: cp,
      pais: BackendValidators.toTitleCase(paisRaw.isEmpty ? 'México' : paisRaw),
      estadoNombre: BackendValidators.toTitleCase(estadoRaw),
      estadoEnum: estadoEnum,
      municipio: BackendValidators.toTitleCase(municipioRaw),
      ciudad: BackendValidators.toTitleCase(
        ciudadRaw.isEmpty ? municipioRaw : ciudadRaw,
      ),
      localidad: BackendValidators.toTitleCase(
        localidadRaw.isEmpty ? ciudadRaw : localidadRaw,
      ),
      colonias: colonias,
    );
  }

  static String mapStateNameToEnum(String rawState) {
    final normalized = _normalizeKey(rawState);
    if (normalized.isEmpty) return '';

    const aliases = <String, String>{
      'CDMX': 'CIUDAD_DE_MEXICO',
      'DF': 'CIUDAD_DE_MEXICO',
      'DISTRITO_FEDERAL': 'CIUDAD_DE_MEXICO',
      'CIUDAD_DE_MEXICO': 'CIUDAD_DE_MEXICO',
      'MEXICO': 'ESTADO_DE_MEXICO',
      'EDOMEX': 'ESTADO_DE_MEXICO',
      'ESTADO_DE_MEXICO': 'ESTADO_DE_MEXICO',
      'COAHUILA_DE_ZARAGOZA': 'COAHUILA',
      'MICHOACAN_DE_OCAMPO': 'MICHOACAN',
      'VERACRUZ_DE_IGNACIO_DE_LA_LLAVE': 'VERACRUZ',
    };

    if (aliases.containsKey(normalized)) {
      return aliases[normalized]!;
    }

    for (final entry in estadosMexico) {
      if (entry.key == normalized || _normalizeKey(entry.value) == normalized) {
        return entry.key;
      }
    }
    for (final entry in estadosMexico) {
      if (normalized.contains(entry.key) || entry.key.contains(normalized)) {
        return entry.key;
      }
    }
    return '';
  }

  static String _normalizeKey(String input) {
    const replacements = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ü': 'u',
      'ñ': 'n',
      'Á': 'A',
      'É': 'E',
      'Í': 'I',
      'Ó': 'O',
      'Ú': 'U',
      'Ü': 'U',
      'Ñ': 'N',
    };
    var out = input.trim();
    replacements.forEach((k, v) => out = out.replaceAll(k, v));
    return out
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }
}
