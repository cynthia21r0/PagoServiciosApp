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
  });

  final String message;
  final String accountNumber;
  final double initialBalance;
  final String email;

  @override
  List<Object?> get props => [message, accountNumber, initialBalance, email];
}
