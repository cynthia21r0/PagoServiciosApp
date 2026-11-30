import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/screens/security_pin_screen.dart';
import '../../../catalog/presentation/screens/catalog_screen.dart';
import '../../../history/presentation/screens/history_screen.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> with WidgetsBindingObserver {
  int _index = 0;

  static const _titles = ['Catálogo GestoPago', 'Historial de compras', 'Seguridad y cuenta'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<AuthCubit>().checkSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      CatalogScreen(),
      HistoryScreen(),
      SecurityPinScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 760;
        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_index]),
            actions: [
              IconButton(
                tooltip: 'Verificar sesión activa',
                icon: const Icon(Icons.verified_user_outlined),
                onPressed: () => context.read<AuthCubit>().checkSession(),
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                icon: const Icon(Icons.logout_rounded),
                onPressed: () => context.read<AuthCubit>().logout(),
              ),
            ],
          ),
          body: useRail
              ? Row(
                  children: [
                    NavigationRail(
                      backgroundColor: AppTheme.surfaceDark,
                      selectedIndex: _index,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      labelType: NavigationRailLabelType.all,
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
                          icon: Icon(Icons.security_outlined),
                          selectedIcon: Icon(Icons.security_rounded),
                          label: Text('Seguridad'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1, color: AppTheme.borderDark),
                    Expanded(child: IndexedStack(index: _index, children: pages)),
                  ],
                )
              : IndexedStack(index: _index, children: pages),
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  backgroundColor: AppTheme.surfaceDark,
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
                      icon: Icon(Icons.security_outlined),
                      selectedIcon: Icon(Icons.security_rounded),
                      label: 'Seguridad',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
