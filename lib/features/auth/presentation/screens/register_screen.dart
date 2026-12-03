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
  final _scrollCtrl = ScrollController();
  int _currentStep = 1;
  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _paternoCtrl = TextEditingController();
  final _maternoCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  final _rfcCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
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
  String? _ocupacion;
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

  // Availability state (CURP, RFC, Email)
  bool _checkingCurp = false;
  bool? _curpAvailable;
  String _lastCheckedCurp = '';

  bool _checkingRfc = false;
  bool? _rfcAvailable;
  String _lastCheckedRfc = '';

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
    final currentCurp = _curpCtrl.text.trim().toUpperCase();
    if (currentCurp != _lastCheckedCurp && _curpAvailable != null) {
      _curpAvailable = null;
    }
    final currentRfc = _rfcCtrl.text.trim().toUpperCase();
    if (currentRfc != _lastCheckedRfc && _rfcAvailable != null) {
      _rfcAvailable = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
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

  Future<bool> _verifyCurpAvailability({bool force = false}) async {
    final curp = _curpCtrl.text.trim().toUpperCase();
    if (BackendValidators.validateCurp(curp) != null) return false;
    if (!force && curp == _lastCheckedCurp && _curpAvailable != null) {
      return _curpAvailable == true;
    }

    setState(() {
      _checkingCurp = true;
      _lastCheckedCurp = curp;
    });
    final available = await context.read<AuthCubit>().checkCurpAvailable(curp);
    if (!mounted) return false;
    setState(() {
      _checkingCurp = false;
      _curpAvailable = available;
    });
    if (available == false) {
      AppAlerts.warning(
        context,
        title: 'CURP ya registrada',
        message: 'Ya existe una cuenta registrada con esta CURP.',
      );
      return false;
    }
    return true;
  }

  Future<bool> _verifyRfcAvailability({bool force = false}) async {
    final rfc = _rfcCtrl.text.trim().toUpperCase();
    if (BackendValidators.validateRfc(rfc) != null) return false;
    if (!force && rfc == _lastCheckedRfc && _rfcAvailable != null) {
      return _rfcAvailable == true;
    }

    setState(() {
      _checkingRfc = true;
      _lastCheckedRfc = rfc;
    });
    final available = await context.read<AuthCubit>().checkRfcAvailable(rfc);
    if (!mounted) return false;
    setState(() {
      _checkingRfc = false;
      _rfcAvailable = available;
    });
    if (available == false) {
      AppAlerts.warning(
        context,
        title: 'RFC ya registrado',
        message: 'Ya existe una cuenta registrada con este RFC.',
      );
      return false;
    }
    return true;
  }

  Future<bool> _verifyEmailAvailability({bool force = false}) async {
    final email = _correoCtrl.text.trim().toLowerCase();
    if (BackendValidators.validateEmail(email) != null) return false;
    if (!force && email == _lastCheckedEmail && _emailAvailable != null) {
      return _emailAvailable == true;
    }

    setState(() {
      _checkingEmail = true;
      _lastCheckedEmail = email;
    });
    final available = await context.read<AuthCubit>().checkEmailAvailable(email);
    if (!mounted) return false;
    setState(() {
      _checkingEmail = false;
      _emailAvailable = available;
    });
    if (available == false) {
      AppAlerts.warning(
        context,
        title: 'Correo no disponible',
        message: 'El correo electrónico ya está registrado.',
      );
      return false;
    }
    return true;
  }

  void _scrollToTop() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
  }

  List<String> _pendingFieldsForStep(int step) {
    final missing = <String>[];
    if (step == 1) {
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
      if (BackendValidators.validateCurp(
                _curpCtrl.text,
                birthDate: _birthDate,
                sexo: _sexo,
              ) !=
              null ||
          _curpAvailable == false) {
        missing.add(_curpAvailable == false ? 'CURP ya registrada' : 'CURP (18 caracteres RENAPO)');
      }
      if (BackendValidators.validateRfc(
                _rfcCtrl.text,
                birthDate: _birthDate,
              ) !=
              null ||
          _rfcAvailable == false) {
        missing.add(_rfcAvailable == false ? 'RFC ya registrado' : 'RFC (12-13 caracteres SAT)');
      }
      if (_ocupacion == null || _ocupacion!.isEmpty) {
        missing.add('Ocupación');
      }
      if (_ingresoMensual == null) {
        missing.add('Ingreso mensual');
      }
      return missing;
    }

    if (step == 2) {
      if (BackendValidators.validatePostalCode(_cpCtrl.text) != null) {
        missing.add('Código postal (5 dígitos)');
      }
      if (BackendValidators.validateLettersOnlyText(_paisCtrl.text, 'País', max: 50) != null) {
        missing.add('País');
      }
      if (BackendValidators.validateLettersOnlyText(
            _municipioCtrl.text,
            'Municipio / Alcaldía',
            max: 50,
          ) !=
          null) {
        missing.add('Municipio / Alcaldía');
      }
      if (BackendValidators.validateRequiredText(_coloniaCtrl.text, 'Colonia', max: 50) != null) {
        missing.add('Colonia');
      }
      if (BackendValidators.validateRequiredText(_calleCtrl.text, 'Calle', max: 50) != null) {
        missing.add('Calle');
      }
      if (BackendValidators.validateExteriorNumber(_numExtCtrl.text) != null) {
        missing.add('Núm. exterior (solo dígitos)');
      }
      if (BackendValidators.validateInteriorNumber(_numIntCtrl.text) != null) {
        missing.add('Núm. interior (solo dígitos)');
      }
      return missing;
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

  bool _canNavigateToStep(int target) {
    if (target <= _currentStep) return true;
    if (target == 2) {
      return _pendingFieldsForStep(1).isEmpty &&
          !_checkingCurp &&
          !_checkingRfc &&
          _curpAvailable != false &&
          _rfcAvailable != false;
    }
    return _pendingFieldsForStep(1).isEmpty &&
        _curpAvailable != false &&
        _rfcAvailable != false &&
        _pendingFieldsForStep(2).isEmpty &&
        !_cpLoading;
  }

  void _goToStep(int target) {
    if (target == _currentStep) return;
    if (target < _currentStep || _canNavigateToStep(target)) {
      setState(() => _currentStep = target);
      _scrollToTop();
    }
  }

  void _previousStep() {
    if (_currentStep > 1) {
      setState(() => _currentStep -= 1);
      _scrollToTop();
    }
  }

  Future<void> _nextStep() async {
    _formKey.currentState?.validate();
    if (_currentStep == 1) {
      final results = await Future.wait([
        _verifyCurpAvailability(),
        _verifyRfcAvailability(),
      ]);
      if (!mounted) return;
      final pending1 = _pendingFieldsForStep(1);
      if (!results[0] || !results[1] || pending1.isNotEmpty) {
        return;
      }
      setState(() => _currentStep = 2);
      _scrollToTop();
      return;
    }

    if (_currentStep == 2) {
      final pending2 = _pendingFieldsForStep(2);
      if (pending2.isNotEmpty) return;
      setState(() => _currentStep = 3);
      _scrollToTop();
    }
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final minDate = DateTime(now.year - 100, now.month, now.day);
    final maxDate = DateTime(now.year - 18, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: minDate,
      lastDate: maxDate,
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  List<String> _pendingFields() => [
        ..._pendingFieldsForStep(1),
        ..._pendingFieldsForStep(2),
        ..._pendingFieldsForStep(3),
      ];

  void _normalizeAllTextFields() {
    _nombreCtrl.text = BackendValidators.toTitleCase(_nombreCtrl.text);
    _segundoNombreCtrl.text = BackendValidators.toTitleCase(_segundoNombreCtrl.text);
    _paternoCtrl.text = BackendValidators.toTitleCase(_paternoCtrl.text);
    _maternoCtrl.text = BackendValidators.toTitleCase(_maternoCtrl.text);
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
    final checks = await Future.wait([
      _verifyCurpAvailability(),
      _verifyRfcAvailability(),
      _verifyEmailAvailability(),
    ]);
    if (!mounted) return;
    if (!checks[0] || !checks[1]) {
      setState(() => _currentStep = 1);
      _scrollToTop();
      return;
    }
    if (!checks[2]) {
      setState(() => _currentStep = 3);
      return;
    }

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
      ocupacion: _ocupacion,
      ingresoMensual: _ingresoMensual,
      calle: _calleCtrl.text,
      numeroExterior: _numExtCtrl.text.trim(),
      numeroInterior:
          _numIntCtrl.text.trim().isEmpty ? null : _numIntCtrl.text.trim(),
      colonia: _coloniaCtrl.text,
      localidad: _localidadCtrl.text.trim().isEmpty
          ? null
          : _localidadCtrl.text.trim(),
      municipio: _municipioCtrl.text,
      ciudad: _ciudadCtrl.text.trim().isEmpty
          ? null
          : _ciudadCtrl.text.trim(),
      estado: _estado,
      pais: _paisCtrl.text.trim().isEmpty ? null : _paisCtrl.text.trim(),
      codigoPostal: int.parse(_cpCtrl.text.trim()),
      password: _passwordCtrl.text,
    );

    if (!mounted) return;
    context.read<AuthCubit>().register(params);
  }

  Future<void> _showAccountCreatedModal(
    BuildContext context,
    RegistrationResult result,
  ) async {
    final phone = _telefonoCtrl.text.trim();
    final initialPin = (result.initialPin != null && result.initialPin!.trim().isNotEmpty)
        ? result.initialPin!.trim()
        : (phone.length >= 4 ? phone.substring(phone.length - 4) : '1234');
    var copied = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: ctx.gpCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: ctx.gpBorder),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ctx.gpSuccess.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: ctx.gpSuccess,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '¡Cuenta creada con éxito!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: ctx.gpTextPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ctx.gpSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ctx.gpBorder),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Cuenta bancaria',
                            style: TextStyle(
                              fontSize: 13,
                              color: ctx.gpTextSecondary,
                            ),
                          ),
                          Text(
                            result.accountNumber,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: ctx.gpTextPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Saldo inicial',
                            style: TextStyle(
                              fontSize: 13,
                              color: ctx.gpTextSecondary,
                            ),
                          ),
                          Text(
                            Formatters.currency(result.initialBalance),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: ctx.gpSuccess,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: ctx.gpPrimarySoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: ctx.gpPrimary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.key_rounded, size: 16, color: ctx.gpPrimary),
                          const SizedBox(width: 6),
                          Text(
                            'TU NIP TRANSACCIONAL INICIAL',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: ctx.gpPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        initialPin,
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 10,
                          color: ctx.gpTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: initialPin));
                          setDialogState(() => copied = true);
                          if (ctx.mounted) {
                            AppAlerts.toast(
                              ctx,
                              message: 'NIP copiado al portapapeles',
                              kind: AlertKind.success,
                            );
                          }
                        },
                        icon: Icon(
                          copied ? Icons.check_rounded : Icons.copy_rounded,
                          size: 16,
                        ),
                        label: Text(copied ? 'NIP copiado' : 'Copiar NIP'),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Usarás este NIP de 4 dígitos para autorizar tus compras y pagos. También podrás verlo o cambiarlo en cualquier momento desde Seguridad.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: ctx.gpTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Entendido, ir a iniciar sesión'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCurrentStep = _pendingFieldsForStep(_currentStep);
    final pendingAll = _pendingFields();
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
              await _showAccountCreatedModal(context, r);
              if (context.mounted) {
                context.go('/login');
              }
            }
          },
          builder: (context, state) {
            final isFormValid = pendingAll.isEmpty &&
                !_checkingEmail &&
                !_checkingCurp &&
                !_checkingRfc &&
                _curpAvailable != false &&
                _rfcAvailable != false &&
                _emailAvailable != false;
            final canAdvanceStep = pendingCurrentStep.isEmpty &&
                !(_currentStep == 1 && (_checkingCurp || _checkingRfc)) &&
                !(_currentStep == 2 && _cpLoading);

            return SingleChildScrollView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(20),
              child: ResponsiveBox(
                maxWidth: 720,
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildStepIndicator(context),
                      const SizedBox(height: 16),
                      if (state.errorMessage != null) ...[
                        FeedbackBanner(message: state.errorMessage!),
                        const SizedBox(height: 16),
                      ],
                      // Section 1: Datos personales
                      if (_currentStep == 1)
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
                                hintText: 'Nombre',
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
                                hintText: 'Segundo nombre',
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
                                hintText: 'Apellido paterno',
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
                                hintText: 'Apellido materno',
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
                                Focus(
                                  onFocusChange: (hasFocus) {
                                    if (!hasFocus) _verifyCurpAvailability();
                                  },
                                  child: TextFormField(
                                    controller: _curpCtrl,
                                    textCapitalization: TextCapitalization.characters,
                                    maxLength: 18,
                                    inputFormatters: [UpperCaseTextInputFormatter()],
                                    decoration: InputDecoration(
                                      labelText: 'CURP *',
                                      hintText: 'Ej. ABCD990101HDFRRL01',
                                      counterText: '',
                                      suffixIcon: _checkingCurp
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
                                          : _curpAvailable == true
                                              ? Icon(
                                                  Icons.check_circle_rounded,
                                                  color: context.gpSuccess,
                                                )
                                              : _curpAvailable == false
                                                  ? Icon(
                                                      Icons.cancel_rounded,
                                                      color: context.gpDanger,
                                                    )
                                                  : null,
                                      errorText: _curpAvailable == false
                                          ? 'Esta CURP ya está registrada'
                                          : null,
                                    ),
                                    validator: (v) =>
                                        BackendValidators.validateCurp(
                                      v,
                                      birthDate: _birthDate,
                                      sexo: _sexo,
                                    ),
                                  ),
                                ),
                                FieldChecklist(
                                  visible: curpUpper.isNotEmpty,
                                  items: [
                                    ChecklistRequirement(
                                      label: '${curpUpper.length}/18 caracteres',
                                      met: curpUpper.length == 18,
                                    ),
                                    ChecklistRequirement(
                                      label: 'Formato RENAPO (fecha y entidad válidas)',
                                      met: BackendValidators.validateCurp(curpUpper) == null,
                                    ),
                                    if (_birthDate != null)
                                      ChecklistRequirement(
                                        label: 'Fecha de CURP coincide con fecha de nacimiento',
                                        met: curpUpper.length >= 10 &&
                                            curpUpper.substring(4, 10) ==
                                                BackendValidators.birthDateToYyMmDd(_birthDate),
                                      ),
                                    ChecklistRequirement(
                                      label: 'Sexo en CURP coincide con ${_sexo == 'MASCULINO' ? 'H' : 'M'}',
                                      met: curpUpper.length >= 11 &&
                                          curpUpper[10] ==
                                              (_sexo == 'MASCULINO' ? 'H' : 'M'),
                                    ),
                                    if (_curpAvailable == true)
                                      const ChecklistRequirement(
                                        label: 'CURP disponible',
                                        met: true,
                                      ),
                                    if (_curpAvailable == false)
                                      const ChecklistRequirement(
                                        label: 'CURP ya registrada',
                                        met: false,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Focus(
                                  onFocusChange: (hasFocus) {
                                    if (!hasFocus) _verifyRfcAvailability();
                                  },
                                  child: TextFormField(
                                    controller: _rfcCtrl,
                                    textCapitalization: TextCapitalization.characters,
                                    maxLength: 13,
                                    inputFormatters: [UpperCaseTextInputFormatter()],
                                    decoration: InputDecoration(
                                      labelText: 'RFC *',
                                      hintText: 'Ej. ABCD990101XX1',
                                      counterText: '',
                                      suffixIcon: _checkingRfc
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
                                          : _rfcAvailable == true
                                              ? Icon(
                                                  Icons.check_circle_rounded,
                                                  color: context.gpSuccess,
                                                )
                                              : _rfcAvailable == false
                                                  ? Icon(
                                                      Icons.cancel_rounded,
                                                      color: context.gpDanger,
                                                    )
                                                  : null,
                                      errorText: _rfcAvailable == false
                                          ? 'Este RFC ya está registrado'
                                          : null,
                                    ),
                                    validator: (v) =>
                                        BackendValidators.validateRfc(
                                      v,
                                      birthDate: _birthDate,
                                    ),
                                  ),
                                ),
                                FieldChecklist(
                                  visible: rfcUpper.isNotEmpty,
                                  items: [
                                    ChecklistRequirement(
                                      label: '${rfcUpper.length}/13 caracteres',
                                      met: rfcUpper.length == 12 || rfcUpper.length == 13,
                                    ),
                                    ChecklistRequirement(
                                      label: 'Formato SAT (fecha válida)',
                                      met: BackendValidators.validateRfc(rfcUpper) == null,
                                    ),
                                    if (_birthDate != null && rfcUpper.length == 13)
                                      ChecklistRequirement(
                                        label: 'Fecha de RFC coincide con fecha de nacimiento',
                                        met: rfcUpper.substring(4, 10) ==
                                            BackendValidators.birthDateToYyMmDd(_birthDate),
                                      ),
                                    if (_rfcAvailable == true)
                                      const ChecklistRequirement(
                                        label: 'RFC disponible',
                                        met: true,
                                      ),
                                    if (_rfcAvailable == false)
                                      const ChecklistRequirement(
                                        label: 'RFC ya registrado',
                                        met: false,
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
                            DropdownButtonFormField<String>(
                              initialValue: _ocupacion,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Ocupación *',
                                hintText: 'Selecciona tu ocupación',
                              ),
                              items: BackendValidators.occupationsCatalog
                                  .map(
                                    (oc) => DropdownMenuItem<String>(
                                      value: oc,
                                      child: Text(
                                        oc,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              validator: (v) => v == null || v.isEmpty
                                  ? 'Selecciona una ocupación'
                                  : null,
                              onChanged: (v) =>
                                  setState(() => _ocupacion = v),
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
                      // Section 2: Domicilio con Postalia
                      if (_currentStep == 2)
                      _sectionCard(
                        context,
                        step: '2',
                        title: 'Domicilio (autocompletado por Código Postal)',
                        subtitle:
                            'Ingresa tu código postal de 5 dígitos para cargar estado, municipio, ciudad y colonias.',
                        children: [
                          TextFormField(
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
                            decoration: InputDecoration(
                              labelText: 'Código postal *',
                              hintText: 'Código postal',
                              counterText: '',
                              prefixIcon: const Icon(Icons.location_on_outlined),
                              suffixIcon: _cpLoading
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
                                  : null,
                            ),
                            validator: BackendValidators.validatePostalCode,
                          ),
                          FieldChecklist(
                            visible: cp.isNotEmpty,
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
                              maxLength: 50,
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
                                max: 50,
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
                              maxLength: 50,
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
                                max: 50,
                              ),
                            ),
                            TextFormField(
                              controller: _ciudadCtrl,
                              autocorrect: false,
                              maxLength: 50,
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
                                max: 50,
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
                              maxLength: 50,
                              textCapitalization: TextCapitalization.words,
                              inputFormatters: [
                                TitleCaseTextInputFormatter(allowNumbers: true),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Colonia *',
                                hintText: 'Colonia',
                                counterText: '',
                              ),
                              validator: (v) => BackendValidators.validateRequiredText(
                                v,
                                'La colonia',
                                max: 50,
                              ),
                            ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _localidadCtrl,
                            autocorrect: false,
                            maxLength: 50,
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
                              max: 50,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _calleCtrl,
                            autocorrect: false,
                            maxLength: 50,
                            textCapitalization: TextCapitalization.words,
                            inputFormatters: [
                              TitleCaseTextInputFormatter(allowNumbers: true),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Calle *',
                              hintText: 'Calle',
                              counterText: '',
                            ),
                            validator: (v) => BackendValidators.validateRequiredText(
                              v,
                              'La calle',
                              max: 50,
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
                                    hintText: 'Número exterior',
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
                                    hintText: 'Número interior',
                                    counterText: '',
                                  ),
                                  validator: BackendValidators.validateInteriorNumber,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Section 3: Contacto y credenciales
                      if (_currentStep == 3)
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
                                hintText: 'Correo electrónico',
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
                              hintText: 'Teléfono móvil',
                              counterText: '',
                              prefixIcon: Icon(Icons.phone_android_rounded),
                            ),
                            validator: BackendValidators.validatePhone,
                          ),
                          FieldChecklist(
                            visible: phone.isNotEmpty,
                            items: [
                              ChecklistRequirement(
                                label: '${phone.length}/10 dígitos',
                                met: phone.length == 10,
                              ),
                              ChecklistRequirement(
                                label: 'Sin iniciar en 0',
                                met: phone.isNotEmpty && !phone.startsWith('0'),
                              ),
                              ChecklistRequirement(
                                label: 'Ingresa un teléfono móvil real',
                                met: phone.length == 10 &&
                                    !BackendValidators.isRepeatedDigitsPhone(phone),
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
                            visible: _passwordCtrl.text.isNotEmpty,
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
                            visible: _confirmPasswordCtrl.text.isNotEmpty,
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

                      // Pending fields summary (current step)
                      if (pendingCurrentStep.isNotEmpty) ...[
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
                                    'Paso $_currentStep de 3 · Pendientes (${pendingCurrentStep.length}):',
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
                                pendingCurrentStep.join(' · '),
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

                      Row(
                        children: [
                          if (_currentStep > 1) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: state.isBusy ? null : _previousStep,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 52),
                                ),
                                icon: const Icon(Icons.arrow_back_rounded, size: 19),
                                label: const Text('Anterior'),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            flex: 2,
                            child: _currentStep < 3
                                ? PrimaryActionButton(
                                    key: const Key('register_next_button'),
                                    label: _currentStep == 1
                                        ? 'Siguiente: Domicilio'
                                        : 'Siguiente: Seguridad',
                                    icon: Icons.arrow_forward_rounded,
                                    isLoading: (_currentStep == 1 &&
                                            (_checkingCurp || _checkingRfc)) ||
                                        (_currentStep == 2 && _cpLoading),
                                    onPressed: canAdvanceStep ? _nextStep : null,
                                  )
                                : PrimaryActionButton(
                                    key: const Key('register_submit_button'),
                                    label: 'Crear cuenta bancaria',
                                    icon: Icons.person_add_alt_1_rounded,
                                    isLoading: state.isBusy || _checkingEmail,
                                    onPressed: isFormValid ? _submit : null,
                                  ),
                          ),
                        ],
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

  Widget _buildStepIndicator(BuildContext context) {
    const steps = [
      (step: 1, title: 'Personales'),
      (step: 2, title: 'Domicilio'),
      (step: 3, title: 'Seguridad'),
    ];
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Builder(
              builder: (ctx) {
                final item = steps[i];
                final isActive = _currentStep == item.step;
                final isCompleted = _currentStep > item.step &&
                    _pendingFieldsForStep(item.step).isEmpty;
                final canTap = item.step < _currentStep ||
                    _canNavigateToStep(item.step);
                final bgColor = isActive
                    ? ctx.gpPrimarySoft
                    : ctx.gpCard;
                final borderColor = isActive
                    ? ctx.gpPrimarySolid
                    : (isCompleted ? ctx.gpSuccess : ctx.gpBorder);
                final badgeColor = isActive
                    ? ctx.gpPrimarySolid
                    : (isCompleted ? ctx.gpSuccess : ctx.gpBorder);

                return InkWell(
                  onTap: canTap ? () => _goToStep(item.step) : null,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: borderColor,
                        width: isActive ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: badgeColor,
                            shape: BoxShape.circle,
                          ),
                          child: isCompleted
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : Text(
                                  '${item.step}',
                                  style: TextStyle(
                                    color: isActive
                                        ? Colors.white
                                        : ctx.gpTextPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                isActive ? FontWeight.w800 : FontWeight.w600,
                            color: isActive
                                ? ctx.gpPrimary
                                : ctx.gpTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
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
