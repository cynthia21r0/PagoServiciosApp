import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/services/postal_code_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities/auth_entities.dart';
import '../cubit/auth_cubit.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const String _manualColoniaSentinel = '__MANUAL_COLONIA__';

  final _formKey = GlobalKey<FormState>();
  final _postalService = PostalCodeService();

  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _paternoCtrl = TextEditingController();
  final _maternoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();
  final _municipioCtrl = TextEditingController();
  final _ciudadCtrl = TextEditingController();
  final _localidadCtrl = TextEditingController();
  final _coloniaCtrl = TextEditingController();
  final _calleCtrl = TextEditingController();
  final _numExtCtrl = TextEditingController();
  final _numIntCtrl = TextEditingController();

  UserProfile? _profile;
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  String? _loadError;
  String? _error;
  String? _success;

  String _estadoCivil = 'SOLTERO';
  String _ocupacion = 'Empleado';
  double _ingresoMensual = 15000.0;
  String _estado = 'CIUDAD_DE_MEXICO';

  bool _cpLoading = false;
  String? _cpStatus;
  List<String> _colonias = const [];
  bool _manualColonia = true;
  String? _selectedColoniaOption;
  String _lastLookedUpCp = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  @override
  void dispose() {
    for (final c in [
      _nombreCtrl,
      _segundoNombreCtrl,
      _paternoCtrl,
      _maternoCtrl,
      _telefonoCtrl,
      _cpCtrl,
      _municipioCtrl,
      _ciudadCtrl,
      _localidadCtrl,
      _coloniaCtrl,
      _calleCtrl,
      _numExtCtrl,
      _numIntCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    if (!_dirty && mounted) {
      setState(() {
        _dirty = true;
        _success = null;
      });
    }
  }

  Future<void> _loadProfile({bool showToast = false}) async {
    setState(() {
      _loading = true;
      _loadError = null;
      _error = null;
      _success = null;
    });
    try {
      final data = await context.read<AuthCubit>().getProfile();
      if (!mounted) return;
      _applyProfile(data);
      if (showToast) {
        AppAlerts.toast(
          context,
          message: 'Perfil actualizado desde el servidor',
          kind: AlertKind.success,
        );
      }
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'No se pudo cargar tu perfil.';
        _loading = false;
      });
    }
  }

  void _applyProfile(UserProfile p) {
    _nombreCtrl.text = p.nombre;
    _segundoNombreCtrl.text = p.segundoNombre;
    _paternoCtrl.text = p.apellidoPaterno;
    _maternoCtrl.text = p.apellidoMaterno;
    _telefonoCtrl.text = p.telefono;
    _cpCtrl.text = p.codigoPostal;
    _municipioCtrl.text = p.municipio;
    _ciudadCtrl.text = p.ciudad;
    _localidadCtrl.text = p.localidad;
    _coloniaCtrl.text = p.colonia;
    _calleCtrl.text = p.calle;
    _numExtCtrl.text = p.numeroExterior;
    _numIntCtrl.text = p.numeroInterior;

    setState(() {
      _profile = p;
      _estadoCivil = p.estadoCivil.isNotEmpty ? p.estadoCivil : 'SOLTERO';
      _ocupacion = p.ocupacion.isNotEmpty ? p.ocupacion : 'Empleado';
      final matchedRange = BackendValidators.monthlyIncomeRanges
          .where((r) => (r.value - p.ingresoMensual).abs() < 0.01)
          .toList();
      _ingresoMensual = matchedRange.isNotEmpty
          ? matchedRange.first.value
          : (p.ingresoMensual > 0 ? p.ingresoMensual : 15000.0);
      _estado = p.estado.isNotEmpty ? p.estado : 'CIUDAD_DE_MEXICO';
      _colonias = const [];
      _manualColonia = true;
      _selectedColoniaOption = null;
      _cpStatus = null;
      _lastLookedUpCp = p.codigoPostal.trim();
      _dirty = false;
      _loading = false;
    });
  }

  List<String> get _occupationItems {
    final list = List<String>.from(BackendValidators.occupationsCatalog);
    if (_ocupacion.trim().isNotEmpty && !list.contains(_ocupacion.trim())) {
      list.insert(0, _ocupacion.trim());
    }
    return list;
  }

  List<MonthlyIncomeRange> get _incomeItems {
    final list = List<MonthlyIncomeRange>.from(
      BackendValidators.monthlyIncomeRanges,
    );
    if (_ingresoMensual > 0 &&
        !list.any((r) => (r.value - _ingresoMensual).abs() < 0.01)) {
      list.insert(
        0,
        MonthlyIncomeRange(
          value: _ingresoMensual,
          label: 'Actual (${Formatters.currency(_ingresoMensual)})',
        ),
      );
    }
    return list;
  }

  Future<void> _lookupCp(String cp) async {
    setState(() {
      _cpLoading = true;
      _cpStatus = null;
    });
    try {
      final result = await _postalService.lookup(cp);
      if (!mounted) return;
      _lastLookedUpCp = cp;
      final cols = result.colonias
          .map((c) => BackendValidators.toTitleCase(c))
          .map((c) => c.length > 50 ? c.substring(0, 50) : c)
          .toList();
      final muni = BackendValidators.toTitleCase(result.municipio);
      final city = BackendValidators.toTitleCase(result.ciudad);
      final loc = BackendValidators.toTitleCase(result.localidad);

      _municipioCtrl.text = muni.length > 50 ? muni.substring(0, 50) : muni;
      if (city.isNotEmpty) {
        _ciudadCtrl.text = city.length > 50 ? city.substring(0, 50) : city;
      }
      if (loc.isNotEmpty) {
        _localidadCtrl.text = loc.length > 50 ? loc.substring(0, 50) : loc;
      }
      setState(() {
        _estado = result.estadoEnum;
        _colonias = cols;
        if (cols.isNotEmpty) {
          _manualColonia = false;
          _selectedColoniaOption = cols.first;
          _coloniaCtrl.text = cols.first;
        } else {
          _manualColonia = true;
        }
        _cpStatus = 'CP encontrado (${cols.length} colonias)';
        _dirty = true;
      });
    } on PostalCodeException catch (e) {
      if (!mounted) return;
      setState(() {
        _cpStatus = e.message;
        _colonias = const [];
        _manualColonia = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cpStatus = 'No se pudo consultar el código postal.');
    } finally {
      if (mounted) setState(() => _cpLoading = false);
    }
  }

  Future<void> _saveChanges() async {
    if (!(_formKey.currentState?.validate() ?? false) || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
      _success = null;
    });

    try {
      final params = UpdateProfileParams(
        nombre: BackendValidators.toTitleCase(_nombreCtrl.text),
        segundoNombre: _segundoNombreCtrl.text.trim().isEmpty
            ? null
            : BackendValidators.toTitleCase(_segundoNombreCtrl.text),
        apellidoPaterno: BackendValidators.toTitleCase(_paternoCtrl.text),
        apellidoMaterno: BackendValidators.toTitleCase(_maternoCtrl.text),
        telefono: _telefonoCtrl.text.trim(),
        estadoCivil: _estadoCivil,
        ocupacion: _ocupacion,
        ingresoMensual: _ingresoMensual,
        calle: BackendValidators.toTitleCase(_calleCtrl.text),
        numeroExterior: _numExtCtrl.text.trim(),
        numeroInterior:
            _numIntCtrl.text.trim().isEmpty ? null : _numIntCtrl.text.trim(),
        colonia: BackendValidators.toTitleCase(_coloniaCtrl.text),
        localidad: _localidadCtrl.text.trim().isEmpty
            ? null
            : BackendValidators.toTitleCase(_localidadCtrl.text),
        municipio: BackendValidators.toTitleCase(_municipioCtrl.text),
        ciudad: _ciudadCtrl.text.trim().isEmpty
            ? null
            : BackendValidators.toTitleCase(_ciudadCtrl.text),
        estado: _estado,
        pais: 'México',
        codigoPostal: int.parse(_cpCtrl.text.trim()),
      );

      final updated = await context.read<AuthCubit>().updateProfile(params);
      if (!mounted) return;
      _applyProfile(updated);
      final msg = updated.mensaje ?? 'Perfil actualizado exitosamente.';
      setState(() => _success = msg);
      AppAlerts.toast(context, message: msg, kind: AlertKind.success);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      await AppAlerts.error(
        context,
        title: 'Error al actualizar perfil',
        message: e.message,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No fue posible actualizar tu perfil.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null && _profile == null) {
      return EmptyStateView(
        icon: Icons.person_off_outlined,
        title: 'No se pudo cargar tu perfil',
        subtitle: _loadError!,
        actionLabel: 'Reintentar',
        onAction: _loadProfile,
      );
    }

    final profile = _profile!;

    return RefreshIndicator(
      color: context.gpPrimary,
      onRefresh: () => _loadProfile(showToast: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        child: ResponsiveBox(
          maxWidth: 1080,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 820;
              final identityCard = _buildIdentityCard(context, profile);
              final formCard = _buildEditFormCard(context);

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: identityCard),
                    const SizedBox(width: 20),
                    Expanded(flex: 8, child: formCard),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  identityCard,
                  const SizedBox(height: 18),
                  formCard,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildIdentityCard(BuildContext context, UserProfile p) {
    final sexoLabel = p.sexo == 'FEMENINO'
        ? 'Femenino'
        : (p.sexo == 'MASCULINO' ? 'Masculino' : p.sexo);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: context.gpPrimarySoft,
                  child: Text(
                    p.initials,
                    style: TextStyle(
                      color: context.gpPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.fullName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: context.gpTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.correo,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.gpTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'DATOS VERIFICADOS (SOLO LECTURA)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: context.gpTextSecondary,
              ),
            ),
            const SizedBox(height: 8),
            _readOnlyRow(context, 'CURP', p.curp.isEmpty ? '—' : p.curp),
            Divider(color: context.gpBorder, height: 14),
            _readOnlyRow(context, 'RFC', p.rfc.isEmpty ? '—' : p.rfc),
            Divider(color: context.gpBorder, height: 14),
            _readOnlyRow(
              context,
              'Fecha de nacimiento',
              p.fechaNacimiento.isEmpty ? '—' : p.fechaNacimiento,
            ),
            Divider(color: context.gpBorder, height: 14),
            _readOnlyRow(context, 'Sexo', sexoLabel),
            const SizedBox(height: 12),
            Text(
              'Por seguridad bancaria, el correo, CURP, RFC, fecha de nacimiento y sexo no pueden modificarse aquí.',
              style: TextStyle(
                fontSize: 12,
                color: context.gpTextSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _readOnlyRow(BuildContext context, String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13.5, color: context.gpTextSecondary),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: context.gpTextPrimary,
              ),
            ),
          ),
        ],
      );

  Widget _buildEditFormCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Editar perfil y domicilio',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: context.gpTextPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Actualiza tus datos personales, contacto o dirección registrada.',
                style: TextStyle(fontSize: 13.5, color: context.gpTextSecondary),
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                FeedbackBanner(message: _error!),
                const SizedBox(height: 14),
              ],
              if (_success != null) ...[
                FeedbackBanner(message: _success!, isError: false),
                const SizedBox(height: 14),
              ],
              Text(
                'DATOS PERSONALES Y CONTACTO',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: context.gpPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nombreCtrl,
                maxLength: 30,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  TitleCaseTextInputFormatter(allowNumbers: false),
                ],
                decoration: const InputDecoration(
                  labelText: 'Primer nombre *',
                  counterText: '',
                ),
                validator: (v) => BackendValidators.validateLettersOnlyText(
                  v,
                  'El primer nombre',
                  max: 30,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _segundoNombreCtrl,
                maxLength: 30,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  TitleCaseTextInputFormatter(allowNumbers: false),
                ],
                decoration: const InputDecoration(
                  labelText: 'Segundo nombre (opcional)',
                  counterText: '',
                ),
                validator: (v) => BackendValidators.validateLettersOnlyText(
                  v,
                  'El segundo nombre',
                  required: false,
                  max: 30,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _paternoCtrl,
                maxLength: 30,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  TitleCaseTextInputFormatter(allowNumbers: false),
                ],
                decoration: const InputDecoration(
                  labelText: 'Apellido paterno *',
                  counterText: '',
                ),
                validator: (v) => BackendValidators.validateLettersOnlyText(
                  v,
                  'El apellido paterno',
                  max: 30,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _maternoCtrl,
                maxLength: 30,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  TitleCaseTextInputFormatter(allowNumbers: false),
                ],
                decoration: const InputDecoration(
                  labelText: 'Apellido materno *',
                  counterText: '',
                ),
                validator: (v) => BackendValidators.validateLettersOnlyText(
                  v,
                  'El apellido materno',
                  max: 30,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telefonoCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: const InputDecoration(
                  labelText: 'Teléfono móvil (10 dígitos) *',
                  counterText: '',
                ),
                validator: BackendValidators.validatePhone,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('ec_$_estadoCivil'),
                initialValue: _estadoCivil,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Estado civil *'),
                items: const [
                  DropdownMenuItem(value: 'SOLTERO', child: Text('Soltero(a)')),
                  DropdownMenuItem(value: 'CASADO', child: Text('Casado(a)')),
                  DropdownMenuItem(
                    value: 'DIVORCIADO',
                    child: Text('Divorciado(a)'),
                  ),
                  DropdownMenuItem(value: 'VIUDO', child: Text('Viudo(a)')),
                  DropdownMenuItem(
                    value: 'UNION_LIBRE',
                    child: Text('Unión libre'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _estadoCivil = v);
                    _markDirty();
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('oc_$_ocupacion'),
                initialValue: _ocupacion,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Ocupación *'),
                items: _occupationItems
                    .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _ocupacion = v);
                    _markDirty();
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<double>(
                key: ValueKey('inc_$_ingresoMensual'),
                initialValue: _ingresoMensual,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Ingreso mensual (MXN) *',
                ),
                items: _incomeItems
                    .map(
                      (r) => DropdownMenuItem(
                        value: r.value,
                        child: Text(r.label),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _ingresoMensual = v);
                    _markDirty();
                  }
                },
              ),
              const SizedBox(height: 20),
              Divider(color: context.gpBorder),
              const SizedBox(height: 14),
              Text(
                'DOMICILIO',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: context.gpPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 5,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                onChanged: (v) {
                  _markDirty();
                  final clean = v.trim();
                  if (clean.length == 5 && clean != _lastLookedUpCp) {
                    _lookupCp(clean);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Código postal (5 dígitos) *',
                  counterText: '',
                  helperText: _cpLoading ? 'Buscando código postal...' : _cpStatus,
                ),
                validator: BackendValidators.validatePostalCode,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('est_$_estado'),
                initialValue: _estado,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Estado *'),
                items: PostalCodeService.estadosMexico
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _estado = v);
                    _markDirty();
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _municipioCtrl,
                maxLength: 50,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  TitleCaseTextInputFormatter(allowNumbers: false),
                ],
                decoration: const InputDecoration(
                  labelText: 'Municipio / Alcaldía *',
                  counterText: '',
                ),
                validator: (v) => BackendValidators.validateRequiredText(
                  v,
                  'El municipio',
                  max: 50,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ciudadCtrl,
                maxLength: 50,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  TitleCaseTextInputFormatter(allowNumbers: false),
                ],
                decoration: const InputDecoration(
                  labelText: 'Ciudad (opcional)',
                  counterText: '',
                ),
                validator: (v) => BackendValidators.validateOptionalText(
                  v,
                  'La ciudad',
                  max: 50,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _localidadCtrl,
                maxLength: 50,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  TitleCaseTextInputFormatter(allowNumbers: false),
                ],
                decoration: const InputDecoration(
                  labelText: 'Localidad (opcional)',
                  counterText: '',
                ),
                validator: (v) => BackendValidators.validateOptionalText(
                  v,
                  'La localidad',
                  max: 50,
                ),
              ),
              const SizedBox(height: 12),
              if (_colonias.isNotEmpty && !_manualColonia)
                DropdownButtonFormField<String>(
                  key: ValueKey('col_${_colonias.length}_$_selectedColoniaOption'),
                  initialValue: _selectedColoniaOption,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Colonia *'),
                  items: [
                    ..._colonias.map(
                      (c) => DropdownMenuItem(value: c, child: Text(c)),
                    ),
                    const DropdownMenuItem(
                      value: _manualColoniaSentinel,
                      child: Text('Otra colonia (escribir manualmente)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v == _manualColoniaSentinel) {
                      setState(() {
                        _manualColonia = true;
                        _selectedColoniaOption = null;
                        _coloniaCtrl.clear();
                      });
                    } else if (v != null) {
                      setState(() {
                        _selectedColoniaOption = v;
                        _coloniaCtrl.text = v;
                      });
                    }
                    _markDirty();
                  },
                )
              else
                TextFormField(
                  controller: _coloniaCtrl,
                  maxLength: 50,
                  onChanged: (_) => _markDirty(),
                  inputFormatters: [
                    TitleCaseTextInputFormatter(allowNumbers: true),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Colonia *',
                    counterText: '',
                  ),
                  validator: (v) => BackendValidators.validateAddressText(
                    v,
                    'La colonia',
                    max: 50,
                  ),
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _calleCtrl,
                maxLength: 50,
                onChanged: (_) => _markDirty(),
                inputFormatters: [
                  TitleCaseTextInputFormatter(allowNumbers: true),
                ],
                decoration: const InputDecoration(
                  labelText: 'Calle *',
                  counterText: '',
                ),
                validator: (v) => BackendValidators.validateAddressText(
                  v,
                  'La calle',
                  max: 50,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _numExtCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 10,
                      onChanged: (_) => _markDirty(),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Núm. exterior *',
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
                      onChanged: (_) => _markDirty(),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Núm. interior (opc.)',
                        counterText: '',
                      ),
                      validator: BackendValidators.validateInteriorNumber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: (_saving || !_dirty || _profile == null)
                          ? null
                          : () {
                              _applyProfile(_profile!);
                              AppAlerts.toast(
                                context,
                                message: 'Cambios descartados',
                                kind: AlertKind.info,
                              );
                            },
                      child: const Text('Descartar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: PrimaryActionButton(
                      label: 'Guardar cambios',
                      icon: Icons.check_rounded,
                      isLoading: _saving,
                      onPressed: _dirty ? _saveChanges : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
