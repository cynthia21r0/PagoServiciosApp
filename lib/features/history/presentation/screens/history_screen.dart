import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../accounts/presentation/cubit/account_cubit.dart';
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final accCubit = context.read<AccountCubit>();
    if (accCubit.state.selectedAccount == null) {
      await accCubit.loadAccounts();
    }
    final acc = accCubit.state.selectedAccount;
    if (acc != null && mounted) {
      await context.read<HistoryCubit>().loadInitial(acc.numeroCuenta);
    }
  }

  Future<void> _openDetail(HistoryItem item) async {
    final ticket = await context.read<PurchaseCubit>().loadTicket(item.folioTransaccion);
    if (ticket == null || !mounted) return;
    await showTicketModal(context, ticket);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HistoryCubit, HistoryState>(
      builder: (context, state) {
        if (state.isLoading && state.items.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.errorMessage != null && state.items.isEmpty) {
          return EmptyStateView(
            icon: Icons.error_outline,
            title: 'Error al consultar historial',
            subtitle: state.errorMessage!,
            actionLabel: 'Reintentar',
            onAction: _load,
          );
        }
        if (state.items.isEmpty) {
          return EmptyStateView(
            icon: Icons.history_rounded,
            title: 'Sin compras exitosas registradas',
            subtitle: 'Aquí aparecerán cronológicamente tus compras exitosas con su comprobante.',
            actionLabel: 'Actualizar',
            onAction: _load,
          );
        }

        return RefreshIndicator(
          onRefresh: _load,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.items.length + (state.hasMore ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (ctx, index) {
              if (index == state.items.length) {
                return OutlinedButton(
                  onPressed: state.isLoadingMore
                      ? null
                      : () => context.read<HistoryCubit>().loadMore(),
                  child: state.isLoadingMore
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Cargar más operaciones'),
                );
              }
              final item = state.items[index];
              return Card(
                child: ListTile(
                  onTap: () => _openDetail(item),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.check_circle_outline, color: AppTheme.success),
                  ),
                  title: Text(
                    item.producto,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        Formatters.dateTime(item.fecha),
                        style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                      ),
                      Text(
                        'Ref/UPC: ${item.numAutorizacion ?? item.upc}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontFamily: 'monospace',
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Formatters.currency(item.monto),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryLight,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Ver detalle',
                        style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
