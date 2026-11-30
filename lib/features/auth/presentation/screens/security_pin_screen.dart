import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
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
  bool _isBusy = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _otpCtrl.dispose();
    _newPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    setState(() {
      _isBusy = true;
      _error = null;
      _success = null;
    });
    try {
      final msg = await context.read<AuthCubit>().requestPinOtp();
      setState(() => _success = msg);
    } on AppException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'No se pudo solicitar el código 2FA.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _changePin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isBusy = true;
      _error = null;
      _success = null;
    });
    try {
      final msg = await context.read<AuthCubit>().changePin(
            password: _passwordCtrl.text,
            otp: _otpCtrl.text,
            newPin: _newPinCtrl.text,
          );
      _passwordCtrl.clear();
      _otpCtrl.clear();
      _newPinCtrl.clear();
      setState(() => _success = msg);
    } on AppException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'No se pudo actualizar el NIP.');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final accountState = context.watch<AccountCubit>().state;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ResponsiveBox(
        maxWidth: 560,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.verified_user_rounded, color: AppTheme.success),
                        SizedBox(width: 8),
                        Text(
                          'Sesión activa segura',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Usuario: ${authState.session?.email ?? "—"}',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                    if (accountState.selectedAccount != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Cuenta principal: ${accountState.selectedAccount!.numeroCuenta} (${accountState.selectedAccount!.estatus})',
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Saldo disponible: ${Formatters.currency(accountState.selectedAccount!.saldo)}',
                        style: const TextStyle(
                          color: AppTheme.primaryLight,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    PrimaryActionButton(
                      label: 'Cerrar sesión de forma segura',
                      icon: Icons.logout_rounded,
                      backgroundColor: AppTheme.danger,
                      isLoading: authState.isBusy,
                      onPressed: () => context.read<AuthCubit>().logout(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Cambiar NIP transaccional (con 2FA)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Requiere tu contraseña de acceso y un código 2FA (TOTP o enviado por correo).',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      if (_error != null) ...[
                        FeedbackBanner(message: _error!, isError: true),
                        const SizedBox(height: 12),
                      ],
                      if (_success != null) ...[
                        FeedbackBanner(message: _success!, isError: false),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton.icon(
                        onPressed: _isBusy ? null : _requestOtp,
                        icon: const Icon(Icons.email_outlined, size: 18),
                        label: const Text('Solicitar código 2FA por correo'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Contraseña de acceso'),
                        validator: BackendValidators.validateLoginPassword,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _otpCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Código 2FA (6 dígitos)',
                          counterText: '',
                        ),
                        validator: BackendValidators.validateOtp,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _newPinCtrl,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Nuevo NIP (4 dígitos)',
                          counterText: '',
                        ),
                        validator: BackendValidators.validatePin4,
                      ),
                      const SizedBox(height: 16),
                      PrimaryActionButton(
                        label: 'Actualizar NIP',
                        icon: Icons.pin_outlined,
                        isLoading: _isBusy,
                        onPressed: _changePin,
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
  }
}
