import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/postal_code_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities/auth_entities.dart';
import '../cubit/auth_cubit.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.postalCodeService});

  final PostalCodeService? postalCodeService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const String _manualColoniaSentinel = '__MANUAL_COLONIA__';

  late final PostalCodeService _postalService;

  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _paternoCtrl = TextEditingController();
  final _maternoCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  final _rfcCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _ocupacionCtrl = TextEditingController();
  final _paisCtrl = TextEditingController(text: 'México');
  final _ciudadCtrl = TextEditingController();
  final _localidadCtrl = TextEditingController();
  final _calleCtrl = TextEditingController();
  final _numExtCtrl = TextEditingController();
  final _numIntCtrl = TextEditingController();
  final _coloniaCtrl = TextEditingController();
  final _municipioCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  DateTime? _birthDate;
  String _sexo = 'MASCULINO';
  String _estadoCivil = 'SOLTERO';
  double? _ingresoMensual;
  String _estado = 'CIUDAD_DE_MEXICO';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Postalia CP lookup state
  bool _cpLoading = false;
  String? _cpInfo;
  String? _cpError;
  String _lastQueriedCp = '';
  List<String> _colonias = const [];
  String? _selectedColoniaOption;
  bool _manualColoniaMode = true;

  // Email availability state
  bool _checkingEmail = false;
  bool? _emailAvailable;
  String _lastCheckedEmail = '';

  late final List<TextEditingController> _allControllers;

  @override
  void initState() {
    super.initState();
    _postalService = widget.postalCodeService ?? PostalCodeService();
    _allControllers = [
      _nombreCtrl,
      _segundoNombreCtrl,
      _paternoCtrl,
      _maternoCtrl,
      _curpCtrl,
      _rfcCtrl,
      _correoCtrl,
      _telefonoCtrl,
      _ocupacionCtrl,
      _paisCtrl,
      _ciudadCtrl,
      _localidadCtrl,
      _calleCtrl,
      _numExtCtrl,
      _numIntCtrl,
      _coloniaCtrl,
      _municipioCtrl,
      _cpCtrl,
      _passwordCtrl,
      _confirmPasswordCtrl,
    ];
    for (final c in _allControllers) {
      c.addListener(_onAnyFieldChanged);
    }
  }

  void _onAnyFieldChanged() {
    if (!mounted) return;
    final currentEmail = _correoCtrl.text.trim().toLowerCase();
    if (currentEmail != _lastCheckedEmail && _emailAvailable != null) {
      _emailAvailable = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    for (final c in _allControllers) {
      c.removeListener(_onAnyFieldChanged);
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _lookupPostalCode({bool force = false}) async {
    final cp = _cpCtrl.text.trim();
    if (cp.length != 5) {
      if (force) {
        AppAlerts.warning(
          context,
          title: 'Código postal incompleto',
          message: 'Ingresa los 5 dígitos de tu código postal para consultarlo.',
        );
      }
      return;
    }
    if (!force && cp == _lastQueriedCp) return;

    setState(() {
      _cpLoading = true;
      _cpError = null;
      _cpInfo = null;
      _lastQueriedCp = cp;
    });

    try {
      final result = await _postalService.lookup(cp);
      if (!mounted) return;

      setState(() {
        _cpLoading = false;
        _paisCtrl.text = result.pais;
        if (result.estadoEnum.isNotEmpty) {
          _estado = result.estadoEnum;
        }
        if (result.municipio.isNotEmpty) {
          _municipioCtrl.text = result.municipio;
        }
        if (result.ciudad.isNotEmpty) {
          _ciudadCtrl.text = result.ciudad;
        }
        if (result.localidad.isNotEmpty) {
          _localidadCtrl.text = result.localidad;
        }

        _colonias = result.colonias;
        if (_colonias.isNotEmpty) {
          _manualColoniaMode = false;
          _selectedColoniaOption = _colonias.first;
          _coloniaCtrl.text = _colonias.first;
        } else {
          _manualColoniaMode = true;
          _selectedColoniaOption = _manualColoniaSentinel;
        }
        _cpInfo =
            'CP ${result.codigoPostal}: ${result.municipio}, ${result.estadoNombre} (${_colonias.length} colonia${_colonias.length == 1 ? '' : 's'}).';
      });
    } on PostalCodeException catch (e) {
      if (!mounted) return;
      setState(() {
        _cpLoading = false;
        _cpError = e.message;
        _colonias = const [];
        _manualColoniaMode = true;
        _selectedColoniaOption = null;
      });
    }
  }

  Future<void> _verifyEmailAvailability() async {
    final email = _correoCtrl.text.trim().toLowerCase();
    if (BackendValidators.validateEmail(email) != null) return;
    if (email == _lastCheckedEmail && _emailAvailable != null) return;

    setState(() {
      _checkingEmail = true;
      _lastCheckedEmail = email;
    });
    final available = await context.read<AuthCubit>().checkEmailAvailable(email);
    if (!mounted) return;
    setState(() {
      _checkingEmail = false;
      _emailAvailable = available;
    });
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
      setState(() => _birthDate = picked);
    }
  }

  List<String> _pendingFields() {
    final missing = <String>[];
    if (BackendValidators.validateLettersOnlyText(_nombreCtrl.text, 'Primer nombre', max: 30) != null) {
      missing.add('Primer nombre');
    }
    if (BackendValidators.validateLettersOnlyText(
          _segundoNombreCtrl.text,
          'Segundo nombre',
          required: false,
          max: 30,
        ) !=
        null) {
      missing.add('Segundo nombre');
    }
    if (BackendValidators.validateLettersOnlyText(_paternoCtrl.text, 'Apellido paterno', max: 30) != null) {
      missing.add('Apellido paterno');
    }
    if (BackendValidators.validateLettersOnlyText(_maternoCtrl.text, 'Apellido materno', max: 30) != null) {
      missing.add('Apellido materno');
    }
    if (BackendValidators.validateBirthDate(_birthDate) != null) {
      missing.add('Fecha de nacimiento (+18 años)');
    }
    if (BackendValidators.validateCurp(_curpCtrl.text) != null) {
      missing.add('CURP (18 caracteres RENAPO)');
    }
    if (BackendValidators.validateRfc(_rfcCtrl.text) != null) {
      missing.add('RFC (12-13 caracteres SAT)');
    }
    if (BackendValidators.validateLettersOnlyText(
          _ocupacionCtrl.text,
          'Ocupación',
          max: 30,
        ) !=
        null) {
      missing.add('Ocupación');
    }
    if (_ingresoMensual == null) {
      missing.add('Ingreso mensual');
    }
    if (BackendValidators.validatePostalCode(_cpCtrl.text) != null) {
      missing.add('Código postal (5 dígitos)');
    }
    if (BackendValidators.validateLettersOnlyText(_paisCtrl.text, 'País', max: 30) != null) {
      missing.add('País');
    }
    if (BackendValidators.validateLettersOnlyText(
          _municipioCtrl.text,
          'Municipio / Alcaldía',
          max: 40,
        ) !=
        null) {
      missing.add('Municipio / Alcaldía');
    }
    if (BackendValidators.validateRequiredText(_coloniaCtrl.text, 'Colonia', max: 40) != null) {
      missing.add('Colonia');
    }
    if (BackendValidators.validateRequiredText(_calleCtrl.text, 'Calle', max: 40) != null) {
      missing.add('Calle');
    }
    if (BackendValidators.validateExteriorNumber(_numExtCtrl.text) != null) {
      missing.add('Núm. exterior (solo dígitos)');
    }
    if (BackendValidators.validateInteriorNumber(_numIntCtrl.text) != null) {
      missing.add('Núm. interior (solo dígitos)');
    }
    if (BackendValidators.validateEmail(_correoCtrl.text) != null || _emailAvailable == false) {
      missing.add(_emailAvailable == false ? 'Correo ya registrado' : 'Correo electrónico');
    }
    if (BackendValidators.validatePhone(_telefonoCtrl.text) != null) {
      missing.add('Teléfono móvil (10 dígitos)');
    }
    if (BackendValidators.validateRegisterPassword(_passwordCtrl.text) != null) {
      missing.add('Contraseña segura (8-12 caracteres)');
    }
    if (BackendValidators.validateConfirmPassword(
          _confirmPasswordCtrl.text,
          _passwordCtrl.text,
        ) !=
        null) {
      missing.add('Confirmación de contraseña');
    }
    return missing;
  }

  void _normalizeAllTextFields() {
    _nombreCtrl.text = BackendValidators.toTitleCase(_nombreCtrl.text);
    _segundoNombreCtrl.text = BackendValidators.toTitleCase(_segundoNombreCtrl.text);
    _paternoCtrl.text = BackendValidators.toTitleCase(_paternoCtrl.text);
    _maternoCtrl.text = BackendValidators.toTitleCase(_maternoCtrl.text);
    _ocupacionCtrl.text = BackendValidators.toTitleCase(_ocupacionCtrl.text);
    _paisCtrl.text = BackendValidators.toTitleCase(_paisCtrl.text);
    _ciudadCtrl.text = BackendValidators.toTitleCase(_ciudadCtrl.text);
    _localidadCtrl.text = BackendValidators.toTitleCase(_localidadCtrl.text);
    _municipioCtrl.text = BackendValidators.toTitleCase(_municipioCtrl.text);
    _coloniaCtrl.text = BackendValidators.toTitleCase(_coloniaCtrl.text);
    _calleCtrl.text = BackendValidators.toTitleCase(_calleCtrl.text);
    _correoCtrl.text = _correoCtrl.text.trim().toLowerCase();
    _curpCtrl.text = _curpCtrl.text.trim().toUpperCase();
    _rfcCtrl.text = _rfcCtrl.text.trim().toUpperCase();
    _telefonoCtrl.text = _telefonoCtrl.text.trim();
    _numExtCtrl.text = _numExtCtrl.text.trim();
    _numIntCtrl.text = _numIntCtrl.text.trim();
    _cpCtrl.text = _cpCtrl.text.trim();
    _passwordCtrl.text = _passwordCtrl.text.trim();
    _confirmPasswordCtrl.text = _confirmPasswordCtrl.text.trim();
  }

  Future<void> _submit() async {
    _normalizeAllTextFields();
    final pending = _pendingFields();
    if (!(_formKey.currentState?.validate() ?? false) || pending.isNotEmpty) {
      await AppAlerts.warning(
        context,
        title: 'Revisa tus datos',
        message: 'Completa o corrige los siguientes campos:\n• ${pending.join('\n• ')}',
      );
      return;
    }

    final params = RegisterParams(
      nombre: _nombreCtrl.text,
      segundoNombre: _segundoNombreCtrl.text.trim().isEmpty
          ? null
          : _segundoNombreCtrl.text.trim(),
      apellidoPaterno: _paternoCtrl.text,
      apellidoMaterno: _maternoCtrl.text,
      fechaNacimiento: DateFormat('yyyy-MM-dd').format(_birthDate!),
      curp: _curpCtrl.text,
      rfc: _rfcCtrl.text,
      correo: _correoCtrl.text,
      telefono: _telefonoCtrl.text.trim(),
      sexo: _sexo,
      estadoCivil: _estadoCivil,
      ocupacion: _ocupacionCtrl.text,
      ingresoMensual: _ingresoMensual,
      calle: _calleCtrl.text,
      numeroExterior: _numExtCtrl.text.trim(),
      numeroInterior:
          _numIntCtrl.text.trim().isEmpty ? null : _numIntCtrl.text.trim(),
      colonia: _coloniaCtrl.text,
      municipio: _municipioCtrl.text,
      estado: _estado,
      codigoPostal: int.parse(_cpCtrl.text.trim()),
      password: _passwordCtrl.text,
    );

    if (!mounted) return;
    context.read<AuthCubit>().register(params);
  }

  @override
  Widget build(BuildContext context) {
    final pending = _pendingFields();
    final pwStatus = BackendValidators.evaluatePasswordChecklist(_passwordCtrl.text);
    final curpUpper = _curpCtrl.text.trim().toUpperCase();
    final rfcUpper = _rfcCtrl.text.trim().toUpperCase();
    final phone = _telefonoCtrl.text.trim();
    final cp = _cpCtrl.text.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear cuenta bancaria'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ThemeToggleButton(),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) async {
            if (state.registrationResult != null) {
              final r = state.registrationResult!;
              await AppAlerts.success(
                context,
                title: '¡Cuenta creada con éxito!',
                message:
                    '${r.message}\n\nCuenta bancaria: ${r.accountNumber}\nSaldo inicial: ${Formatters.currency(r.initialBalance)}\n\nAhora inicia sesión y configura tu verificación 2FA.',
                confirmLabel: 'Ir a iniciar sesión',
              );
              if (context.mounted) {
                context.go('/login');
              }
            }
          },
          builder: (context, state) {
            final isFormValid = pending.isEmpty && !_checkingEmail;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ResponsiveBox(
                maxWidth: 720,
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.errorMessage != null) ...[
                        FeedbackBanner(message: state.errorMessage!),
                        const SizedBox(height: 16),
                      ],
                      // Section 1: Datos personales
                      _sectionCard(
                        context,
                        step: '1',
                        title: 'Datos personales',
                        subtitle:
                            'Usa tu nombre oficial (formato Nombre Propio, sin números).',
                        children: [
                          _responsiveRow(
                            TextFormField(
                              controller: _nombreCtrl,
                              autocorrect: false,
                              maxLength: 30,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: false),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Primer nombre *',
                                hintText: 'Ej. María',
                                counterText: '',
                              ),
                              validator: (v) =>
                                  BackendValidators.validateLettersOnlyText(
                                v,
                                'Primer nombre',
                                max: 30,
                              ),
                            ),
                            TextFormField(
                              controller: _segundoNombreCtrl,
                              autocorrect: false,
                              maxLength: 30,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: false),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Segundo nombre (opcional)',
                                hintText: 'Ej. Fernanda',
                                counterText: '',
                              ),
                              validator: (v) =>
                                  BackendValidators.validateLettersOnlyText(
                                v,
                                'Segundo nombre',
                                required: false,
                                max: 30,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _responsiveRow(
                            TextFormField(
                              controller: _paternoCtrl,
                              autocorrect: false,
                              maxLength: 30,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: false),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Apellido paterno *',
                                hintText: 'Ej. González',
                                counterText: '',
                              ),
                              validator: (v) =>
                                  BackendValidators.validateLettersOnlyText(
                                v,
                                'Apellido paterno',
                                max: 30,
                              ),
                            ),
                            TextFormField(
                              controller: _maternoCtrl,
                              autocorrect: false,
                              maxLength: 30,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: false),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Apellido materno *',
                                hintText: 'Ej. Hernández',
                                counterText: '',
                              ),
                              validator: (v) =>
                                  BackendValidators.validateLettersOnlyText(
                                v,
                                'Apellido materno',
                                max: 30,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: _pickBirthDate,
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Fecha de nacimiento *',
                                errorText: _birthDate != null
                                    ? BackendValidators.validateBirthDate(_birthDate)
                                    : null,
                                suffixIcon: const Icon(Icons.calendar_today_outlined),
                              ),
                              child: Text(
                                _birthDate == null
                                    ? 'Seleccionar fecha (mayor de 18 años)'
                                    : DateFormat('dd/MM/yyyy').format(_birthDate!),
                                style: TextStyle(
                                  color: _birthDate == null
                                      ? context.gpTextSecondary
                                      : context.gpTextPrimary,
                                  fontSize: 15.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _responsiveRow(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextFormField(
                                  controller: _curpCtrl,
                                  textCapitalization: TextCapitalization.characters,
                                  maxLength: 18,
                                  inputFormatters: [UpperCaseTextInputFormatter()],
                                  decoration: const InputDecoration(
                                    labelText: 'CURP *',
                                    hintText: '18 caracteres',
                                    counterText: '',
                                  ),
                                  validator: BackendValidators.validateCurp,
                                ),
                                FieldChecklist(
                                  items: [
                                    ChecklistRequirement(
                                      label: '${curpUpper.length}/18 caracteres',
                                      met: curpUpper.length == 18,
                                    ),
                                    ChecklistRequirement(
                                      label: 'Formato RENAPO',
                                      met: BackendValidators.validateCurp(curpUpper) == null,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextFormField(
                                  controller: _rfcCtrl,
                                  textCapitalization: TextCapitalization.characters,
                                  maxLength: 13,
                                  inputFormatters: [UpperCaseTextInputFormatter()],
                                  decoration: const InputDecoration(
                                    labelText: 'RFC *',
                                    hintText: '12 o 13 caracteres',
                                    counterText: '',
                                  ),
                                  validator: BackendValidators.validateRfc,
                                ),
                                FieldChecklist(
                                  items: [
                                    ChecklistRequirement(
                                      label: '${rfcUpper.length}/13 caracteres',
                                      met: rfcUpper.length == 12 || rfcUpper.length == 13,
                                    ),
                                    ChecklistRequirement(
                                      label: 'Formato SAT',
                                      met: BackendValidators.validateRfc(rfcUpper) == null,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _responsiveRow(
                            DropdownButtonFormField<String>(
                              initialValue: _sexo,
                              decoration: const InputDecoration(labelText: 'Sexo *'),
                              items: const [
                                DropdownMenuItem(value: 'MASCULINO', child: Text('Masculino')),
                                DropdownMenuItem(value: 'FEMENINO', child: Text('Femenino')),
                              ],
                              onChanged: (v) => setState(() => _sexo = v ?? 'MASCULINO'),
                            ),
                            DropdownButtonFormField<String>(
                              initialValue: _estadoCivil,
                              decoration: const InputDecoration(labelText: 'Estado civil *'),
                              items: const [
                                DropdownMenuItem(value: 'SOLTERO', child: Text('Soltero(a)')),
                                DropdownMenuItem(value: 'CASADO', child: Text('Casado(a)')),
                                DropdownMenuItem(value: 'DIVORCIADO', child: Text('Divorciado(a)')),
                                DropdownMenuItem(value: 'VIUDO', child: Text('Viudo(a)')),
                                DropdownMenuItem(value: 'UNION_LIBRE', child: Text('Unión libre')),
                              ],
                              onChanged: (v) => setState(() => _estadoCivil = v ?? 'SOLTERO'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _responsiveRow(
                            TextFormField(
                              controller: _ocupacionCtrl,
                              autocorrect: false,
                              maxLength: 30,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: false),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Ocupación *',
                                hintText: 'Ej. Ingeniero de Software',
                                counterText: '',
                              ),
                              validator: (v) =>
                                  BackendValidators.validateLettersOnlyText(
                                v,
                                'Ocupación',
                                max: 30,
                              ),
                            ),
                            DropdownButtonFormField<double>(
                              initialValue: _ingresoMensual,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Ingreso mensual (MXN) *',
                                hintText: 'Selecciona un rango',
                              ),
                              items: BackendValidators.monthlyIncomeRanges
                                  .map(
                                    (r) => DropdownMenuItem<double>(
                                      value: r.value,
                                      child: Text(
                                        r.label,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              validator: (v) => v == null
                                  ? 'Selecciona un rango de ingreso mensual'
                                  : null,
                              onChanged: (v) =>
                                  setState(() => _ingresoMensual = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Section 2: Domicilio con Postalia
                      _sectionCard(
                        context,
                        step: '2',
                        title: 'Domicilio (autocompletado por Código Postal)',
                        subtitle:
                            'Ingresa tu código postal de 5 dígitos para cargar estado, municipio, ciudad y colonias.',
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _cpCtrl,
                                  keyboardType: TextInputType.number,
                                  maxLength: 5,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (val) {
                                    if (val.length == 5) {
                                      _lookupPostalCode();
                                    }
                                  },
                                  decoration: const InputDecoration(
                                    labelText: 'Código postal *',
                                    hintText: '06600',
                                    counterText: '',
                                    prefixIcon: Icon(Icons.location_on_outlined),
                                  ),
                                  validator: BackendValidators.validatePostalCode,
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 54,
                                child: ElevatedButton.icon(
                                  onPressed: _cpLoading
                                      ? null
                                      : () => _lookupPostalCode(force: true),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(124, 54),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                  ),
                                  icon: _cpLoading
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.search_rounded, size: 19),
                                  label: const Text('Buscar CP'),
                                ),
                              ),
                            ],
                          ),
                          FieldChecklist(
                            items: [
                              ChecklistRequirement(
                                label: '${cp.length}/5 dígitos numéricos',
                                met: BackendValidators.validatePostalCode(cp) == null,
                              ),
                            ],
                          ),
                          if (_cpInfo != null) ...[
                            const SizedBox(height: 10),
                            FeedbackBanner(message: _cpInfo!, isError: false),
                          ],
                          if (_cpError != null) ...[
                            const SizedBox(height: 10),
                            FeedbackBanner(
                              message: _cpError!,
                              isError: false,
                              isWarning: true,
                            ),
                          ],
                          const SizedBox(height: 14),
                          _responsiveRow(
                            TextFormField(
                              controller: _paisCtrl,
                              autocorrect: false,
                              maxLength: 30,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: false),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'País *',
                                counterText: '',
                              ),
                              validator: (v) =>
                                  BackendValidators.validateLettersOnlyText(
                                v,
                                'País',
                                max: 30,
                              ),
                            ),
                            DropdownButtonFormField<String>(
                              key: ValueKey(_estado),
                              initialValue: _estado,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Estado *'),
                              items: PostalCodeService.estadosMexico
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e.key,
                                      child: Text(
                                        e.value,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _estado = v ?? 'CIUDAD_DE_MEXICO'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _responsiveRow(
                            TextFormField(
                              controller: _municipioCtrl,
                              autocorrect: false,
                              maxLength: 40,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: false),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Municipio / Alcaldía *',
                                counterText: '',
                              ),
                              validator: (v) =>
                                  BackendValidators.validateLettersOnlyText(
                                v,
                                'Municipio / Alcaldía',
                                max: 40,
                              ),
                            ),
                            TextFormField(
                              controller: _ciudadCtrl,
                              autocorrect: false,
                              maxLength: 40,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: false),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Ciudad',
                                counterText: '',
                              ),
                              validator: (v) =>
                                  BackendValidators.validateLettersOnlyText(
                                v,
                                'Ciudad',
                                required: false,
                                max: 40,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (_colonias.isNotEmpty) ...[
                            DropdownButtonFormField<String>(
                              key: ValueKey('col_${_colonias.length}_$_selectedColoniaOption'),
                              initialValue: _selectedColoniaOption,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Colonia *',
                              ),
                              items: [
                                ..._colonias.map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c, overflow: TextOverflow.ellipsis),
                                  ),
                                ),
                                const DropdownMenuItem(
                                  value: _manualColoniaSentinel,
                                  child: Text('Otra colonia (escribir manualmente)'),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  _selectedColoniaOption = val;
                                  if (val == _manualColoniaSentinel) {
                                    _manualColoniaMode = true;
                                    _coloniaCtrl.clear();
                                  } else if (val != null) {
                                    _manualColoniaMode = false;
                                    _coloniaCtrl.text = val;
                                  }
                                });
                              },
                            ),
                            if (_manualColoniaMode) const SizedBox(height: 12),
                          ],
                          if (_manualColoniaMode)
                            TextFormField(
                              controller: _coloniaCtrl,
                              autocorrect: false,
                              maxLength: 40,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: true),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Colonia *',
                                hintText: 'Ej. Juárez',
                                counterText: '',
                              ),
                              validator: (v) => BackendValidators.validateRequiredText(
                                v,
                                'La colonia',
                                max: 40,
                              ),
                            ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _localidadCtrl,
                            autocorrect: false,
                            maxLength: 40,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [
                              TitleCaseTextInputFormatter(allowNumbers: false),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Localidad / Zona (opcional)',
                              counterText: '',
                            ),
                            validator: (v) =>
                                BackendValidators.validateLettersOnlyText(
                              v,
                              'Localidad',
                              required: false,
                              max: 40,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _calleCtrl,
                            autocorrect: false,
                            maxLength: 40,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [
                              TitleCaseTextInputFormatter(allowNumbers: true),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Calle *',
                              hintText: 'Ej. Avenida Paseo de la Reforma',
                              counterText: '',
                            ),
                            validator: (v) => BackendValidators.validateRequiredText(
                              v,
                              'La calle',
                              max: 40,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _numExtCtrl,
                                  keyboardType: TextInputType.number,
                                  maxLength: 10,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Núm. exterior *',
                                    hintText: 'Solo dígitos',
                                    counterText: '',
                                  ),
                                  validator: BackendValidators.validateExteriorNumber,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _numIntCtrl,
                                  keyboardType: TextInputType.number,
                                  maxLength: 10,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Núm. interior (opcional)',
                                    hintText: 'Solo dígitos',
                                    counterText: '',
                                  ),
                                  validator: BackendValidators.validateInteriorNumber,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Section 3: Contacto y credenciales
                      _sectionCard(
                        context,
                        step: '3',
                        title: 'Contacto y credenciales de acceso',
                        subtitle:
                            'Tu NIP transaccional inicial serán los últimos 4 dígitos de tu teléfono.',
                        children: [
                          Focus(
                            onFocusChange: (hasFocus) {
                              if (!hasFocus) _verifyEmailAvailability();
                            },
                            child: TextFormField(
                              controller: _correoCtrl,
                              autocorrect: false,
                              maxLength: 50,
                              keyboardType: TextInputType.emailAddress,
                              inputFormatters: const [NoSpacesInputFormatter()],
                              decoration: InputDecoration(
                                labelText: 'Correo electrónico *',
                                hintText: 'usuario@correo.com',
                                counterText: '',
                                prefixIcon: const Icon(Icons.email_outlined),
                                suffixIcon: _checkingEmail
                                    ? const Padding(
                                        padding: EdgeInsets.all(14),
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      )
                                    : _emailAvailable == true
                                        ? Icon(
                                            Icons.check_circle_rounded,
                                            color: context.gpSuccess,
                                          )
                                        : _emailAvailable == false
                                            ? Icon(
                                                Icons.cancel_rounded,
                                                color: context.gpDanger,
                                              )
                                            : null,
                                errorText: _emailAvailable == false
                                    ? 'Este correo ya está registrado'
                                    : null,
                              ),
                              validator: BackendValidators.validateEmail,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _telefonoCtrl,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Teléfono móvil (10 dígitos) *',
                              hintText: '5512345678',
                              counterText: '',
                              prefixIcon: Icon(Icons.phone_android_rounded),
                            ),
                            validator: BackendValidators.validatePhone,
                          ),
                          FieldChecklist(
                            items: [
                              ChecklistRequirement(
                                label: '${phone.length}/10 dígitos',
                                met: phone.length == 10,
                              ),
                              ChecklistRequirement(
                                label: 'Sin iniciar en 0',
                                met: phone.isNotEmpty && !phone.startsWith('0'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            maxLength: 12,
                            inputFormatters: const [NoSpacesInputFormatter()],
                            decoration: InputDecoration(
                              labelText: 'Contraseña (8 a 12 caracteres) *',
                              counterText: '',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword ? 'Mostrar' : 'Ocultar',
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
                            validator: BackendValidators.validateRegisterPassword,
                          ),
                          FieldChecklist(
                            items: [
                              ChecklistRequirement(
                                label: '8-12 caracteres',
                                met: pwStatus.lengthOk,
                              ),
                              ChecklistRequirement(
                                label: 'Mayúscula',
                                met: pwStatus.hasUpper,
                              ),
                              ChecklistRequirement(
                                label: 'Minúscula',
                                met: pwStatus.hasLower,
                              ),
                              ChecklistRequirement(
                                label: 'Número',
                                met: pwStatus.hasNumber,
                              ),
                              ChecklistRequirement(
                                label: 'Símbolo',
                                met: pwStatus.hasSpecial,
                              ),
                              ChecklistRequirement(
                                label: 'Sin espacios',
                                met: _passwordCtrl.text.isNotEmpty && pwStatus.noSpaces,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmPasswordCtrl,
                            obscureText: _obscureConfirmPassword,
                            maxLength: 12,
                            inputFormatters: const [NoSpacesInputFormatter()],
                            decoration: InputDecoration(
                              labelText: 'Confirmar contraseña *',
                              counterText: '',
                              prefixIcon: const Icon(Icons.lock_reset_rounded),
                              suffixIcon: IconButton(
                                tooltip: _obscureConfirmPassword
                                    ? 'Mostrar'
                                    : 'Ocultar',
                                icon: Icon(
                                  _obscureConfirmPassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscureConfirmPassword =
                                      !_obscureConfirmPassword,
                                ),
                              ),
                            ),
                            validator: (v) =>
                                BackendValidators.validateConfirmPassword(
                              v,
                              _passwordCtrl.text,
                            ),
                          ),
                          FieldChecklist(
                            items: [
                              ChecklistRequirement(
                                label: 'Las contraseñas coinciden',
                                met: _confirmPasswordCtrl.text.isNotEmpty &&
                                    _confirmPasswordCtrl.text ==
                                        _passwordCtrl.text,
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Pending fields summary
                      if (pending.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: context.gpPrimarySoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.gpBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.checklist_rounded,
                                    size: 19,
                                    color: context.gpPrimary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Campos pendientes (${pending.length}):',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: context.gpTextPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                pending.join(' · '),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: context.gpTextSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      PrimaryActionButton(
                        key: const Key('register_submit_button'),
                        label: 'Crear cuenta bancaria',
                        icon: Icons.person_add_alt_1_rounded,
                        isLoading: state.isBusy,
                        onPressed: isFormValid ? _submit : null,
                      ),
                      const SizedBox(height: 28),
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

  Widget _sectionCard(
    BuildContext context, {
    required String step,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.gpPrimarySolid,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    step,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: context.gpTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13.5,
                color: context.gpTextSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _responsiveRow(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 500) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 14), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}
