class ApiEndpoints {
  ApiEndpoints._();

  static const String login = '/auth/login';
  static const String validate2fa = '/auth/2fa/validar';
  static const String resendOtp = '/auth/2fa/reenviar-otp';
  static const String verifySession = '/auth/verificar-sesion';
  static const String logout = '/auth/logout';
  static const String register = '/auth/registro';
  static const String checkEmail = '/auth/verificar-correo';
  static const String checkCurp = '/auth/verificar-curp';
  static const String checkRfc = '/auth/verificar-rfc';
  static const String requestPinOtp = '/auth/pin/solicitar-otp';
  static const String changePinSecure = '/auth/pin/cambiar-con-seguridad';
  static const String viewPin = '/auth/pin/consultar';
  static const String updatePin = '/auth/pin';
  static const String requestPasswordReset = '/auth/password/solicitar-recuperacion';
  static const String resetPassword = '/auth/password/restablecer';
  static const String profile = '/auth/perfil';

  static const String myAccounts = '/cuentas/mis-cuentas';

  static const String catalog = '/gestopago/catalogo';
  static String serviceLogo(String idServicio) => '/gestopago/logo/$idServicio';

  static const String payService = '/transacciones/pagar';
  static const String transactionHistory = '/transacciones/historial';
  static String transactionTicket(int folio) => '/transacciones/$folio/ticket';
}
