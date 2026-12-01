import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../accounts/presentation/cubit/account_cubit.dart';
import '../cubit/auth_cubit.dart';

class SecurityPinScreen extends StatefulWidget {
  const SecurityPinScreen({super.key});

  @override
  State<SecurityPinScreen> createState() => _SecurityPinScreenState();
}

class _SecurityPinScreenState extends State<SecurityPinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _newPinCtrl = TextEditingController();
  final _confirmPinCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureNewPin = true;
  bool _obscureConfirmPin = true;
  bool _isBusy = false;
  bool _verifyingSession = false;
  String? _error;
  String? _success;

  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  String? _revealedPin;
  int _revealSecondsLeft = 0;
  Timer? _revealTimer;

  @override
  void initState() {
    super.initState();
    for (final c in [_passwordCtrl, _otpCtrl, _newPinCtrl, _confirmPinCtrl]) {
      c.addListener(_onFormChanged);
    }
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _revealTimer?.cancel();
    for (final c in [_passwordCtrl, _otpCtrl, _newPinCtrl, _confirmPinCtrl]) {
      c.removeListener(_onFormChanged);
      c.dispose();
    }
    super.dispose();
  }

  bool get _canSubmitPin {
    if (_isBusy) return false;
    return BackendValidators.validateLoginPassword(_passwordCtrl.text) == null &&
        BackendValidators.validateOtp(_otpCtrl.text) == null &&
        BackendValidators.validatePin4(_newPinCtrl.text) == null &&
        BackendValidators.validateConfirmPin4(
              _confirmPinCtrl.text,
              _newPinCtrl.text,
            ) ==
            null;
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

  Future<void> _verifySession() async {
    setState(() => _verifyingSession = true);
    try {
      final session = await context.read<AuthCubit>().verifySessionWithServer();
      if (!mounted) return;
      if (session != null) {
        await AppAlerts.success(
          context,
          title: 'Sesión verificada',
          message:
              'Tu sesión en el servidor sigue activa y exclusiva para ${session.email}.',
        );
      }
    } on AppException catch (e) {
      if (!mounted) return;
      await AppAlerts.error(
        context,
        title: 'Sesión no válida',
        message: e.message,
      );
    } finally {
      if (mounted) setState(() => _verifyingSession = false);
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await AppAlerts.confirm(
      context,
      title: '¿Cerrar sesión?',
      message:
          'Se cerrará tu sesión activa en este dispositivo y se invalidará el token actual.',
      confirmLabel: 'Cerrar sesión',
      cancelLabel: 'Seguir aquí',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    await context.read<AuthCubit>().logout();
  }

  Future<void> _requestOtp() async {
    setState(() {
      _isBusy = true;
      _error = null;
      _success = null;
    });
    try {
      final msg = await context.read<AuthCubit>().requestPinOtp();
      if (!mounted) return;
      setState(() => _success = msg);
      _startCooldown();
      AppAlerts.toast(context, message: msg, kind: AlertKind.success);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      AppAlerts.toast(context, message: e.message, kind: AlertKind.error);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo solicitar el código 2FA.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _changePin() async {
    final trimmedPassword = _passwordCtrl.text.trim();
    final trimmedOtp = _otpCtrl.text.trim();
    final trimmedNewPin = _newPinCtrl.text.trim();
    final trimmedConfirmPin = _confirmPinCtrl.text.trim();
    if (_passwordCtrl.text != trimmedPassword) _passwordCtrl.text = trimmedPassword;
    if (_otpCtrl.text != trimmedOtp) _otpCtrl.text = trimmedOtp;
    if (_newPinCtrl.text != trimmedNewPin) _newPinCtrl.text = trimmedNewPin;
    if (_confirmPinCtrl.text != trimmedConfirmPin) {
      _confirmPinCtrl.text = trimmedConfirmPin;
    }

    if (!(_formKey.currentState?.validate() ?? false) || !_canSubmitPin) return;

    final confirmed = await AppAlerts.confirm(
      context,
      title: 'Confirmar cambio de NIP',
      message:
          '¿Deseas actualizar tu NIP transaccional de 4 dígitos? Deberás usar el nuevo NIP en tus próximas compras.',
      confirmLabel: 'Sí, actualizar NIP',
      cancelLabel: 'Cancelar',
      kind: AlertKind.info,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _isBusy = true;
      _error = null;
      _success = null;
    });
    try {
      final msg = await context.read<AuthCubit>().changePin(
            password: trimmedPassword,
            otp: trimmedOtp,
            newPin: trimmedNewPin,
          );
      _passwordCtrl.clear();
      _otpCtrl.clear();
      _newPinCtrl.clear();
      _confirmPinCtrl.clear();
      _hideRevealedPin();
      if (!mounted) return;
      setState(() => _success = msg);
      await AppAlerts.success(
        context,
        title: 'NIP actualizado',
        message: msg,
      );
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      await AppAlerts.error(
        context,
        title: 'No se pudo actualizar el NIP',
        message: e.message,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo actualizar el NIP.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _hideRevealedPin() {
    _revealTimer?.cancel();
    _revealTimer = null;
    if (mounted) {
      setState(() {
        _revealedPin = null;
        _revealSecondsLeft = 0;
      });
    } else {
      _revealedPin = null;
      _revealSecondsLeft = 0;
    }
  }

  void _startRevealCountdown() {
    _revealTimer?.cancel();
    setState(() => _revealSecondsLeft = 30);
    _revealTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_revealSecondsLeft <= 1) {
        timer.cancel();
        _hideRevealedPin();
      } else {
        setState(() => _revealSecondsLeft--);
      }
    });
  }

  Future<void> _copyRevealedPin() async {
    final pin = _revealedPin;
    if (pin == null) return;
    await Clipboard.setData(ClipboardData(text: pin));
    if (mounted) {
      AppAlerts.toast(
        context,
        message: 'NIP copiado al portapapeles',
        kind: AlertKind.success,
      );
    }
  }

  Future<void> _openRevealPinDialog() async {
    final passCtrl = TextEditingController();
    var obscure = true;
    var loading = false;
    String? dialogError;
    final authCubit = context.read<AuthCubit>();

    try {
      final resultPin = await showDialog<String>(
        context: context,
        builder: (dialogCtx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: ctx.gpCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: ctx.gpBorder),
            ),
            title: Text(
              'Confirmar identidad',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: ctx.gpTextPrimary,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Ingresa tu contraseña de acceso para consultar tu NIP transaccional de 4 dígitos.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: ctx.gpTextSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                if (dialogError != null) ...[
                  FeedbackBanner(message: dialogError!),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: passCtrl,
                  obscureText: obscure,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: 'Contraseña de acceso *',
                    counterText: '',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: loading ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: loading
                    ? null
                    : () async {
                        final pass = passCtrl.text.trim();
                        if (pass.isEmpty) {
                          setDialogState(
                            () => dialogError = 'Ingresa tu contraseña de acceso.',
                          );
                          return;
                        }
                        setDialogState(() {
                          loading = true;
                          dialogError = null;
                        });
                        try {
                          final nip = await authCubit.revealPin(pass);
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop(nip);
                          }
                        } on AppException catch (e) {
                          setDialogState(() {
                            loading = false;
                            dialogError = e.message;
                          });
                        } catch (_) {
                          setDialogState(() {
                            loading = false;
                            dialogError = 'No se pudo consultar tu NIP.';
                          });
                        }
                      },
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Mostrar NIP'),
              ),
            ],
          ),
        ),
      );

      if (resultPin != null && mounted) {
        setState(() => _revealedPin = resultPin);
        _startRevealCountdown();
        AppAlerts.toast(
          context,
          message: 'NIP visible durante 30 segundos',
          kind: AlertKind.success,
        );
      }
    } finally {
      passCtrl.dispose();
    }
  }

  Widget _buildViewPinCard(BuildContext context) {
    final pin = _revealedPin;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.gpPrimarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.visibility_outlined,
                    color: context.gpPrimary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Mi NIP transaccional',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: context.gpTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Consulta tu NIP actual de 4 dígitos confirmando tu contraseña de acceso.',
              style: TextStyle(
                color: context.gpTextSecondary,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: context.gpSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.gpBorder),
              ),
              child: Column(
                children: [
                  Text(
                    'NIP ACTUAL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: context.gpTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pin ?? '••••',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 10,
                      color: context.gpPrimary,
                    ),
                  ),
                  if (pin != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Se ocultará automáticamente en ${_revealSecondsLeft}s',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.gpTextSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (pin != null)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _copyRevealedPin,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copiar NIP'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _hideRevealedPin,
                      icon: const Icon(Icons.visibility_off_outlined, size: 18),
                      label: const Text('Ocultar'),
                    ),
                  ),
                ],
              )
            else
              PrimaryActionButton(
                label: 'Ver mi NIP',
                icon: Icons.visibility_outlined,
                onPressed: _openRevealPinDialog,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final accountState = context.watch<AccountCubit>().state;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: ResponsiveBox(
        maxWidth: 1080,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 800;
            final sessionCard = _buildSessionCard(context, authState, accountState);
            final viewPinCard = _buildViewPinCard(context);
            final pinCard = _buildChangePinCard(context);

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        sessionCard,
                        const SizedBox(height: 18),
                        viewPinCard,
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(flex: 7, child: pinCard),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                sessionCard,
                const SizedBox(height: 18),
                viewPinCard,
                const SizedBox(height: 18),
                pinCard,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSessionCard(
    BuildContext context,
    AuthState authState,
    AccountState accountState,
  ) {
    final acc = accountState.selectedAccount;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: context.gpSuccess.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.verified_user_rounded,
                    color: context.gpSuccess,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Sesión activa y cuenta bancaria',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: context.gpTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Usuario autenticado:',
              style: TextStyle(fontSize: 13.5, color: context.gpTextSecondary),
            ),
            const SizedBox(height: 2),
            Text(
              authState.session?.email ?? '—',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: context.gpTextPrimary,
              ),
            ),
            if (acc != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Cuenta: ${acc.numeroCuenta}',
                      style: TextStyle(
                        fontSize: 15,
                        color: context.gpTextSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.gpSuccess.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      acc.estatus,
                      style: TextStyle(
                        color: context.gpSuccess,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Saldo disponible: ${Formatters.currency(acc.saldo)}',
                style: TextStyle(
                  color: context.gpPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _verifyingSession ? null : _verifySession,
              icon: _verifyingSession
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.shield_outlined, size: 19),
              label: const Text('Verificar sesión con servidor'),
            ),
            const SizedBox(height: 12),
            PrimaryActionButton(
              label: 'Cerrar sesión de forma segura',
              icon: Icons.logout_rounded,
              backgroundColor: AppTheme.danger,
              isLoading: authState.isBusy,
              onPressed: _confirmLogout,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChangePinCard(BuildContext context) {
    final otpLen = _otpCtrl.text.trim().length;
    final pinLen = _newPinCtrl.text.trim().length;
    final pinsMatch = _confirmPinCtrl.text.trim().isNotEmpty &&
        _confirmPinCtrl.text.trim() == _newPinCtrl.text.trim();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.gpPrimarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.pin_outlined,
                      color: context.gpPrimary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Cambiar NIP transaccional (con 2FA)',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: context.gpTextPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Protegido mediante contraseña de acceso y código de verificación 2FA (TOTP o correo).',
                style: TextStyle(
                  color: context.gpTextSecondary,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                FeedbackBanner(message: _error!, isError: true),
                const SizedBox(height: 14),
              ],
              if (_success != null) ...[
                FeedbackBanner(message: _success!, isError: false),
                const SizedBox(height: 14),
              ],
              OutlinedButton.icon(
                onPressed: (_isBusy || _cooldownSeconds > 0) ? null : _requestOtp,
                icon: const Icon(Icons.email_outlined, size: 19),
                label: Text(
                  _cooldownSeconds > 0
                      ? 'Reenviar código 2FA por correo (${_cooldownSeconds}s)'
                      : 'Solicitar código 2FA por correo',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                maxLength: 30,
                inputFormatters: const [NoSpacesInputFormatter()],
                decoration: InputDecoration(
                  labelText: 'Contraseña de acceso *',
                  counterText: '',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? 'Mostrar' : 'Ocultar',
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: BackendValidators.validateLoginPassword,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _otpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Código 2FA (6 dígitos) *',
                  hintText: '000000',
                  counterText: '',
                  helperText: '$otpLen/6 dígitos numéricos',
                  prefixIcon: const Icon(Icons.security_rounded),
                ),
                validator: BackendValidators.validateOtp,
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _newPinCtrl,
                      obscureText: _obscureNewPin,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Nuevo NIP (4 dígitos) *',
                        counterText: '',
                        helperText: '$pinLen/4 dígitos',
                        suffixIcon: IconButton(
                          tooltip: _obscureNewPin ? 'Mostrar' : 'Ocultar',
                          icon: Icon(
                            _obscureNewPin
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscureNewPin = !_obscureNewPin),
                        ),
                      ),
                      validator: BackendValidators.validatePin4,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _confirmPinCtrl,
                      obscureText: _obscureConfirmPin,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Confirmar NIP *',
                        counterText: '',
                        helperText: pinsMatch ? 'Coinciden ✓' : 'Repite tu NIP',
                        suffixIcon: IconButton(
                          tooltip: _obscureConfirmPin ? 'Mostrar' : 'Ocultar',
                          icon: Icon(
                            _obscureConfirmPin
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                          onPressed: () => setState(
                            () => _obscureConfirmPin = !_obscureConfirmPin,
                          ),
                        ),
                      ),
                      validator: (v) => BackendValidators.validateConfirmPin4(
                        v,
                        _newPinCtrl.text,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              PrimaryActionButton(
                key: const Key('update_pin_button'),
                label: 'Actualizar NIP',
                icon: Icons.key_rounded,
                isLoading: _isBusy,
                onPressed: _canSubmitPin ? _changePin : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
