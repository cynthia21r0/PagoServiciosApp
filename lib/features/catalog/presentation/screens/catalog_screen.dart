import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../accounts/presentation/cubit/account_cubit.dart';
import '../../domain/entities/catalog_product.dart';
import '../cubit/catalog_cubit.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AccountCubit>().loadAccounts();
      context.read<CatalogCubit>().loadCatalog();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openProductDetail(CatalogProduct product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _ProductLogo(product: product, size: 54),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.nombreProducto,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.category,
                        style: const TextStyle(color: AppTheme.primaryLight, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _infoRow(
              'Precio',
              product.isOpenAmount
                  ? 'Monto abierto (\$1.00 - \$10,000.00)'
                  : (product.fixedPrice != null
                      ? Formatters.currency(product.fixedPrice!)
                      : 'No disponible'),
            ),
            _infoRow(
              'Tipo de operación',
              product.isReferencePayment
                  ? 'Pago de servicio por referencia'
                  : (product.isOpenAmount ? 'Monto variable' : 'Recarga / Precio fijo'),
            ),
            _infoRow('ID Producto / Servicio', '${product.idProducto} / ${product.idServicio}'),
            _infoRow('Disponibilidad', product.isAvailable ? 'Disponible' : 'No disponible'),
            if (product.legend.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                product.legend,
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryActionButton(
              label: product.isAvailable ? 'Comprar / Pagar servicio' : 'Producto no disponible',
              icon: Icons.shopping_cart_checkout_rounded,
              onPressed: product.isAvailable
                  ? () {
                      Navigator.of(ctx).pop();
                      context.push('/purchase', extra: product);
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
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

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          context.read<AccountCubit>().loadAccounts(force: true),
          context.read<CatalogCubit>().loadCatalog(forceRefresh: true),
        ]);
      },
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: BlocBuilder<AccountCubit, AccountState>(
                builder: (context, accState) {
                  final account = accState.selectedAccount;
                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0C4A6E), Color(0xFF0F172A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Saldo disponible',
                              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: (account?.isActive ?? false)
                                    ? AppTheme.success.withValues(alpha: 0.2)
                                    : AppTheme.warning.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                account?.estatus ?? (accState.isLoading ? 'Cargando...' : 'Sin cuenta'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: (account?.isActive ?? false)
                                      ? AppTheme.success
                                      : AppTheme.warning,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          account != null ? Formatters.currency(account.saldo) : '—',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          account != null ? 'Cuenta: ${account.numeroCuenta}' : 'Cuenta bancaria vinculada',
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: BlocBuilder<CatalogCubit, CatalogState>(
              builder: (context, state) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => context.read<CatalogCubit>().updateSearch(v),
                        decoration: InputDecoration(
                          hintText: 'Buscar servicio o producto (ej. Telcel, CFE)...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: state.searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    context.read<CatalogCubit>().updateSearch('');
                                  },
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (state.categories.length > 1)
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: state.categories.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              final cat = state.categories[idx];
                              final selected = cat == state.selectedCategory;
                              return ChoiceChip(
                                label: Text(cat),
                                selected: selected,
                                onSelected: (_) =>
                                    context.read<CatalogCubit>().selectCategory(cat),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${state.filteredProducts.length} productos encontrados',
                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
                          ),
                          Row(
                            children: [
                              const Text('Solo disponibles', style: TextStyle(fontSize: 12.5)),
                              Switch(
                                value: state.onlyAvailable,
                                onChanged: (v) =>
                                    context.read<CatalogCubit>().toggleOnlyAvailable(v),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          BlocBuilder<CatalogCubit, CatalogState>(
            builder: (context, state) {
              if (state.isLoading && state.allProducts.isEmpty) {
                return const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (state.errorMessage != null && state.allProducts.isEmpty) {
                return SliverFillRemaining(
                  child: EmptyStateView(
                    icon: Icons.cloud_off_rounded,
                    title: 'No se pudo cargar el catálogo',
                    subtitle: state.errorMessage!,
                    actionLabel: 'Reintentar',
                    onAction: () =>
                        context.read<CatalogCubit>().loadCatalog(forceRefresh: true),
                  ),
                );
              }
              if (state.visibleProducts.isEmpty) {
                return SliverFillRemaining(
                  child: EmptyStateView(
                    icon: Icons.inventory_2_outlined,
                    title: 'Sin coincidencias',
                    subtitle: 'Ajusta el texto de búsqueda o la categoría seleccionada.',
                    actionLabel: 'Limpiar filtros',
                    onAction: () {
                      _searchCtrl.clear();
                      context.read<CatalogCubit>().updateSearch('');
                      context.read<CatalogCubit>().selectCategory('Todos');
                    },
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.crossAxisExtent >= 900
                        ? 3
                        : (constraints.crossAxisExtent >= 560 ? 2 : 1);
                    if (crossAxisCount == 1) {
                      return SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, index) {
                            if (index == state.visibleProducts.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: OutlinedButton(
                                  onPressed: () => context.read<CatalogCubit>().loadNextPage(),
                                  child: Text(
                                    'Cargar más (${state.visibleProducts.length}/${state.filteredProducts.length})',
                                  ),
                                ),
                              );
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ProductCard(
                                product: state.visibleProducts[index],
                                onTap: () => _openProductDetail(state.visibleProducts[index]),
                              ),
                            );
                          },
                          childCount:
                              state.visibleProducts.length + (state.hasMore ? 1 : 0),
                        ),
                      );
                    }
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 2.35,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (ctx, index) => _ProductCard(
                          product: state.visibleProducts[index],
                          onTap: () => _openProductDetail(state.visibleProducts[index]),
                        ),
                        childCount: state.visibleProducts.length,
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});

  final CatalogProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final priceText = product.isOpenAmount
        ? 'Monto abierto'
        : (product.fixedPrice != null
            ? Formatters.currency(product.fixedPrice!)
            : 'No disponible');

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _ProductLogo(product: product, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nombreProducto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      product.legend.isNotEmpty ? product.legend : product.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    priceText,
                    style: const TextStyle(
                      color: AppTheme.primaryLight,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: (product.isAvailable ? AppTheme.success : AppTheme.danger)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      product.isAvailable ? 'Disponible' : 'Inactivo',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: product.isAvailable ? AppTheme.success : AppTheme.danger,
                      ),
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

class _ProductLogo extends StatelessWidget {
  const _ProductLogo({required this.product, required this.size});

  final CatalogProduct product;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        color: AppTheme.surfaceDark,
        child: Image.network(
          product.resolveLogoUrl(AppConfig.apiBaseUrl),
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Icon(
            Icons.receipt_long_rounded,
            color: AppTheme.primaryLight,
          ),
        ),
      ),
    );
  }
}
