import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validators/backend_validators.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../accounts/presentation/cubit/account_cubit.dart';
import '../../domain/catalog_filters.dart';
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
              'Categoría',
              classifyCatalogProduct(product).displayPath,
            ),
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

  Future<void> _openFiltersSheet() async {
    final cubit = context.read<CatalogCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.gpCard,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: context.gpBorder),
      ),
      builder: (sheetCtx) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<CatalogCubit, CatalogState>(
          builder: (ctx, state) {
            final serviceValues = <String>['Todos', ...state.serviceOptions.map((s) => s.id)];
            final selectedSrv = serviceValues.contains(state.selectedService)
                ? state.selectedService
                : 'Todos';

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  18,
                  20,
                  20 + MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Refinar filtros',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: ctx.gpTextPrimary,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: Icon(Icons.close_rounded, color: ctx.gpTextSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Marca / Servicio',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: ctx.gpTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        key: ValueKey('srv_${state.selectedCategoryId}_${state.selectedSubcategoryId}_$selectedSrv'),
                        initialValue: selectedSrv,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'Todos',
                            child: Text(
                              'Todos (${state.serviceOptions.length} marcas)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ...state.serviceOptions.map(
                            (srv) => DropdownMenuItem(
                              value: srv.id,
                              child: Text(
                                '${srv.label} (${srv.count})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) cubit.selectService(v);
                        },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Tipo de cobro',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: ctx.gpTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: ChargeTypeFilter.values.map((type) {
                          return ChoiceChip(
                            label: Text(type.label),
                            selected: state.chargeType == type,
                            showCheckmark: false,
                            onSelected: (_) => cubit.selectChargeType(type),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Rango de precio',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: ctx.gpTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: PriceRangeFilter.values.map((range) {
                          return ChoiceChip(
                            label: Text(range.label),
                            selected: state.priceRange == range,
                            showCheckmark: false,
                            onSelected: state.chargeType == ChargeTypeFilter.open
                                ? null
                                : (_) => cubit.selectPriceRange(range),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Ordenar por',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: ctx.gpTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: CatalogSortOption.values.map((sort) {
                          return ChoiceChip(
                            label: Text(sort.label),
                            selected: state.sortBy == sort,
                            showCheckmark: false,
                            onSelected: (_) => cubit.selectSort(sort),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Solo disponibles',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: ctx.gpTextPrimary,
                          ),
                        ),
                        value: state.onlyAvailable,
                        onChanged: cubit.toggleOnlyAvailable,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                cubit.clearFilters();
                              },
                              child: const Text('Limpiar todo'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: Text('Ver ${state.filteredProducts.length}'),
                            ),
                          ),
                        ],
                      ),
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
                final cubit = context.read<CatalogCubit>();
                final showQuickServices = state.selectedCategoryId != 'all' &&
                    state.serviceOptions.length > 1 &&
                    state.serviceOptions.length <= 14;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchCtrl,
                              autocorrect: false,
                              maxLength: 60,
                              inputFormatters: const [
                                NoLeadingWhitespaceInputFormatter(),
                              ],
                              onChanged: cubit.updateSearch,
                              decoration: InputDecoration(
                                hintText: 'Buscar Telcel, CFE, Xbox...',
                                counterText: '',
                                prefixIcon: const Icon(Icons.search_rounded),
                                suffixIcon: state.searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear_rounded),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          cubit.updateSearch('');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Badge(
                            isLabelVisible: state.activeAdvancedCount > 0,
                            label: Text('${state.activeAdvancedCount}'),
                            child: OutlinedButton.icon(
                              onPressed: _openFiltersSheet,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 52),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.tune_rounded, size: 19),
                              label: const Text('Filtros'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Nivel 1: Categoría principal
                      if (state.categoryOptions.length > 1) ...[
                        Text(
                          'CATEGORÍA',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: context.gpTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: state.categoryOptions.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              final opt = state.categoryOptions[idx];
                              return ChoiceChip(
                                label: Text('${opt.label} (${opt.count})'),
                                selected: opt.id == state.selectedCategoryId,
                                showCheckmark: false,
                                onSelected: (_) => cubit.selectCategory(opt.id),
                              );
                            },
                          ),
                        ),
                      ],
                      // Nivel 2: Subcategoría / Compañía (en cascada)
                      if (state.subcategoryOptions.length > 1) ...[
                        const SizedBox(height: 10),
                        Text(
                          state.selectedCategoryId == 'recargas'
                              ? 'COMPAÑÍA'
                              : 'SUBCATEGORÍA',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: context.gpTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 38,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: state.subcategoryOptions.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              final sub = state.subcategoryOptions[idx];
                              return ChoiceChip(
                                label: Text('${sub.label} (${sub.count})'),
                                selected: sub.id == state.selectedSubcategoryId,
                                showCheckmark: false,
                                onSelected: (_) => cubit.selectSubcategory(sub.id),
                              );
                            },
                          ),
                        ),
                      ],
                      // Nivel 3 rápido: Marca / Servicio en cascada
                      if (showQuickServices) ...[
                        const SizedBox(height: 10),
                        Text(
                          'SERVICIO / MARCA',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: context.gpTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 38,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: state.serviceOptions.length + 1,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              if (idx == 0) {
                                return ChoiceChip(
                                  label: const Text('Todos'),
                                  selected: state.selectedService == 'Todos',
                                  showCheckmark: false,
                                  onSelected: (_) => cubit.selectService('Todos'),
                                );
                              }
                              final srv = state.serviceOptions[idx - 1];
                              return ChoiceChip(
                                label: Text('${srv.label} (${srv.count})'),
                                selected: state.selectedService == srv.id,
                                showCheckmark: false,
                                onSelected: (_) => cubit.selectService(srv.id),
                              );
                            },
                          ),
                        ),
                      ],
                      // Chips de filtros activos
                      if (state.activeFilterPills.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ...state.activeFilterPills.map(
                              (pill) => InputChip(
                                label: Text(
                                  pill.label,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                visualDensity: VisualDensity.compact,
                                onDeleted: () {
                                  if (pill.key == 'search') {
                                    _searchCtrl.clear();
                                  }
                                  cubit.removeFilter(pill.key);
                                },
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                cubit.clearFilters();
                              },
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              child: const Text('Limpiar todo'),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Mostrando ${state.visibleProducts.length} de ${state.filteredProducts.length} productos',
                            style: TextStyle(
                              color: context.gpTextSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            state.sortBy.label,
                            style: TextStyle(
                              color: context.gpPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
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
                        'Ajusta el texto de búsqueda o los filtros seleccionados.',
                    actionLabel: 'Limpiar filtros',
                    onAction: () {
                      _searchCtrl.clear();
                      context.read<CatalogCubit>().clearFilters();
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
