import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_alerts.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/screens/profile_screen.dart';
import '../../../auth/presentation/screens/security_pin_screen.dart';
import '../../../catalog/presentation/screens/catalog_screen.dart';
import '../../../history/presentation/screens/history_screen.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _index = 0;

  Future<void> _confirmLogout() async {
    final confirmed = await AppAlerts.confirm(
      context,
      title: '¿Cerrar sesión?',
      message:
          'Se cerrará tu sesión activa en este dispositivo y se invalidará el token actual.',
      confirmLabel: 'Cerrar sesión',
      cancelLabel: 'Cancelar',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    await context.read<AuthCubit>().logout();
  }

  @override
  Widget build(BuildContext context) {
    const pages = [
      CatalogScreen(),
      HistoryScreen(),
      ProfileScreen(),
      SecurityPinScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 760;
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              children: [
                const BrandLogo(size: 34, borderRadius: 9),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'GestoPago Banco Digital',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w800,
                      color: context.gpTextPrimary,
                    ),
                  ),
                ),
              ],
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, thickness: 1, color: context.gpBorder),
            ),
            actions: [
              const ThemeToggleButton(),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: IconButton(
                  tooltip: 'Cerrar sesión',
                  onPressed: _confirmLogout,
                  style: IconButton.styleFrom(
                    backgroundColor: context.gpDanger.withValues(alpha: 0.10),
                    foregroundColor: context.gpDanger,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: context.gpDanger.withValues(alpha: 0.30),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 20),
                ),
              ),
            ],
          ),
          body: useRail
              ? Row(
                  children: [
                    NavigationRail(
                      backgroundColor: context.gpSurface,
                      indicatorColor: context.gpPrimarySoft,
                      selectedIndex: _index,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      labelType: NavigationRailLabelType.all,
                      selectedIconTheme: IconThemeData(color: context.gpPrimary),
                      unselectedIconTheme:
                          IconThemeData(color: context.gpTextSecondary),
                      selectedLabelTextStyle: TextStyle(
                        color: context.gpPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                      unselectedLabelTextStyle: TextStyle(
                        color: context.gpTextSecondary,
                        fontWeight: FontWeight.w500,
                        fontSize: 13.5,
                      ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.storefront_outlined),
                          selectedIcon: Icon(Icons.storefront_rounded),
                          label: Text('Catálogo'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.history_outlined),
                          selectedIcon: Icon(Icons.history_rounded),
                          label: Text('Historial'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.person_outline_rounded),
                          selectedIcon: Icon(Icons.person_rounded),
                          label: Text('Perfil'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.shield_outlined),
                          selectedIcon: Icon(Icons.shield_rounded),
                          label: Text('Seguridad'),
                        ),
                      ],
                    ),
                    VerticalDivider(width: 1, thickness: 1, color: context.gpBorder),
                    Expanded(child: IndexedStack(index: _index, children: pages)),
                  ],
                )
              : IndexedStack(index: _index, children: pages),
          bottomNavigationBar: useRail
              ? null
              : Container(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: context.gpBorder)),
                  ),
                  child: NavigationBar(
                    selectedIndex: _index,
                    onDestinationSelected: (i) => setState(() => _index = i),
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.storefront_outlined),
                        selectedIcon: Icon(Icons.storefront_rounded),
                        label: 'Catálogo',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.history_outlined),
                        selectedIcon: Icon(Icons.history_rounded),
                        label: 'Historial',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline_rounded),
                        selectedIcon: Icon(Icons.person_rounded),
                        label: 'Perfil',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.shield_outlined),
                        selectedIcon: Icon(Icons.shield_rounded),
                        label: 'Seguridad',
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
