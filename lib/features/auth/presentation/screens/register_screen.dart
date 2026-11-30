import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities/auth_entities.dart';
import '../cubit/auth_cubit.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const List<String> _estadosMexico = [
    'AGUASCALIENTES', 'BAJA_CALIFORNIA', 'BAJA_CALIFORNIA_SUR', 'CAMPECHE',
    'CHIAPAS', 'CHIHUAHUA', 'CIUDAD_DE_MEXICO', 'COAHUILA', 'COLIMA',
    'DURANGO', 'ESTADO_DE_MEXICO', 'GUANAJUATO', 'GUERRERO', 'HIDALGO',
    'JALISCO', 'MICHOACAN', 'MORELOS', 'NAYARIT', 'NUEVO_LEON', 'OAXACA',
    'PUEBLA', 'QUERETARO', 'QUINTANA_ROO', 'SAN_LUIS_POTOSI', 'SINALOA',
    'SONORA', 'TABASCO', 'TAMAULIPAS', 'TLAXCALA', 'VERACRUZ', 'YUCATAN',
    'ZACATECAS',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _paternoCtrl = TextEditingController();
  final _maternoCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  final _rfcCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _ocupacionCtrl = TextEditingController(text: 'Empleado');
  final _ingresoCtrl = TextEditingController(text: '15000.00');
  final _calleCtrl = TextEditingController();
  final _numExtCtrl = TextEditingController();
  final _numIntCtrl = TextEditingController();
  final _coloniaCtrl = TextEditingController();
  final _municipioCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  DateTime? _birthDate;
  String _sexo = 'MASCULINO';
  String _estadoCivil = 'SOLTERO';
  String _estado = 'CIUDAD_DE_MEXICO';
  bool _obscurePassword = true;
  String? _birthDateError;

  @override
  void dispose() {
    for (final c in [
      _nombreCtrl, _segundoNombreCtrl, _paternoCtrl, _maternoCtrl,
      _curpCtrl, _rfcCtrl, _correoCtrl, _telefonoCtrl, _ocupacionCtrl,
      _ingresoCtrl, _calleCtrl, _numExtCtrl, _numIntCtrl, _coloniaCtrl,
      _municipioCtrl, _cpCtrl, _passwordCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _birthDate = picked;
        _birthDateError = BackendValidators.validateBirthDate(picked);
      });
    }
  }

  void _submit() {
    final dateErr = BackendValidators.validateBirthDate(_birthDate);
    setState(() => _birthDateError = dateErr);
    if (!(_formKey.currentState?.validate() ?? false) || dateErr != null) {
      return;
    }

    final params = RegisterParams(
      nombre: _nombreCtrl.text,
      segundoNombre: _segundoNombreCtrl.text,
      apellidoPaterno: _paternoCtrl.text,
      apellidoMaterno: _maternoCtrl.text,
      fechaNacimiento: DateFormat('yyyy-MM-dd').format(_birthDate!),
      curp: _curpCtrl.text,
      rfc: _rfcCtrl.text,
      correo: _correoCtrl.text,
      telefono: _telefonoCtrl.text,
      sexo: _sexo,
      estadoCivil: _estadoCivil,
      ocupacion: _ocupacionCtrl.text,
      ingresoMensual: double.tryParse(_ingresoCtrl.text.trim()),
      calle: _calleCtrl.text,
      numeroExterior: _numExtCtrl.text,
      numeroInterior: _numIntCtrl.text,
      colonia: _coloniaCtrl.text,
      municipio: _municipioCtrl.text,
      estado: _estado,
      codigoPostal: int.parse(_cpCtrl.text.trim()),
      password: _passwordCtrl.text,
    );

    context.read<AuthCubit>().register(params);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta GestoPago')),
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state.registrationResult != null) {
              context.go('/login');
            }
          },
          builder: (context, state) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ResponsiveBox(
                maxWidth: 640,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.errorMessage != null) ...[
                        FeedbackBanner(message: state.errorMessage!),
                        const SizedBox(height: 16),
                      ],
                      _sectionTitle('1. Datos personales'),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _nombreCtrl,
                        decoration: const InputDecoration(labelText: 'Primer nombre *'),
                        validator: (v) => BackendValidators.validateRequiredText(v, 'El nombre'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _segundoNombreCtrl,
                        decoration: const InputDecoration(labelText: 'Segundo nombre (opcional)'),
                        validator: (v) => BackendValidators.validateOptionalText(v, 'Segundo nombre'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _paternoCtrl,
                        decoration: const InputDecoration(labelText: 'Apellido paterno *'),
                        validator: (v) => BackendValidators.validateRequiredText(v, 'Apellido paterno'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _maternoCtrl,
                        decoration: const InputDecoration(labelText: 'Apellido materno *'),
                        validator: (v) => BackendValidators.validateRequiredText(v, 'Apellido materno'),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickBirthDate,
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Fecha de nacimiento * (mayor de 18 años)',
                            errorText: _birthDateError,
                            suffixIcon: const Icon(Icons.calendar_today_outlined),
                          ),
                          child: Text(
                            _birthDate == null
                                ? 'Seleccionar fecha'
                                : DateFormat('dd/MM/yyyy').format(_birthDate!),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _curpCtrl,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 18,
                        decoration: const InputDecoration(labelText: 'CURP (18 caracteres) *'),
                        validator: BackendValidators.validateCurp,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _rfcCtrl,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 13,
                        decoration: const InputDecoration(labelText: 'RFC (12 o 13 caracteres) *'),
                        validator: BackendValidators.validateRfc,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _sexo,
                        decoration: const InputDecoration(labelText: 'Sexo'),
                        items: const [
                          DropdownMenuItem(value: 'MASCULINO', child: Text('Masculino')),
                          DropdownMenuItem(value: 'FEMENINO', child: Text('Femenino')),
                        ],
                        onChanged: (v) => setState(() => _sexo = v ?? 'MASCULINO'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _estadoCivil,
                        decoration: const InputDecoration(labelText: 'Estado civil'),
                        items: const [
                          DropdownMenuItem(value: 'SOLTERO', child: Text('Soltero(a)')),
                          DropdownMenuItem(value: 'CASADO', child: Text('Casado(a)')),
                          DropdownMenuItem(value: 'DIVORCIADO', child: Text('Divorciado(a)')),
                          DropdownMenuItem(value: 'VIUDO', child: Text('Viudo(a)')),
                          DropdownMenuItem(value: 'UNION_LIBRE', child: Text('Unión libre')),
                        ],
                        onChanged: (v) => setState(() => _estadoCivil = v ?? 'SOLTERO'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _ocupacionCtrl,
                        decoration: const InputDecoration(labelText: 'Ocupación'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _ingresoCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Ingreso mensual (MXN)'),
                        validator: BackendValidators.validateMonthlyIncome,
                      ),
                      const SizedBox(height: 22),
                      _sectionTitle('2. Domicilio'),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _calleCtrl,
                        decoration: const InputDecoration(labelText: 'Calle *'),
                        validator: (v) => BackendValidators.validateRequiredText(v, 'La calle', max: 100),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _numExtCtrl,
                              decoration: const InputDecoration(labelText: 'Núm. exterior *'),
                              validator: BackendValidators.validateExteriorNumber,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _numIntCtrl,
                              decoration: const InputDecoration(labelText: 'Núm. interior'),
                              validator: (v) => BackendValidators.validateOptionalText(v, 'Núm. interior', max: 20),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _coloniaCtrl,
                        decoration: const InputDecoration(labelText: 'Colonia *'),
                        validator: (v) => BackendValidators.validateRequiredText(v, 'La colonia', max: 100),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _municipioCtrl,
                        decoration: const InputDecoration(labelText: 'Municipio / Alcaldía *'),
                        validator: (v) => BackendValidators.validateRequiredText(v, 'El municipio', max: 100),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _estado,
                        decoration: const InputDecoration(labelText: 'Estado *'),
                        items: _estadosMexico
                            .map((e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e.replaceAll('_', ' ')),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _estado = v ?? 'CIUDAD_DE_MEXICO'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _cpCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 5,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(labelText: 'Código postal *'),
                        validator: BackendValidators.validatePostalCode,
                      ),
                      const SizedBox(height: 22),
                      _sectionTitle('3. Contacto y credenciales'),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _correoCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Correo electrónico *'),
                        validator: BackendValidators.validateEmail,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _telefonoCtrl,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Teléfono móvil (10 dígitos) *',
                          helperText: 'Los últimos 4 dígitos serán tu NIP transaccional inicial.',
                        ),
                        validator: BackendValidators.validatePhone,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        maxLength: 12,
                        decoration: InputDecoration(
                          labelText: 'Contraseña (8 a 12 caracteres) *',
                          helperText: 'Mayúscula, minúscula, número y símbolo (@#\$%^&+=!._-*)',
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: BackendValidators.validateRegisterPassword,
                      ),
                      const SizedBox(height: 24),
                      PrimaryActionButton(
                        label: 'Registrarme y crear cuenta',
                        icon: Icons.person_add_alt_1_rounded,
                        isLoading: state.isBusy,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryLight,
        ),
      );
}
