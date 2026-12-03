import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../accounts/presentation/cubit/account_cubit.dart';
import '../../../purchases/domain/entities/purchase_entities.dart';
import '../../../purchases/presentation/cubit/purchase_cubit.dart';
import '../../../purchases/presentation/screens/purchase_screen.dart';
import '../../data/history_repository_impl.dart';
import '../cubit/history_cubit.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  bool _isOpeningDetail = false;
  int? _loadingFolio;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final accCubit = context.read<AccountCubit>();
    if (accCubit.state.selectedAccount == null) {
      await accCubit.loadAccounts(force: true);
    }
    final acc = accCubit.state.selectedAccount;
    if (acc != null && mounted) {
      await context.read<HistoryCubit>().loadInitial(acc.numeroCuenta);
    }
  }

  Future<void> _openDetail(HistoryItem item) async {
    if (_isOpeningDetail) return;
    setState(() {
      _isOpeningDetail = true;
      _loadingFolio = item.folioTransaccion;
    });

    try {
      final acc = context.read<AccountCubit>().state.selectedAccount;
      TransactionTicket? ticket;

      if (!item.localOnly && item.folioTransaccion > 0) {
        ticket = await context
            .read<PurchaseCubit>()
            .loadTicket(item.folioTransaccion);
      }

      if (!mounted) return;
      setState(() => _loadingFolio = null);

      ticket ??= TransactionTicket(
        titulo: item.isRejected
            ? 'Detalle de operación rechazada'
            : 'Detalle de operación',
        folio: item.folioTransaccion > 0 ? item.folioTransaccion : 0,
        upc: item.upc,
        numeroAutorizacion: item.numAutorizacion,
        codigoRespuesta: item.codigoProveedor,
        servicio: (item.servicio != null && item.servicio!.trim().isNotEmpty)
            ? item.servicio!
            : item.producto,
        producto: item.producto,
        urlLogo: item.urlLogo,
        referenciaOTelefono: item.referencia ?? '',
        monto: item.monto,
        numeroCuenta: acc?.numeroCuenta ?? '',
        fechaOperacion: item.fecha,
        estatus: item.estatus,
        leyenda: (item.leyenda != null && item.leyenda!.trim().isNotEmpty)
            ? item.leyenda!.trim()
            : (item.isRejected
                ? 'Operación no aplicada. No se generó cargo a tu cuenta.'
                : null),
        emisor: 'GestoPago Banco Digital',
      );

      await showTicketModal(
        context,
        ticket,
        rejectionReason: item.motivoRechazo,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningDetail = false;
          _loadingFolio = null;
        });
      } else {
        _isOpeningDetail = false;
        _loadingFolio = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HistoryCubit, HistoryState>(
      builder: (context, state) {
        final visible = state.filteredItems;

        return RefreshIndicator(
          color: context.gpPrimary,
          onRefresh: _load,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Historial de operaciones',
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    color: context.gpTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Consulta tus compras exitosas, rechazadas y pendientes.',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: context.gpTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: state.isLoading ? null : _load,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 42),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Actualizar'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _searchCtrl,
                        autocorrect: false,
                        maxLength: 30,
                        inputFormatters: const [
                          NoLeadingWhitespaceInputFormatter(),
                        ],
                        onChanged: (v) =>
                            context.read<HistoryCubit>().setSearchQuery(v),
                        decoration: InputDecoration(
                          hintText: 'Buscar por producto, folio o motivo...',
                          counterText: '',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: state.searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    context
                                        .read<HistoryCubit>()
                                        .setSearchQuery('');
                                  },
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _filterChip(
                              context,
                              label: 'Todos',
                              selected:
                                  state.statusFilter == HistoryStatusFilter.all,
                              onSelected: () => context
                                  .read<HistoryCubit>()
                                  .setStatusFilter(HistoryStatusFilter.all),
                            ),
                            const SizedBox(width: 8),
                            _filterChip(
                              context,
                              label: 'Exitosas',
                              selected: state.statusFilter ==
                                  HistoryStatusFilter.successful,
                              onSelected: () => context
                                  .read<HistoryCubit>()
                                  .setStatusFilter(
                                    HistoryStatusFilter.successful,
                                  ),
                            ),
                            const SizedBox(width: 8),
                            _filterChip(
                              context,
                              label: 'Rechazadas',
                              selected: state.statusFilter ==
                                  HistoryStatusFilter.rejected,
                              onSelected: () => context
                                  .read<HistoryCubit>()
                                  .setStatusFilter(HistoryStatusFilter.rejected),
                            ),
                            const SizedBox(width: 8),
                            _filterChip(
                              context,
                              label: 'Pendientes',
                              selected: state.statusFilter ==
                                  HistoryStatusFilter.pending,
                              onSelected: () => context
                                  .read<HistoryCubit>()
                                  .setStatusFilter(HistoryStatusFilter.pending),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (state.isLoading && state.items.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.errorMessage != null && state.items.isEmpty)
                SliverFillRemaining(
                  child: EmptyStateView(
                    icon: Icons.error_outline_rounded,
                    title: 'Error al consultar historial',
                    subtitle: state.errorMessage!,
                    actionLabel: 'Reintentar',
                    onAction: _load,
                  ),
                )
              else if (visible.isEmpty)
                SliverFillRemaining(
                  child: EmptyStateView(
                    icon: Icons.history_rounded,
                    title: state.items.isEmpty
                        ? 'Aún no tienes operaciones'
                        : 'Sin resultados con este filtro',
                    subtitle: state.items.isEmpty
                        ? 'Cuando realices una compra (exitosa o rechazada) aparecerá registrada aquí.'
                        : 'Prueba cambiando el filtro de estado o el texto de búsqueda.',
                    actionLabel: state.items.isEmpty ? 'Actualizar' : 'Ver todos',
                    onAction: state.items.isEmpty
                        ? _load
                        : () {
                            _searchCtrl.clear();
                            context.read<HistoryCubit>().setSearchQuery('');
                            context
                                .read<HistoryCubit>()
                                .setStatusFilter(HistoryStatusFilter.all);
                          },
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: visible.length + (state.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, index) {
                      if (index == visible.length) {
                        return OutlinedButton(
                          onPressed: state.isLoadingMore
                              ? null
                              : () => context.read<HistoryCubit>().loadMore(),
                          child: state.isLoadingMore
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Cargar más operaciones'),
                        );
                      }
                      final item = visible[index];
                      return _HistoryCard(
                        item: item,
                        isLoading: _loadingFolio == item.folioTransaccion,
                        onTap: _isOpeningDetail ? null : () => _openDetail(item),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _filterChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.item,
    required this.onTap,
    this.isLoading = false,
  });

  final HistoryItem item;
  final VoidCallback? onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final (color, icon, badgeLabel) = item.isSuccessful
        ? (context.gpSuccess, Icons.check_circle_rounded, 'EXITOSA')
        : item.isRejected
            ? (context.gpDanger, Icons.cancel_rounded, 'RECHAZADA')
            : (context.gpWarning, Icons.hourglass_top_rounded, item.estatus);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: isLoading
                    ? SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: color,
                        ),
                      )
                    : Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.producto,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: context.gpTextPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          Formatters.currency(item.monto),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: item.isRejected
                                ? context.gpDanger
                                : context.gpPrimary,
                            fontSize: 15.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badgeLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          Formatters.dateTime(item.fecha),
                          style: TextStyle(
                            fontSize: 13,
                            color: context.gpTextSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.folioTransaccion > 0
                          ? 'Folio #${item.folioTransaccion} · Ref/UPC: ${item.referencia ?? item.upc}'
                          : 'Ref/UPC: ${item.referencia ?? item.upc}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontFamily: 'monospace',
                        color: context.gpTextSecondary,
                      ),
                    ),
                    if ((item.codigoProveedor != null &&
                            item.codigoProveedor!.trim().isNotEmpty) ||
                        (item.numAutorizacion != null &&
                            item.numAutorizacion!.trim().isNotEmpty)) ...[
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (item.codigoProveedor != null &&
                              item.codigoProveedor!.trim().isNotEmpty)
                            'Código: ${item.codigoProveedor!.trim()}',
                          if (item.numAutorizacion != null &&
                              item.numAutorizacion!.trim().isNotEmpty)
                            'Autorización: ${item.numAutorizacion!.trim() == '-1' ? '-1 (Sin autorización)' : item.numAutorizacion!.trim()}',
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          color: context.gpTextSecondary,
                        ),
                      ),
                    ],
                    if (item.motivoRechazo != null &&
                        item.motivoRechazo!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.motivoRechazo!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.gpDanger,
                          fontWeight: FontWeight.w500,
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
    );
  }
}
