import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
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

  Future<void> _confirmAndSubmit(BankAccount? account) async {
    if (account == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay una cuenta activa disponible para realizar el pago.')),
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final monto = widget.product.isOpenAmount
        ? double.parse(_amountCtrl.text.trim())
        : widget.product.fixedPrice;

    if (monto != null && monto > account.saldo) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saldo insuficiente. Disponible: ${Formatters.currency(account.saldo)}.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirmar compra'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Producto: ${widget.product.nombreProducto}'),
            const SizedBox(height: 6),
            Text('Destino: ${_targetCtrl.text.trim()}'),
            const SizedBox(height: 6),
            Text(
              'Importe: ${monto != null ? Formatters.currency(monto) : "Según catálogo"}',
              style: const TextStyle(
                color: AppTheme.primaryLight,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Cuenta cargo: ${account.numeroCuenta}',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(140, 44)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirmar pago'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await context.read<PurchaseCubit>().submitPurchase(
          numeroCuenta: account.numeroCuenta,
          idProducto: widget.product.idProducto,
          idServicio: widget.product.idServicio,
          telefonoOreferencia: _targetCtrl.text.trim(),
          monto: widget.product.isOpenAmount ? monto : null,
          passwordOPin: _pinCtrl.text.trim(),
        );
  }

  Future<void> _openTicket(int folio) async {
    final ticket = await context.read<PurchaseCubit>().loadTicket(folio);
    if (ticket == null || !mounted) return;
    await showTicketModal(context, ticket);
  }

  @override
  Widget build(BuildContext context) {
    final accountState = context.watch<AccountCubit>().state;
    final account = accountState.selectedAccount;

    return Scaffold(
      appBar: AppBar(title: const Text('Procesar compra')),
      body: SafeArea(
        child: BlocConsumer<PurchaseCubit, PurchaseState>(
          listener: (context, state) {
            if (state.outcomeType == TransactionOutcomeType.success) {
              context.read<AccountCubit>().loadAccounts(force: true);
              if (account != null) {
                context.read<HistoryCubit>().loadInitial(account.numeroCuenta);
              }
            }
          },
          builder: (context, state) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ResponsiveBox(
                maxWidth: 560,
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
                                width: 52,
                                height: 52,
                                color: AppTheme.surfaceDark,
                                child: Image.network(
                                  widget.product.resolveLogoUrl(AppConfig.apiBaseUrl),
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.receipt_long_rounded,
                                    color: AppTheme.primaryLight,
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
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.product.category,
                                    style: const TextStyle(
                                      color: AppTheme.primaryLight,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (widget.product.legend.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      widget.product.legend,
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 12,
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
                    const SizedBox(height: 14),
                    if (state.outcomeType != null) ...[
                      _OutcomeCard(
                        state: state,
                        onVerifyStatus: () =>
                            context.read<PurchaseCubit>().verifyRealStatus(),
                        onViewTicket: state.response != null
                            ? () => _openTicket(state.response!.folioTransaccion)
                            : null,
                        onNewPurchase: () {
                          _pinCtrl.clear();
                          context.read<PurchaseCubit>().startNewIntent();
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (state.outcomeType != TransactionOutcomeType.success)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (account != null)
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceDark,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Cuenta: ${account.numeroCuenta}',
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                        Text(
                                          Formatters.currency(account.saldo),
                                          style: const TextStyle(
                                            color: AppTheme.primaryLight,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  key: const Key('purchase_target_field'),
                                  controller: _targetCtrl,
                                  enabled: !state.isSubmitting,
                                  decoration: InputDecoration(
                                    labelText: widget.product.targetFieldLabel,
                                    prefixIcon: const Icon(Icons.phone_android_outlined),
                                  ),
                                  validator: (v) =>
                                      BackendValidators.validateTargetReferenceOrPhone(
                                    value: v,
                                    isReferencePayment: widget.product.isReferencePayment,
                                    isOpenAmount: widget.product.isOpenAmount,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  key: const Key('purchase_amount_field'),
                                  controller: _amountCtrl,
                                  enabled: widget.product.isOpenAmount && !state.isSubmitting,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(decimal: true),
                                  decoration: InputDecoration(
                                    labelText: widget.product.isOpenAmount
                                        ? 'Monto a pagar (MXN)'
                                        : 'Precio fijo del producto (MXN)',
                                    prefixIcon: const Icon(Icons.attach_money_rounded),
                                  ),
                                  validator: widget.product.isOpenAmount
                                      ? BackendValidators.validateOpenAmount
                                      : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  key: const Key('purchase_pin_field'),
                                  controller: _pinCtrl,
                                  enabled: !state.isSubmitting,
                                  obscureText: _obscurePin,
                                  decoration: InputDecoration(
                                    labelText: 'NIP transaccional o contraseña',
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    suffixIcon: IconButton(
                                      icon: Icon(_obscurePin
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined),
                                      onPressed: () =>
                                          setState(() => _obscurePin = !_obscurePin),
                                    ),
                                  ),
                                  validator: BackendValidators
                                      .validateAuthorizationPinOrPassword,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Clave de idempotencia: ${state.idempotencyKey}',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                PrimaryActionButton(
                                  key: const Key('purchase_submit_button'),
                                  label: state.outcomeType == TransactionOutcomeType.timeout
                                      ? 'Usa "Verificar estado real" arriba'
                                      : 'Pagar ahora',
                                  icon: Icons.payments_outlined,
                                  isLoading: state.isSubmitting,
                                  onPressed: (state.isSubmitting ||
                                          state.outcomeType == TransactionOutcomeType.timeout ||
                                          state.outcomeType == TransactionOutcomeType.pending)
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
          AppTheme.success,
          Icons.check_circle_rounded,
        ),
      TransactionOutcomeType.pending => (
          'Compra pendiente de conciliación',
          AppTheme.warning,
          Icons.hourglass_top_rounded,
        ),
      TransactionOutcomeType.rejected => (
          'Compra rechazada',
          AppTheme.danger,
          Icons.cancel_rounded,
        ),
      TransactionOutcomeType.communicationError => (
          'Error de comunicación (sin cargo)',
          AppTheme.danger,
          Icons.wifi_off_rounded,
        ),
      TransactionOutcomeType.timeout => (
          'Tiempo de espera agotado',
          AppTheme.warning,
          Icons.timer_off_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (state.message != null) ...[
            const SizedBox(height: 8),
            Text(state.message!, style: const TextStyle(fontSize: 13.5)),
          ],
          if (state.providerCode != null) ...[
            const SizedBox(height: 6),
            Text(
              'Código de proveedor: ${state.providerCode}',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
            ),
          ],
          if (state.response != null) ...[
            const SizedBox(height: 10),
            Text('Folio: #${state.response!.folioTransaccion}'),
            Text('UPC: ${state.response!.upc}'),
            if (state.response!.numAutorizacion != null)
              Text('Autorización: ${state.response!.numAutorizacion}'),
            if (state.response!.nuevoSaldo != null)
              Text(
                'Nuevo saldo: ${Formatters.currency(state.response!.nuevoSaldo!)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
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
        ],
      ),
    );
  }
}

Future<void> showTicketModal(BuildContext context, TransactionTicket ticket) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.cardDark,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long_rounded, color: AppTheme.primaryLight),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ticket.titulo,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const Divider(),
          _ticketLine('Emisor', ticket.emisor),
          _ticketLine('Folio', '#${ticket.folio}'),
          _ticketLine('Estatus', ticket.estatus),
          _ticketLine('Producto', ticket.producto),
          _ticketLine('Servicio', ticket.servicio),
          _ticketLine('Referencia / Teléfono', ticket.referenciaOTelefono),
          _ticketLine('Importe', Formatters.currency(ticket.monto)),
          _ticketLine('Cuenta', ticket.numeroCuenta),
          _ticketLine('UPC', ticket.upc),
          if (ticket.numeroAutorizacion != null)
            _ticketLine('Autorización', ticket.numeroAutorizacion!),
          if (ticket.idTransaccionProveedor != null)
            _ticketLine('ID Proveedor', ticket.idTransaccionProveedor!),
          _ticketLine('Fecha', Formatters.dateTime(ticket.fechaOperacion)),
          if (ticket.leyenda != null && ticket.leyenda!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              ticket.leyenda!,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar comprobante'),
          ),
        ],
      ),
    ),
  );
}

Widget _ticketLine(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
