import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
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
  bool _isOpeningProduct = false;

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

  Future<void> _refreshAll({bool showToast = false}) async {
    await Future.wait([
      context.read<AccountCubit>().loadAccounts(force: true),
      context.read<CatalogCubit>().loadCatalog(forceRefresh: true),
    ]);
    if (showToast && mounted) {
      AppAlerts.toast(
        context,
        message: 'Saldo y catálogo actualizados.',
        kind: AlertKind.success,
      );
    }
  }

  Future<void> _openProductDetail(CatalogProduct product) async {
    if (_isOpeningProduct) return;
    _isOpeningProduct = true;
    try {
      await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.gpCard,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: context.gpBorder),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _ProductLogo(product: product, size: 58),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.nombreProducto,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: ctx.gpTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.category,
                        style: TextStyle(
                          color: ctx.gpPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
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
            const SizedBox(height: 16),
            Divider(color: ctx.gpBorder),
            const SizedBox(height: 8),
            _infoRow(
              ctx,
              'Precio',
              product.isOpenAmount
                  ? 'Monto abierto (\$1.00 - \$10,000.00)'
                  : (product.fixedPrice != null
                      ? Formatters.currency(product.fixedPrice!)
                      : 'No disponible'),
            ),
            _infoRow(
              ctx,
              'Tipo de operación',
              product.isReferencePayment
                  ? 'Pago de servicio por referencia'
                  : (product.isOpenAmount
                      ? 'Monto variable'
                      : 'Recarga / Precio fijo'),
            ),
            _infoRow(
              ctx,
              'ID Producto / Servicio',
              '${product.idProducto} / ${product.idServicio}',
            ),
            _infoRow(
              ctx,
              'Disponibilidad',
              product.isAvailable ? 'Disponible' : 'No disponible',
            ),
            if (product.legend.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ctx.gpPrimarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  product.legend,
                  style: TextStyle(
                    color: ctx.gpTextSecondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryActionButton(
              label: product.isAvailable
                  ? 'Comprar / Pagar servicio'
                  : 'Producto no disponible',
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
    } finally {
      _isOpeningProduct = false;
    }
  }

  Widget _infoRow(BuildContext context, String label, String value) => Padding(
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

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: context.gpPrimary,
      onRefresh: () => _refreshAll(showToast: true),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: BlocBuilder<AccountCubit, AccountState>(
                builder: (context, accState) {
                  final account = accState.selectedAccount;
                  final gradientColors = context.isDarkMode
                      ? const [Color(0xFF4C1D95), Color(0xFF2E1065)]
                      : const [Color(0xFF5B21B6), Color(0xFF4C1D95)];

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: gradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primary.withValues(alpha: 0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Saldo disponible',
                              style: TextStyle(
                                color: Color(0xFFE9D5FF),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    account?.estatus ??
                                        (accState.isLoading
                                            ? 'Cargando...'
                                            : 'Sin cuenta'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: () => _refreshAll(showToast: true),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.14),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.refresh_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          account != null ? Formatters.currency(account.saldo) : '—',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          account != null
                              ? 'Cuenta bancaria: ${account.numeroCuenta}'
                              : 'Cuenta bancaria vinculada',
                          style: const TextStyle(
                            color: Color(0xFFE9D5FF),
                            fontSize: 13.5,
                          ),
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
                        autocorrect: false,
                        maxLength: 30,
                        inputFormatters: const [
                          NoLeadingWhitespaceInputFormatter(),
                        ],
                        onChanged: (v) =>
                            context.read<CatalogCubit>().updateSearch(v),
                        decoration: InputDecoration(
                          hintText: 'Buscar servicio o producto (ej. Telcel, CFE)...',
                          counterText: '',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: state.searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    context.read<CatalogCubit>().updateSearch('');
                                  },
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (state.categories.length > 1)
                        SizedBox(
                          height: 42,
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
                                showCheckmark: false,
                                onSelected: (_) => context
                                    .read<CatalogCubit>()
                                    .selectCategory(cat),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${state.filteredProducts.length} productos disponibles',
                            style: TextStyle(
                              color: context.gpTextSecondary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                'Solo disponibles',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: context.gpTextPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Switch(
                                value: state.onlyAvailable,
                                onChanged: (v) => context
                                    .read<CatalogCubit>()
                                    .toggleOnlyAvailable(v),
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
                    onAction: () => context
                        .read<CatalogCubit>()
                        .loadCatalog(forceRefresh: true),
                  ),
                );
              }
              if (state.visibleProducts.isEmpty) {
                return SliverFillRemaining(
                  child: EmptyStateView(
                    icon: Icons.inventory_2_outlined,
                    title: 'Sin coincidencias',
                    subtitle:
                        'Ajusta el texto de búsqueda o la categoría seleccionada.',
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
                    final crossAxisCount = constraints.crossAxisExtent >= 940
                        ? 3
                        : (constraints.crossAxisExtent >= 580 ? 2 : 1);
                    if (crossAxisCount == 1) {
                      return SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, index) {
                            if (index == state.visibleProducts.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: OutlinedButton(
                                  onPressed: () =>
                                      context.read<CatalogCubit>().loadNextPage(),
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
                                onTap: () => _openProductDetail(
                                  state.visibleProducts[index],
                                ),
                              ),
                            );
                          },
                          childCount: state.visibleProducts.length +
                              (state.hasMore ? 1 : 0),
                        ),
                      );
                    }
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 2.3,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (ctx, index) => _ProductCard(
                          product: state.visibleProducts[index],
                          onTap: () => _openProductDetail(
                            state.visibleProducts[index],
                          ),
                        ),
                        childCount: state.visibleProducts.length,
                      ),
                    );
                  },
                ),
              );
            },
          ),
          BlocBuilder<CatalogCubit, CatalogState>(
            builder: (context, state) {
              if (!state.hasMore) return const SliverToBoxAdapter(child: SizedBox.shrink());
              return SliverToBoxAdapter(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 580) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      child: Center(
                        child: SizedBox(
                          width: 280,
                          child: OutlinedButton(
                            onPressed: () =>
                                context.read<CatalogCubit>().loadNextPage(),
                            child: Text(
                              'Cargar más (${state.visibleProducts.length}/${state.filteredProducts.length})',
                            ),
                          ),
                        ),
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
    final availColor = product.isAvailable ? context.gpSuccess : context.gpDanger;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _ProductLogo(product: product, size: 50),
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
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        color: context.gpTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.legend.isNotEmpty
                          ? product.legend
                          : product.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.gpTextSecondary,
                        fontSize: 13.5,
                      ),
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
                    style: TextStyle(
                      color: context.gpPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: availColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      product.isAvailable ? 'Disponible' : 'Inactivo',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: availColor,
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
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: context.gpPrimarySoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.gpBorder),
        ),
        child: Image.network(
          product.resolveLogoUrl(AppConfig.apiBaseUrl),
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Icon(
            Icons.receipt_long_rounded,
            color: context.gpPrimary,
            size: size * 0.55,
          ),
        ),
      ),
    );
  }
}
