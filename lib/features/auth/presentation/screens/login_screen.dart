import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../cubit/auth_cubit.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmedEmail = _emailCtrl.text.trim();
    if (_emailCtrl.text != trimmedEmail) {
      _emailCtrl.text = trimmedEmail;
    }
    final trimmedPassword = _passwordCtrl.text.trim();
    if (_passwordCtrl.text != trimmedPassword) {
      _passwordCtrl.text = trimmedPassword;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().login(
          email: trimmedEmail,
          password: trimmedPassword,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state.status == AuthStatus.requires2fa ||
                state.status == AuthStatus.sessionConflict) {
              context.go('/2fa');
            } else if (state.status == AuthStatus.authenticated) {
              context.go('/home');
            } else if (state.errorMessage != null && !state.isBusy) {
              AppAlerts.toast(
                context,
                message: state.errorMessage!,
                kind: AlertKind.error,
              );
            }
          },
          builder: (context, state) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: ResponsiveBox(
                maxWidth: 460,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [ThemeToggleButton()],
                    ),
                    const SizedBox(height: 4),
                    const Center(
                      child: BrandLogo(size: 62, borderRadius: 16),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'GestoPago Banco Digital',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: context.gpTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'App móvil segura de banca y comercio digital',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.gpTextSecondary,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Iniciar sesión',
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: context.gpTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Usa las mismas credenciales de tu portal web. Solo se permite una sesión activa a la vez.',
                                style: TextStyle(
                                  color: context.gpTextSecondary,
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (state.errorMessage != null) ...[
                                FeedbackBanner(
                                  message: state.errorMessage!,
                                  isError: true,
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (state.infoMessage != null) ...[
                                FeedbackBanner(
                                  message: state.infoMessage!,
                                  isError: false,
                                ),
                                const SizedBox(height: 16),
                              ],
                              TextFormField(
                                key: const Key('login_email_field'),
                                controller: _emailCtrl,
                                autocorrect: false,
                                maxLength: 50,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                textInputAction: TextInputAction.next,
                                inputFormatters: const [NoSpacesInputFormatter()],
                                decoration: const InputDecoration(
                                  labelText: 'Correo electrónico *',
                                  hintText: 'usuario@gmail.com',
                                  counterText: '',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: BackendValidators.validateEmail,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                key: const Key('login_password_field'),
                                controller: _passwordCtrl,
                                obscureText: _obscurePassword,
                                maxLength: 30,
                                autofillHints: const [AutofillHints.password],
                                textInputAction: TextInputAction.done,
                                inputFormatters: const [NoSpacesInputFormatter()],
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Contraseña *',
                                  hintText: 'Ingresa tu contraseña',
                                  counterText: '',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Mostrar contraseña'
                                        : 'Ocultar contraseña',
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
                                validator: BackendValidators.validateLoginPassword,
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () => context.go('/forgot-password'),
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 6,
                                    ),
                                  ),
                                  child: const Text('¿Olvidaste tu contraseña?'),
                                ),
                              ),
                              const SizedBox(height: 10),
                              PrimaryActionButton(
                                key: const Key('login_submit_button'),
                                label: 'Continuar a verificación 2FA',
                                icon: Icons.shield_outlined,
                                isLoading: state.isBusy,
                                onPressed: _submit,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '¿Aún no tienes cuenta?',
                                    style: TextStyle(
                                      color: context.gpTextSecondary,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: state.isBusy
                                        ? null
                                        : () => context.push('/register'),
                                    child: const Text('Crear cuenta'),
                                  ),
                                ],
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
