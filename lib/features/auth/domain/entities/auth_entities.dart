import 'package:equatable/equatable.dart';

class LoginChallenge extends Equatable {
  const LoginChallenge({
    required this.email,
    required this.preAuthToken,
    required this.message,
    required this.firstTime2fa,
    required this.activeSessionElsewhere,
    this.otpAuthUrl,
    this.totpSecret,
    this.maskedPhone,
    this.maskedEmail,
  });

  final String email;
  final String preAuthToken;
  final String message;
  final bool firstTime2fa;
  final bool activeSessionElsewhere;
  final String? otpAuthUrl;
  final String? totpSecret;
  final String? maskedPhone;
  final String? maskedEmail;

  @override
  List<Object?> get props => [
        email,
        preAuthToken,
        message,
        firstTime2fa,
        activeSessionElsewhere,
        otpAuthUrl,
        totpSecret,
        maskedPhone,
        maskedEmail,
      ];
}

class AuthSession extends Equatable {
  const AuthSession({
    required this.email,
    required this.token,
    this.hasPin = true,
  });

  final String email;
  final String token;
  final bool hasPin;

  @override
  List<Object?> get props => [email, token, hasPin];
}

class RegisterParams extends Equatable {
  const RegisterParams({
    required this.nombre,
    this.segundoNombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    required this.fechaNacimiento,
    required this.curp,
    required this.rfc,
    required this.correo,
    required this.telefono,
    required this.sexo,
    required this.estadoCivil,
    this.ocupacion,
    this.ingresoMensual,
    required this.calle,
    required this.numeroExterior,
    this.numeroInterior,
    required this.colonia,
    this.localidad,
    required this.municipio,
    this.ciudad,
    required this.estado,
    this.pais,
    required this.codigoPostal,
    required this.password,
  });

  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String fechaNacimiento;
  final String curp;
  final String rfc;
  final String correo;
  final String telefono;
  final String sexo;
  final String estadoCivil;
  final String? ocupacion;
  final double? ingresoMensual;
  final String calle;
  final String numeroExterior;
  final String? numeroInterior;
  final String colonia;
  final String? localidad;
  final String municipio;
  final String? ciudad;
  final String estado;
  final String? pais;
  final int codigoPostal;
  final String password;

  Map<String, dynamic> toJson() => {
        'nombre': nombre.trim(),
        if (segundoNombre != null && segundoNombre!.trim().isNotEmpty)
          'segundoNombre': segundoNombre!.trim(),
        'apellidoPaterno': apellidoPaterno.trim(),
        'apellidoMaterno': apellidoMaterno.trim(),
        'fechaNacimiento': fechaNacimiento,
        'curp': curp.trim().toUpperCase(),
        'rfc': rfc.trim().toUpperCase(),
        'correo': correo.trim().toLowerCase(),
        'telefono': telefono.trim(),
        'sexo': sexo,
        'estadoCivil': estadoCivil,
        if (ocupacion != null && ocupacion!.trim().isNotEmpty)
          'ocupacion': ocupacion!.trim(),
        if (ingresoMensual != null) 'ingresoMensual': ingresoMensual,
        'calle': calle.trim(),
        'numeroExterior': numeroExterior.trim(),
        if (numeroInterior != null && numeroInterior!.trim().isNotEmpty)
          'numeroInterior': numeroInterior!.trim(),
        'colonia': colonia.trim(),
        if (localidad != null && localidad!.trim().isNotEmpty)
          'localidad': localidad!.trim(),
        'municipio': municipio.trim(),
        if (ciudad != null && ciudad!.trim().isNotEmpty)
          'ciudad': ciudad!.trim(),
        'estado': estado,
        if (pais != null && pais!.trim().isNotEmpty)
          'pais': pais!.trim(),
        'codigoPostal': codigoPostal,
        'password': password.trim(),
      };

  @override
  List<Object?> get props => [correo, curp, rfc, telefono];
}

class RegistrationResult extends Equatable {
  const RegistrationResult({
    required this.message,
    required this.accountNumber,
    required this.initialBalance,
    required this.email,
    this.initialPin,
  });

  final String message;
  final String accountNumber;
  final double initialBalance;
  final String email;
  final String? initialPin;

  @override
  List<Object?> get props => [message, accountNumber, initialBalance, email, initialPin];
}

class UserProfile extends Equatable {
  const UserProfile({
    required this.correo,
    required this.nombre,
    this.segundoNombre = '',
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    this.fechaNacimiento = '',
    this.curp = '',
    this.rfc = '',
    this.sexo = 'MASCULINO',
    this.estadoCivil = 'SOLTERO',
    this.ocupacion = '',
    this.ingresoMensual = 0,
    this.telefono = '',
    this.calle = '',
    this.numeroExterior = '',
    this.numeroInterior = '',
    this.colonia = '',
    this.localidad = '',
    this.municipio = '',
    this.ciudad = '',
    this.estado = 'CIUDAD_DE_MEXICO',
    this.codigoPostal = '',
    this.pais = 'MEXICO',
    this.mensaje,
  });

  final String correo;
  final String nombre;
  final String segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String fechaNacimiento;
  final String curp;
  final String rfc;
  final String sexo;
  final String estadoCivil;
  final String ocupacion;
  final double ingresoMensual;
  final String telefono;
  final String calle;
  final String numeroExterior;
  final String numeroInterior;
  final String colonia;
  final String localidad;
  final String municipio;
  final String ciudad;
  final String estado;
  final String codigoPostal;
  final String pais;
  final String? mensaje;

  String get fullName => [nombre, segundoNombre, apellidoPaterno, apellidoMaterno]
      .where((s) => s.trim().isNotEmpty)
      .join(' ');

  String get initials {
    final a = nombre.trim().isNotEmpty ? nombre.trim()[0].toUpperCase() : '';
    final b = apellidoPaterno.trim().isNotEmpty
        ? apellidoPaterno.trim()[0].toUpperCase()
        : '';
    return '$a$b'.isEmpty ? 'U' : '$a$b';
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        correo: json['correo']?.toString() ?? '',
        nombre: json['nombre']?.toString() ?? '',
        segundoNombre: json['segundoNombre']?.toString() ?? '',
        apellidoPaterno: json['apellidoPaterno']?.toString() ?? '',
        apellidoMaterno: json['apellidoMaterno']?.toString() ?? '',
        fechaNacimiento: json['fechaNacimiento']?.toString() ?? '',
        curp: json['curp']?.toString() ?? '',
        rfc: json['rfc']?.toString() ?? '',
        sexo: json['sexo']?.toString() ?? 'MASCULINO',
        estadoCivil: json['estadoCivil']?.toString() ?? 'SOLTERO',
        ocupacion: json['ocupacion']?.toString() ?? '',
        ingresoMensual: (json['ingresoMensual'] as num?)?.toDouble() ??
            double.tryParse(json['ingresoMensual']?.toString() ?? '') ??
            0,
        telefono: json['telefono']?.toString() ?? '',
        calle: json['calle']?.toString() ?? '',
        numeroExterior: json['numeroExterior']?.toString() ?? '',
        numeroInterior: json['numeroInterior']?.toString() ?? '',
        colonia: json['colonia']?.toString() ?? '',
        localidad: json['localidad']?.toString() ?? '',
        municipio: json['municipio']?.toString() ?? '',
        ciudad: json['ciudad']?.toString() ?? '',
        estado: json['estado']?.toString() ?? 'CIUDAD_DE_MEXICO',
        codigoPostal: json['codigoPostal']?.toString() ?? '',
        pais: json['pais']?.toString() ?? 'MEXICO',
        mensaje: json['mensaje']?.toString(),
      );

  @override
  List<Object?> get props => [
        correo,
        nombre,
        segundoNombre,
        apellidoPaterno,
        apellidoMaterno,
        telefono,
        estadoCivil,
        ocupacion,
        ingresoMensual,
        calle,
        numeroExterior,
        numeroInterior,
        colonia,
        localidad,
        municipio,
        ciudad,
        estado,
        codigoPostal,
      ];
}

class UpdateProfileParams extends Equatable {
  const UpdateProfileParams({
    required this.nombre,
    this.segundoNombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    required this.telefono,
    required this.estadoCivil,
    required this.ocupacion,
    required this.ingresoMensual,
    required this.calle,
    required this.numeroExterior,
    this.numeroInterior,
    required this.colonia,
    this.localidad,
    required this.municipio,
    this.ciudad,
    required this.estado,
    this.pais,
    required this.codigoPostal,
  });

  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String telefono;
  final String estadoCivil;
  final String ocupacion;
  final double ingresoMensual;
  final String calle;
  final String numeroExterior;
  final String? numeroInterior;
  final String colonia;
  final String? localidad;
  final String municipio;
  final String? ciudad;
  final String estado;
  final String? pais;
  final int codigoPostal;

  Map<String, dynamic> toJson() => {
        'nombre': nombre.trim(),
        if (segundoNombre != null && segundoNombre!.trim().isNotEmpty)
          'segundoNombre': segundoNombre!.trim(),
        'apellidoPaterno': apellidoPaterno.trim(),
        'apellidoMaterno': apellidoMaterno.trim(),
        'telefono': telefono.trim(),
        'estadoCivil': estadoCivil,
        'ocupacion': ocupacion.trim(),
        'ingresoMensual': ingresoMensual,
        'calle': calle.trim(),
        'numeroExterior': numeroExterior.trim(),
        if (numeroInterior != null && numeroInterior!.trim().isNotEmpty)
          'numeroInterior': numeroInterior!.trim(),
        'colonia': colonia.trim(),
        if (localidad != null && localidad!.trim().isNotEmpty)
          'localidad': localidad!.trim(),
        'municipio': municipio.trim(),
        if (ciudad != null && ciudad!.trim().isNotEmpty) 'ciudad': ciudad!.trim(),
        'estado': estado,
        'pais': (pais != null && pais!.trim().isNotEmpty) ? pais!.trim() : 'México',
        'codigoPostal': codigoPostal,
      };

  @override
  List<Object?> get props => [nombre, apellidoPaterno, telefono, codigoPostal];
}
