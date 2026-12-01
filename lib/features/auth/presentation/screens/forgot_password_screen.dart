import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../cubit/auth_cubit.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  int _step = 1;
  bool _loading = false;
  bool _obscurePassword = true;
  String? _maskedEmail;
  String? _error;
  String? _info;

  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  @override
  void initState() {
    super.initState();
    for (final c in [_emailCtrl, _otpCtrl, _passwordCtrl, _confirmCtrl]) {
      c.addListener(_onFieldChanged);
    }
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    for (final c in [_emailCtrl, _otpCtrl, _passwordCtrl, _confirmCtrl]) {
      c.removeListener(_onFieldChanged);
      c.dispose();
    }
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

  Future<void> _requestCode() async {
    _emailCtrl.text = _emailCtrl.text.trim().toLowerCase();
    if (!(_emailFormKey.currentState?.validate() ?? false) || _loading) return;

    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });

    try {
      final res = await context.read<AuthCubit>().requestPasswordReset(
            _emailCtrl.text,
          );
      if (!mounted) return;
      setState(() {
        _maskedEmail = res.maskedEmail;
        _info = res.message;
        _step = 2;
      });
      _startCooldown();
      AppAlerts.toast(
        context,
        message: 'Código de recuperación enviado a tu correo',
        kind: AlertKind.success,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo enviar el código de recuperación.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resendCode() async {
    if (_loading || _cooldownSeconds > 0) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await context.read<AuthCubit>().requestPasswordReset(
            _emailCtrl.text.trim().toLowerCase(),
          );
      if (!mounted) return;
      setState(() => _info = res.message);
      _startCooldown();
      AppAlerts.toast(
        context,
        message: 'Código reenviado correctamente',
        kind: AlertKind.success,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo reenviar el código.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!(_resetFormKey.currentState?.validate() ?? false) || _loading) return;

    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });

    try {
      final msg = await context.read<AuthCubit>().resetPassword(
            email: _emailCtrl.text.trim().toLowerCase(),
            otp: _otpCtrl.text.trim(),
            newPassword: _passwordCtrl.text,
          );
      if (!mounted) return;
      await AppAlerts.success(
        context,
        title: '¡Contraseña actualizada!',
        message: msg,
        confirmLabel: 'Ir a iniciar sesión',
      );
      if (mounted) context.go('/login');
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No fue posible restablecer tu contraseña.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pwStatus =
        BackendValidators.evaluatePasswordChecklist(_passwordCtrl.text);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recuperar contraseña'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/login'),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ThemeToggleButton(),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ResponsiveBox(
              maxWidth: 460,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          _stepBadge(context, 1, 'Correo', _step == 1, _step > 1),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.chevron_right_rounded, size: 18),
                          ),
                          _stepBadge(
                            context,
                            2,
                            'Nueva contraseña',
                            _step == 2,
                            false,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (_error != null) ...[
                        FeedbackBanner(message: _error!),
                        const SizedBox(height: 14),
                      ],
                      if (_info != null) ...[
                        FeedbackBanner(message: _info!, isError: false),
                        const SizedBox(height: 14),
                      ],
                      if (_step == 1)
                        Form(
                          key: _emailFormKey,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '¿Olvidaste tu contraseña?',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: context.gpTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ingresa tu correo registrado y te enviaremos un código de 6 dígitos para restablecerla.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.gpTextSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                autocorrect: false,
                                maxLength: 100,
                                inputFormatters: const [NoSpacesInputFormatter()],
                                decoration: const InputDecoration(
                                  labelText: 'Correo electrónico *',
                                  hintText: 'Correo electrónico registrado',
                                  counterText: '',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: BackendValidators.validateEmail,
                              ),
                              const SizedBox(height: 20),
                              PrimaryActionButton(
                                label: 'Enviar código de recuperación',
                                icon: Icons.mail_outline_rounded,
                                isLoading: _loading,
                                onPressed: _requestCode,
                              ),
                            ],
                          ),
                        )
                      else
                        Form(
                          key: _resetFormKey,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Crea tu nueva contraseña',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: context.gpTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ingresa el código de 6 dígitos enviado a ${_maskedEmail ?? _emailCtrl.text} y tu nueva contraseña.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.gpTextSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _otpCtrl,
                                keyboardType: TextInputType.number,
                                maxLength: 6,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(6),
                                ],
                                decoration: InputDecoration(
                                  labelText: 'Código de verificación (6 dígitos) *',
                                  hintText: '000000',
                                  counterText: '',
                                  helperText:
                                      '${_otpCtrl.text.trim().length}/6 dígitos numéricos',
                                  prefixIcon: const Icon(Icons.pin_outlined),
                                ),
                                validator: BackendValidators.validateOtp,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordCtrl,
                                obscureText: _obscurePassword,
                                maxLength: 12,
                                inputFormatters: const [NoSpacesInputFormatter()],
                                decoration: InputDecoration(
                                  labelText: 'Nueva contraseña *',
                                  hintText: '8 a 12 caracteres',
                                  counterText: '',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                                validator:
                                    BackendValidators.validateRegisterPassword,
                              ),
                              FieldChecklist(
                                showWhenEmpty: false,
                                isEmpty: _passwordCtrl.text.isEmpty,
                                requirements: [
                                  ChecklistRequirement(
                                    label: '8 a 12 caracteres',
                                    met: pwStatus.lengthOk,
                                  ),
                                  ChecklistRequirement(
                                    label: 'Una letra mayúscula',
                                    met: pwStatus.hasUpper,
                                  ),
                                  ChecklistRequirement(
                                    label: 'Una letra minúscula',
                                    met: pwStatus.hasLower,
                                  ),
                                  ChecklistRequirement(
                                    label: 'Un número',
                                    met: pwStatus.hasDigit,
                                  ),
                                  ChecklistRequirement(
                                    label: 'Un símbolo (@#\$%^&+=!._-*)',
                                    met: pwStatus.hasSpecial,
                                  ),
                                  ChecklistRequirement(
                                    label: 'Sin espacios',
                                    met: pwStatus.noSpaces,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _confirmCtrl,
                                obscureText: _obscurePassword,
                                maxLength: 12,
                                inputFormatters: const [NoSpacesInputFormatter()],
                                decoration: const InputDecoration(
                                  labelText: 'Confirmar nueva contraseña *',
                                  hintText: 'Repite tu nueva contraseña',
                                  counterText: '',
                                  prefixIcon: Icon(Icons.lock_reset_rounded),
                                ),
                                validator: (v) =>
                                    BackendValidators.validateConfirmPassword(
                                  v,
                                  _passwordCtrl.text,
                                ),
                              ),
                              const SizedBox(height: 20),
                              PrimaryActionButton(
                                label: 'Restablecer contraseña',
                                icon: Icons.shield_outlined,
                                isLoading: _loading,
                                onPressed: _resetPassword,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  TextButton(
                                    onPressed: _loading
                                        ? null
                                        : () => setState(() {
                                              _step = 1;
                                              _otpCtrl.clear();
                                              _passwordCtrl.clear();
                                              _confirmCtrl.clear();
                                              _error = null;
                                              _info = null;
                                            }),
                                    child: const Text('Cambiar correo'),
                                  ),
                                  TextButton(
                                    onPressed:
                                        (_loading || _cooldownSeconds > 0)
                                            ? null
                                            : _resendCode,
                                    child: Text(
                                      _cooldownSeconds > 0
                                          ? 'Reenviar (${_cooldownSeconds}s)'
                                          : 'Reenviar código',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepBadge(
    BuildContext context,
    int number,
    String label,
    bool active,
    bool done,
  ) {
    final bg = done
        ? context.gpSuccess
        : (active ? context.gpPrimary : context.gpBorder);
    final fg = (done || active) ? Colors.white : context.gpTextSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: bg,
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? context.gpTextPrimary : context.gpTextSecondary,
          ),
        ),
      ],
    );
  }
}
