import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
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
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.devices_other_rounded, color: AppTheme.warning),
            SizedBox(width: 10),
            Expanded(child: Text('Sesión activa detectada')),
          ],
        ),
        content: Text(
          '$message\n\nSi continúas aquí, la sesión anterior (por ejemplo en la web u otro dispositivo) quedará cerrada inmediatamente.',
          style: const TextStyle(color: AppTheme.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(160, 44),
              backgroundColor: AppTheme.warning,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cerrar sesión anterior'),
          ),
        ],
      ),
    );
    _dialogShowing = false;
    if (!mounted) return;
    if (confirmed == true) {
      context.read<AuthCubit>().confirmClosePreviousSession();
    } else {
      context.read<AuthCubit>().cancelSessionConflict();
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().validate2fa(otp: _otpCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verificación de identidad (2FA)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            context.read<AuthCubit>().backToLogin();
            context.go('/login');
          },
        ),
      ),
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state.status == AuthStatus.authenticated) {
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
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              const Text(
                                'Vincula tu app autenticadora (Google / Microsoft Authenticator)',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: QrImageView(
                                  data: challenge.otpAuthUrl!,
                                  size: 180,
                                ),
                              ),
                              if (challenge.totpSecret != null) ...[
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: SelectableText(
                                        'Clave: ${challenge.totpSecret!}',
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          color: AppTheme.primaryLight,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Copiar clave',
                                      icon: const Icon(Icons.copy, size: 18),
                                      onPressed: () {
                                        Clipboard.setData(
                                          ClipboardData(text: challenge.totpSecret!),
                                        );
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Clave TOTP copiada al portapapeles'),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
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
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Cuenta: ${challenge.maskedEmail ?? challenge.email}',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Ingresa tu código de 6 dígitos (Autenticador TOTP o código enviado por correo)',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                key: const Key('otp_code_field'),
                                controller: _otpCtrl,
                                keyboardType: TextInputType.number,
                                maxLength: 6,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 10,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Código de verificación (6 dígitos)',
                                  counterText: '',
                                ),
                                validator: BackendValidators.validateOtp,
                                onFieldSubmitted: (_) => _submit(),
                              ),
                              const SizedBox(height: 18),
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
                                        await context.read<AuthCubit>().resendEmailOtp();
                                        _startCooldown();
                                      },
                                icon: const Icon(Icons.mark_email_read_outlined, size: 18),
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
