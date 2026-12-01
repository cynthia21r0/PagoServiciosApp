import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../accounts/data/account_repository.dart';
import '../../../accounts/presentation/cubit/account_cubit.dart';
import '../../../catalog/domain/entities/catalog_product.dart';
import '../../../history/presentation/cubit/history_cubit.dart';
import '../../domain/entities/purchase_entities.dart';
import '../cubit/purchase_cubit.dart';

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({super.key, required this.product});

  final CatalogProduct product;

  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _targetCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  bool _obscurePin = true;
  bool _isOpeningTicket = false;
  TransactionTicket? _lastRejectedTicket;

  @override
  void initState() {
    super.initState();
    context.read<PurchaseCubit>().startNewIntent();
    if (!widget.product.isOpenAmount && widget.product.fixedPrice != null) {
      _amountCtrl.text = widget.product.fixedPrice!.toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    _amountCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  double get _effectiveAmount {
    if (widget.product.isOpenAmount) {
      return double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    }
    return widget.product.fixedPrice ?? 0.0;
  }

  Future<void> _confirmAndSubmit(BankAccount? account) async {
    if (account == null) {
      await AppAlerts.error(
        context,
        title: 'Cuenta no disponible',
        message: 'No hay una cuenta activa disponible para realizar el pago.',
      );
      return;
    }
    final trimmedTarget = _targetCtrl.text.trim();
    final trimmedAmount = _amountCtrl.text.trim();
    final trimmedPin = _pinCtrl.text.trim();
    if (_targetCtrl.text != trimmedTarget) _targetCtrl.text = trimmedTarget;
    if (_amountCtrl.text != trimmedAmount) _amountCtrl.text = trimmedAmount;
    if (_pinCtrl.text != trimmedPin) _pinCtrl.text = trimmedPin;

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final monto = widget.product.isOpenAmount
        ? double.parse(_amountCtrl.text.trim())
        : widget.product.fixedPrice;

    if (monto != null && monto > account.saldo) {
      await AppAlerts.warning(
        context,
        title: 'Saldo insuficiente',
        message:
            'Tu saldo disponible es ${Formatters.currency(account.saldo)} y el importe a pagar es ${Formatters.currency(monto)}.',
      );
      return;
    }

    final confirmed = await AppAlerts.confirm(
      context,
      title: 'Confirmar compra',
      confirmLabel: 'Confirmar pago',
      cancelLabel: 'Cancelar',
      kind: AlertKind.info,
      content: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.gpPrimarySoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.gpBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _confirmRow(context, 'Producto', widget.product.nombreProducto),
            _confirmRow(context, 'Destino', _targetCtrl.text.trim()),
            _confirmRow(
              context,
              'Importe',
              monto != null ? Formatters.currency(monto) : 'Según catálogo',
              highlight: true,
            ),
            _confirmRow(context, 'Cuenta cargo', account.numeroCuenta),
          ],
        ),
      ),
    );

    if (!confirmed || !mounted) return;

    await context.read<PurchaseCubit>().submitPurchase(
          numeroCuenta: account.numeroCuenta,
          idProducto: widget.product.idProducto,
          idServicio: widget.product.idServicio,
          telefonoOreferencia: _targetCtrl.text.trim(),
          monto: widget.product.isOpenAmount ? monto : null,
          passwordOPin: _pinCtrl.text.trim(),
        );
  }

  Widget _confirmRow(
    BuildContext context,
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13.5, color: context.gpTextSecondary),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: highlight ? 15.5 : 14,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.w700,
                color: highlight ? context.gpPrimary : context.gpTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openTicket(int folio) async {
    if (_isOpeningTicket) return;
    _isOpeningTicket = true;
    try {
      final ticket = await context.read<PurchaseCubit>().loadTicket(folio);
      if (ticket == null || !mounted) return;
      await showTicketModal(context, ticket);
    } finally {
      _isOpeningTicket = false;
    }
  }

  Future<void> _openRejectedTicket(
    PurchaseState state,
    BankAccount? account,
  ) async {
    if (_isOpeningTicket) return;
    _isOpeningTicket = true;
    try {
      final historyCubit = context.read<HistoryCubit>();
      final purchaseCubit = context.read<PurchaseCubit>();
      final amount = _effectiveAmount;
      final refValue = _targetCtrl.text.trim();

      if (account != null && state.providerCode != null) {
        await historyCubit.loadInitial(account.numeroCuenta);
        final now = DateTime.now();
        for (final item in historyCubit.state.items) {
          if (item.localOnly || item.folioTransaccion <= 0 || !item.isRejected) {
            continue;
          }
          final sameProduct = item.producto.trim().toLowerCase() ==
              widget.product.nombreProducto.trim().toLowerCase();
          final sameAmount = (item.monto - amount).abs() < 0.01;
          final withinWindow = item.fecha == null ||
              now.difference(item.fecha!).inSeconds.abs() <= 120;
          if (sameProduct && sameAmount && withinWindow) {
            final official =
                await purchaseCubit.loadTicket(item.folioTransaccion);
            if (!mounted) return;
            if (official != null) {
              setState(() => _lastRejectedTicket = official);
              await showTicketModal(context, official);
              return;
            }
            break;
          }
        }
      } else if (account != null) {
        historyCubit.loadInitial(account.numeroCuenta);
      }

      final fallback = TransactionTicket(
        titulo: 'Ticket de Operación Rechazada',
        folio: 0,
        upc: '',
        servicio: widget.product.servicio.isNotEmpty
            ? widget.product.servicio
            : 'GestoPago',
        producto: widget.product.nombreProducto,
        urlLogo: widget.product.urlLogo.isNotEmpty
            ? widget.product.urlLogo
            : widget.product.resolveLogoUrl(AppConfig.apiBaseUrl),
        referenciaOTelefono:
            refValue.isNotEmpty ? refValue : widget.product.idProducto,
        monto: amount,
        saldoDisponible: account?.saldo,
        numeroCuenta: account?.numeroCuenta ?? '',
        fechaOperacion: DateTime.now(),
        estatus: 'OPERACIÓN RECHAZADA',
        mensaje: state.message ?? 'No fue posible aplicar la compra.',
        codigoRespuesta: state.providerCode,
        leyenda: widget.product.legend.isNotEmpty
            ? widget.product.legend
            : 'La operación fue rechazada. No se aplicó ningún cargo a su cuenta.',
        emisor: 'GestoPago',
      );
      if (!mounted) return;
      setState(() => _lastRejectedTicket = fallback);
      await showTicketModal(context, fallback);
    } finally {
      _isOpeningTicket = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountState = context.watch<AccountCubit>().state;
    final account = accountState.selectedAccount;
    final isPhoneOnly =
        !widget.product.isReferencePayment && !widget.product.isOpenAmount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Procesar compra'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ThemeToggleButton(),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocConsumer<PurchaseCubit, PurchaseState>(
          listenWhen: (prev, curr) =>
              prev.outcomeType != curr.outcomeType && curr.outcomeType != null,
          listener: (context, state) {
            final outcome = state.outcomeType;
            if (outcome == TransactionOutcomeType.success) {
              context.read<AccountCubit>().loadAccounts(force: true);
              if (account != null) {
                context.read<HistoryCubit>().loadInitial(account.numeroCuenta);
              }
              AppAlerts.toast(
                context,
                message: state.message ?? 'Compra aplicada exitosamente.',
                kind: AlertKind.success,
              );
            } else if (outcome == TransactionOutcomeType.rejected) {
              context.read<HistoryCubit>().recordRejectedAttempt(
                    upc: widget.product.idProducto,
                    producto: widget.product.nombreProducto,
                    monto: _effectiveAmount,
                    motivoRechazo:
                        state.message ?? 'La operación fue rechazada.',
                    codigoProveedor: state.providerCode,
                    referencia: _targetCtrl.text.trim(),
                  );
              context.read<AccountCubit>().loadAccounts(force: true);
              _openRejectedTicket(state, account);
            } else if (outcome == TransactionOutcomeType.pending) {
              if (account != null) {
                context.read<HistoryCubit>().loadInitial(account.numeroCuenta);
              }
              AppAlerts.warning(
                context,
                title: 'Operación pendiente',
                message: state.message ??
                    'La operación quedó pendiente de conciliación.',
              );
            } else if (outcome == TransactionOutcomeType.timeout) {
              AppAlerts.warning(
                context,
                title: 'Tiempo de espera agotado',
                message: state.message ??
                    'Usa "Verificar estado real" con la misma clave de idempotencia para evitar cargos duplicados.',
              );
            } else if (outcome == TransactionOutcomeType.communicationError) {
              AppAlerts.error(
                context,
                title: 'Error de comunicación',
                message: state.message ??
                    'No fue posible conectar con el proveedor (sin cargo aplicado).',
              );
            }
          },
          builder: (context, state) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ResponsiveBox(
                maxWidth: 580,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 56,
                                height: 56,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: context.gpPrimarySoft,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: context.gpBorder),
                                ),
                                child: Image.network(
                                  widget.product
                                      .resolveLogoUrl(AppConfig.apiBaseUrl),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => Icon(
                                    Icons.receipt_long_rounded,
                                    color: context.gpPrimary,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.product.nombreProducto,
                                    style: TextStyle(
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                      color: context.gpTextPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    widget.product.category,
                                    style: TextStyle(
                                      color: context.gpPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (widget.product.legend.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      widget.product.legend,
                                      style: TextStyle(
                                        color: context.gpTextSecondary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (state.outcomeType != null) ...[
                      _OutcomeCard(
                        state: state,
                        onVerifyStatus: () =>
                            context.read<PurchaseCubit>().verifyRealStatus(),
                        onViewTicket: state.response != null
                            ? () => _openTicket(state.response!.folioTransaccion)
                            : (_lastRejectedTicket != null &&
                                    state.outcomeType ==
                                        TransactionOutcomeType.rejected
                                ? () => showTicketModal(
                                      context,
                                      _lastRejectedTicket!,
                                    )
                                : null),
                        onNewPurchase: () {
                          _pinCtrl.clear();
                          setState(() => _lastRejectedTicket = null);
                          context.read<PurchaseCubit>().startNewIntent();
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (state.outcomeType != TransactionOutcomeType.success)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            autovalidateMode: AutovalidateMode.onUserInteraction,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (account != null)
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: context.gpPrimarySoft,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: context.gpBorder),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Cuenta: ${account.numeroCuenta}',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: context.gpTextPrimary,
                                          ),
                                        ),
                                        Text(
                                          Formatters.currency(account.saldo),
                                          style: TextStyle(
                                            color: context.gpPrimary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  key: const Key('purchase_target_field'),
                                  controller: _targetCtrl,
                                  enabled: !state.isSubmitting,
                                  keyboardType: isPhoneOnly
                                      ? TextInputType.phone
                                      : TextInputType.text,
                                  maxLength: isPhoneOnly ? 10 : 30,
                                  inputFormatters: isPhoneOnly
                                      ? [FilteringTextInputFormatter.digitsOnly]
                                      : [
                                          FilteringTextInputFormatter.allow(
                                            RegExp(r'[A-Za-z0-9]'),
                                          ),
                                        ],
                                  decoration: InputDecoration(
                                    labelText: '${widget.product.targetFieldLabel} *',
                                    counterText: '',
                                    prefixIcon: Icon(
                                      isPhoneOnly
                                          ? Icons.phone_android_rounded
                                          : Icons.tag_rounded,
                                    ),
                                  ),
                                  validator: (v) => BackendValidators
                                      .validateTargetReferenceOrPhone(
                                    value: v,
                                    isReferencePayment:
                                        widget.product.isReferencePayment,
                                    isOpenAmount: widget.product.isOpenAmount,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  key: const Key('purchase_amount_field'),
                                  controller: _amountCtrl,
                                  enabled: widget.product.isOpenAmount &&
                                      !state.isSubmitting,
                                  maxLength: 10,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    DecimalAmountInputFormatter(),
                                  ],
                                  decoration: InputDecoration(
                                    labelText: widget.product.isOpenAmount
                                        ? 'Monto a pagar (MXN) *'
                                        : 'Precio fijo del producto (MXN)',
                                    counterText: '',
                                    prefixIcon:
                                        const Icon(Icons.attach_money_rounded),
                                  ),
                                  validator: widget.product.isOpenAmount
                                      ? BackendValidators.validateOpenAmount
                                      : null,
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  key: const Key('purchase_pin_field'),
                                  controller: _pinCtrl,
                                  enabled: !state.isSubmitting,
                                  obscureText: _obscurePin,
                                  keyboardType: TextInputType.number,
                                  maxLength: 4,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration: InputDecoration(
                                    labelText: 'NIP transaccional (4 dígitos) *',
                                    hintText: '••••',
                                    counterText: '',
                                    prefixIcon:
                                        const Icon(Icons.lock_outline_rounded),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePin ? 'Mostrar' : 'Ocultar',
                                      icon: Icon(
                                        _obscurePin
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                      onPressed: () => setState(
                                        () => _obscurePin = !_obscurePin,
                                      ),
                                    ),
                                  ),
                                  validator: BackendValidators
                                      .validateAuthorizationPinOrPassword,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Clave de idempotencia: ${state.idempotencyKey}',
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11.5,
                                    color: context.gpTextSecondary,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                PrimaryActionButton(
                                  key: const Key('purchase_submit_button'),
                                  label: state.outcomeType ==
                                          TransactionOutcomeType.timeout
                                      ? 'Usa "Verificar estado real" arriba'
                                      : 'Pagar ahora',
                                  icon: Icons.payments_outlined,
                                  isLoading: state.isSubmitting,
                                  onPressed: (state.isSubmitting ||
                                          state.outcomeType ==
                                              TransactionOutcomeType.timeout ||
                                          state.outcomeType ==
                                              TransactionOutcomeType.pending)
                                      ? null
                                      : () => _confirmAndSubmit(account),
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

class _OutcomeCard extends StatelessWidget {
  const _OutcomeCard({
    required this.state,
    required this.onVerifyStatus,
    this.onViewTicket,
    required this.onNewPurchase,
  });

  final PurchaseState state;
  final VoidCallback onVerifyStatus;
  final VoidCallback? onViewTicket;
  final VoidCallback onNewPurchase;

  @override
  Widget build(BuildContext context) {
    final type = state.outcomeType!;
    final (title, color, icon) = switch (type) {
      TransactionOutcomeType.success => (
          'Compra exitosa',
          context.gpSuccess,
          Icons.check_circle_rounded,
        ),
      TransactionOutcomeType.pending => (
          'Compra pendiente de conciliación',
          context.gpWarning,
          Icons.hourglass_top_rounded,
        ),
      TransactionOutcomeType.rejected => (
          'Compra rechazada',
          context.gpDanger,
          Icons.cancel_rounded,
        ),
      TransactionOutcomeType.communicationError => (
          'Error de comunicación (sin cargo)',
          context.gpDanger,
          Icons.wifi_off_rounded,
        ),
      TransactionOutcomeType.timeout => (
          'Tiempo de espera agotado',
          context.gpWarning,
          Icons.timer_off_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: context.isDarkMode ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (state.message != null) ...[
            const SizedBox(height: 8),
            Text(
              state.message!,
              style: TextStyle(
                fontSize: 14.5,
                color: context.gpTextPrimary,
                height: 1.4,
              ),
            ),
          ],
          if (state.providerCode != null) ...[
            const SizedBox(height: 6),
            Text(
              'Código de proveedor: ${state.providerCode}',
              style: TextStyle(color: context.gpTextSecondary, fontSize: 13.5),
            ),
          ],
          if (state.response != null) ...[
            const SizedBox(height: 10),
            Text(
              'Folio: #${state.response!.folioTransaccion}',
              style: TextStyle(color: context.gpTextPrimary, fontSize: 14),
            ),
            Text(
              'UPC: ${state.response!.upc}',
              style: TextStyle(color: context.gpTextPrimary, fontSize: 14),
            ),
            if (state.response!.numAutorizacion != null)
              Text(
                'Autorización: ${state.response!.numAutorizacion}',
                style: TextStyle(color: context.gpTextPrimary, fontSize: 14),
              ),
            if (state.response!.nuevoSaldo != null)
              Text(
                'Nuevo saldo: ${Formatters.currency(state.response!.nuevoSaldo!)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: context.gpTextPrimary,
                  fontSize: 15,
                ),
              ),
          ],
          const SizedBox(height: 14),
          if (state.canVerifyStatus)
            PrimaryActionButton(
              label: 'Verificar estado real (misma clave)',
              icon: Icons.refresh_rounded,
              backgroundColor: AppTheme.warning,
              isLoading: state.isSubmitting,
              onPressed: onVerifyStatus,
            ),
          if (type == TransactionOutcomeType.success && onViewTicket != null) ...[
            PrimaryActionButton(
              label: 'Ver comprobante oficial',
              icon: Icons.receipt_long_rounded,
              isLoading: state.isLoadingTicket,
              onPressed: onViewTicket,
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onNewPurchase,
              child: const Text('Realizar otra compra'),
            ),
          ],
          if (type == TransactionOutcomeType.rejected && onViewTicket != null)
            OutlinedButton.icon(
              onPressed: onViewTicket,
              icon: const Icon(Icons.receipt_long_rounded, size: 18),
              label: const Text('Ver ticket de rechazo'),
            ),
        ],
      ),
    );
  }
}

Future<void> showTicketModal(
  BuildContext context,
  TransactionTicket ticket, {
  String? rejectionReason,
}) {
  final normalized = ticket.estatus.trim().toUpperCase();
  final isSuccess =
      normalized.contains('EXITOS') || normalized.contains('APROBAD');
  final isRejected = normalized.contains('RECHAZ') ||
      normalized.contains('FALLID') ||
      normalized.contains('ERROR') ||
      normalized.contains('CANCEL');
  final logoUrl = ticket.resolvedLogoUrl(AppConfig.apiBaseUrl);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.gpCard,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      side: BorderSide(color: context.gpBorder),
    ),
    builder: (ctx) {
      final statusColor = isSuccess
          ? ctx.gpSuccess
          : (isRejected ? ctx.gpDanger : ctx.gpWarning);

      return Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const BrandLogo(size: 36, borderRadius: 9),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ticket.titulo,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: ctx.gpTextPrimary,
                          ),
                        ),
                        Text(
                          ticket.emisor,
                          style: TextStyle(
                            fontSize: 13,
                            color: ctx.gpTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: Icon(Icons.close_rounded, color: ctx.gpTextSecondary),
                  ),
                ],
              ),
              if (logoUrl != null) ...[
                const SizedBox(height: 12),
                Center(
                  child: Image.network(
                    logoUrl,
                    width: 68,
                    height: 68,
                    fit: BoxFit.contain,
                    frameBuilder: (context, child, frame, wasSync) {
                      if (frame == null && !wasSync) {
                        return const SizedBox(width: 68, height: 68);
                      }
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: ctx.gpBorder),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: child,
                      );
                    },
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isSuccess
                          ? Icons.check_circle_rounded
                          : (isRejected
                              ? Icons.cancel_rounded
                              : Icons.hourglass_top_rounded),
                      color: statusColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Estatus: ${ticket.estatus}',
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (rejectionReason != null && rejectionReason.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                FeedbackBanner(message: rejectionReason, isError: true),
              ],
              const SizedBox(height: 12),
              Divider(color: ctx.gpBorder),
              if (ticket.folio > 0) _ticketLine(ctx, 'Folio', '#${ticket.folio}'),
              if (ticket.mensaje != null && ticket.mensaje!.trim().isNotEmpty)
                _ticketLine(ctx, 'Mensaje', ticket.mensaje!),
              _ticketLine(ctx, 'Producto', ticket.producto),
              if (ticket.servicio.isNotEmpty)
                _ticketLine(ctx, 'Servicio', ticket.servicio),
              if (ticket.referenciaOTelefono.isNotEmpty)
                _ticketLine(ctx, 'Referencia / Teléfono', ticket.referenciaOTelefono),
              _ticketLine(ctx, 'Importe', Formatters.currency(ticket.monto)),
              if (ticket.saldoDisponible != null)
                _ticketLine(
                  ctx,
                  'Saldo disponible',
                  Formatters.currency(ticket.saldoDisponible!),
                ),
              if (ticket.numeroCuenta.isNotEmpty)
                _ticketLine(ctx, 'Cuenta', ticket.numeroCuenta),
              if (ticket.upc.isNotEmpty) _ticketLine(ctx, 'UPC', ticket.upc),
              if (ticket.codigoRespuesta != null &&
                  ticket.codigoRespuesta!.trim().isNotEmpty)
                _ticketLine(ctx, 'Código de respuesta', ticket.codigoRespuesta!),
              if (ticket.numeroAutorizacion != null &&
                  ticket.numeroAutorizacion!.trim().isNotEmpty &&
                  ticket.numeroAutorizacion != 'N/A')
                _ticketLine(
                  ctx,
                  'Autorización',
                  ticket.numeroAutorizacion!.trim() == '-1'
                      ? '-1 (Sin autorización)'
                      : ticket.numeroAutorizacion!.trim(),
                ),
              if (ticket.idTransaccionProveedor != null &&
                  ticket.idTransaccionProveedor!.trim().isNotEmpty &&
                  ticket.idTransaccionProveedor != 'N/A')
                _ticketLine(ctx, 'ID Proveedor', ticket.idTransaccionProveedor!),
              _ticketLine(ctx, 'Fecha', Formatters.dateTime(ticket.fechaOperacion)),
              if (ticket.leyenda != null && ticket.leyenda!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dudas y aclaraciones',
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ticket.leyenda!,
                        style: TextStyle(
                          color: ctx.gpTextSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cerrar comprobante'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _ticketLine(BuildContext context, String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: context.gpTextSecondary, fontSize: 14),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                color: context.gpTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
