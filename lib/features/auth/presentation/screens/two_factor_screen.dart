import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../cubit/auth_cubit.dart';

class TwoFactorScreen extends StatefulWidget {
  const TwoFactorScreen({super.key});

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpCtrl = TextEditingController();
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  bool _dialogShowing = false;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = AppConfig.otpCooldownSeconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _showSessionConflictDialog(String message) async {
    if (_dialogShowing) return;
    _dialogShowing = true;
    final confirmed = await AppAlerts.confirm(
      context,
      title: 'Sesión activa detectada',
      message:
          '$message\n\nSi continúas aquí, la sesión anterior (por ejemplo en la web u otro dispositivo) quedará cerrada inmediatamente.',
      confirmLabel: 'Cerrar sesión anterior',
      cancelLabel: 'Cancelar',
      kind: AlertKind.warning,
    );
    _dialogShowing = false;
    if (!mounted) return;
    if (confirmed) {
      context.read<AuthCubit>().confirmClosePreviousSession();
    } else {
      context.read<AuthCubit>().cancelSessionConflict();
    }
  }

  void _submit() {
    final trimmedOtp = _otpCtrl.text.trim();
    if (_otpCtrl.text != trimmedOtp) {
      _otpCtrl.text = trimmedOtp;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().validate2fa(otp: trimmedOtp);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificación 2FA'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            context.read<AuthCubit>().backToLogin();
            context.go('/login');
          },
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ThemeToggleButton(),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state.status == AuthStatus.authenticated) {
              AppAlerts.toast(
                context,
                message: 'Verificación 2FA completada. Bienvenido.',
                kind: AlertKind.success,
              );
              context.go('/home');
            } else if (state.status == AuthStatus.unauthenticated) {
              context.go('/login');
            } else if (state.status == AuthStatus.sessionConflict) {
              _showSessionConflictDialog(
                state.errorMessage ??
                    'Ya existe una sesión activa en otro dispositivo.',
              );
            }
          },
          builder: (context, state) {
            final challenge = state.challenge;
            if (challenge == null) {
              return const Center(child: CircularProgressIndicator());
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ResponsiveBox(
                maxWidth: 480,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (challenge.activeSessionElsewhere) ...[
                      const FeedbackBanner(
                        message:
                            'Detectamos una sesión activa en otro dispositivo. Al validar tu código podrás confirmar el cierre de la sesión anterior.',
                        isWarning: true,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (state.errorMessage != null &&
                        state.status != AuthStatus.sessionConflict) ...[
                      FeedbackBanner(message: state.errorMessage!, isError: true),
                      const SizedBox(height: 16),
                    ],
                    if (state.infoMessage != null) ...[
                      FeedbackBanner(message: state.infoMessage!, isError: false),
                      const SizedBox(height: 16),
                    ],
                    if (challenge.firstTime2fa && challenge.otpAuthUrl != null) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Text(
                                'Vincula tu app autenticadora',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  color: context.gpTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Escanea este código QR con Google Authenticator o Microsoft Authenticator.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.gpTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: context.gpBorder),
                                ),
                                child: QrImageView(
                                  data: challenge.otpAuthUrl!,
                                  size: 190,
                                ),
                              ),
                              if (challenge.totpSecret != null) ...[
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.gpPrimarySoft,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: context.gpBorder),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: SelectableText(
                                          'Clave: ${challenge.totpSecret!}',
                                          style: TextStyle(
                                            fontFamily: 'monospace',
                                            color: context.gpPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Copiar clave',
                                        icon: Icon(
                                          Icons.copy_rounded,
                                          size: 18,
                                          color: context.gpPrimary,
                                        ),
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(
                                              text: challenge.totpSecret!,
                                            ),
                                          );
                                          AppAlerts.toast(
                                            context,
                                            message:
                                                'Clave TOTP copiada al portapapeles.',
                                            kind: AlertKind.success,
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Cuenta: ${challenge.maskedEmail ?? challenge.email}',
                                style: TextStyle(
                                  color: context.gpTextSecondary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Ingresa tu código de 6 dígitos (Autenticador TOTP o código enviado por correo)',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.gpTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                key: const Key('otp_code_field'),
                                controller: _otpCtrl,
                                keyboardType: TextInputType.number,
                                maxLength: 6,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 10,
                                  color: context.gpTextPrimary,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Código de verificación (6 dígitos) *',
                                  hintText: '000000',
                                  counterText: '',
                                ),
                                validator: BackendValidators.validateOtp,
                                onFieldSubmitted: (_) => _submit(),
                              ),
                              const SizedBox(height: 20),
                              PrimaryActionButton(
                                key: const Key('otp_submit_button'),
                                label: 'Verificar e ingresar',
                                icon: Icons.verified_user_outlined,
                                isLoading: state.isBusy,
                                onPressed: _submit,
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: (state.isBusy || _cooldownSeconds > 0)
                                    ? null
                                    : () async {
                                        await context
                                            .read<AuthCubit>()
                                            .resendEmailOtp();
                                        _startCooldown();
                                      },
                                icon: const Icon(
                                  Icons.mark_email_read_outlined,
                                  size: 20,
                                ),
                                label: Text(
                                  _cooldownSeconds > 0
                                      ? 'Reenviar código por correo (${_cooldownSeconds}s)'
                                      : 'Enviar código temporal por correo',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
