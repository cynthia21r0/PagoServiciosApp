import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'core/network/dio_client.dart';
import 'core/security/secure_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/accounts/data/account_repository.dart';
import 'features/accounts/presentation/cubit/account_cubit.dart';
import 'features/auth/data/datasources/auth_remote_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/auth_usecases.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/screens/forgot_password_screen.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/register_screen.dart';
import 'features/auth/presentation/screens/two_factor_screen.dart';
import 'features/catalog/data/repositories/catalog_repository_impl.dart';
import 'features/catalog/domain/entities/catalog_product.dart';
import 'features/catalog/domain/repositories/catalog_repository.dart';
import 'features/catalog/presentation/cubit/catalog_cubit.dart';
import 'features/history/data/history_repository_impl.dart';
import 'features/history/presentation/cubit/history_cubit.dart';
import 'features/home/presentation/screens/home_shell_screen.dart';
import 'features/purchases/data/purchase_repository_impl.dart';
import 'features/purchases/presentation/cubit/purchase_cubit.dart';
import 'features/purchases/presentation/screens/purchase_screen.dart';

class GestoPagoApp extends StatefulWidget {
  const GestoPagoApp({
    super.key,
    this.authCubitOverride,
    this.accountCubitOverride,
    this.catalogCubitOverride,
    this.purchaseCubitOverride,
    this.historyCubitOverride,
    this.themeCubitOverride,
  });

  final AuthCubit? authCubitOverride;
  final AccountCubit? accountCubitOverride;
  final CatalogCubit? catalogCubitOverride;
  final PurchaseCubit? purchaseCubitOverride;
  final HistoryCubit? historyCubitOverride;
  final ThemeCubit? themeCubitOverride;

  @override
  State<GestoPagoApp> createState() => _GestoPagoAppState();
}

class _GestoPagoAppState extends State<GestoPagoApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
  late final AuthCubit _authCubit;
  late final AccountCubit _accountCubit;
  late final CatalogCubit _catalogCubit;
  late final PurchaseCubit _purchaseCubit;
  late final HistoryCubit _historyCubit;
  late final ThemeCubit _themeCubit;
  late final CatalogRepositoryImpl _catalogRepo;
  late final GoRouter _router;
  late final _CubitRefreshListenable _refreshListenable;
  StreamSubscription<AuthState>? _authResetSub;
  AuthStatus? _lastAuthStatus;
  String? _lastAuthEmail;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final storage = SecureStorageService();
    final dioClient = DioClient(tokenStorage: storage);
    final authRepo = AuthRepositoryImpl(
      remoteDataSource: AuthRemoteDataSource(dioClient),
      tokenStorage: storage,
    );

    _themeCubit = widget.themeCubitOverride ?? ThemeCubit();
    if (widget.themeCubitOverride == null) {
      _themeCubit.loadSavedTheme();
    }

    _authCubit = widget.authCubitOverride ??
        AuthCubit(
          loginUseCase: LoginUseCase(authRepo),
          validate2faUseCase: Validate2faUseCase(authRepo),
          resendOtpUseCase: ResendOtpUseCase(authRepo),
          verifySessionUseCase: VerifySessionUseCase(authRepo),
          logoutUseCase: LogoutUseCase(authRepo),
          registerUseCase: RegisterUseCase(authRepo),
          requestPinOtpUseCase: RequestPinOtpUseCase(authRepo),
          changePinUseCase: ChangePinUseCase(authRepo),
          revealPinUseCase: RevealPinUseCase(authRepo),
          requestPasswordResetUseCase: RequestPasswordResetUseCase(authRepo),
          resetPasswordUseCase: ResetPasswordUseCase(authRepo),
          getProfileUseCase: GetProfileUseCase(authRepo),
          updateProfileUseCase: UpdateProfileUseCase(authRepo),
          checkEmailAvailableUseCase: CheckEmailAvailableUseCase(authRepo),
          checkCurpAvailableUseCase: CheckCurpAvailableUseCase(authRepo),
          checkRfcAvailableUseCase: CheckRfcAvailableUseCase(authRepo),
        );

    _catalogRepo = CatalogRepositoryImpl(dioClient);
    final purchaseRepo = PurchaseRepositoryImpl(dioClient);
    final historyRepo = HistoryRepositoryImpl(dioClient);
    final accountRepo = AccountRepositoryImpl(dioClient);

    _accountCubit = widget.accountCubitOverride ?? AccountCubit(accountRepo);
    _catalogCubit =
        widget.catalogCubitOverride ?? CatalogCubit(GetCatalogUseCase(_catalogRepo));
    _purchaseCubit = widget.purchaseCubitOverride ??
        PurchaseCubit(
          executePurchaseUseCase: ExecutePurchaseUseCase(purchaseRepo),
          getTicketUseCase: GetTicketUseCase(purchaseRepo),
        );
    _historyCubit =
        widget.historyCubitOverride ?? HistoryCubit(GetHistoryUseCase(historyRepo));

    dioClient.setSessionExpiredCallback((reason) {
      _resetUserSessionCaches();
      _authCubit.handleSessionExpired(reason);
    });

    // Ensure cached account/history/catalog are cleared on logout or user switch.
    _authResetSub = _authCubit.stream.listen((authState) {
      final currentEmail = authState.session?.email;
      final becameUnauthenticated =
          authState.status == AuthStatus.unauthenticated &&
          _lastAuthStatus != AuthStatus.unauthenticated;
      final switchedUser =
          authState.status == AuthStatus.authenticated &&
          currentEmail != null &&
          currentEmail != _lastAuthEmail;

      if (becameUnauthenticated) {
        _dismissOpenModals();
      }
      if (becameUnauthenticated || switchedUser) {
        _resetUserSessionCaches();
      }
      _lastAuthStatus = authState.status;
      if (authState.status == AuthStatus.authenticated) {
        _lastAuthEmail = currentEmail;
      } else if (authState.status == AuthStatus.unauthenticated) {
        _lastAuthEmail = null;
      }
    });

    _refreshListenable = _CubitRefreshListenable(_authCubit.stream);

    _router = GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: '/login',
      refreshListenable: _refreshListenable,
      redirect: (context, state) {
        final authStatus = _authCubit.state.status;
        final path = state.uri.path;
        final isPublic = path == '/login' ||
            path == '/register' ||
            path == '/forgot-password' ||
            path == '/2fa';

        if (authStatus == AuthStatus.authenticated) {
          if (isPublic) return '/home';
          return null;
        }
        if (authStatus == AuthStatus.requires2fa ||
            authStatus == AuthStatus.sessionConflict) {
          if (path != '/2fa') return '/2fa';
          return null;
        }
        if (!isPublic) {
          return '/login';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, _) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (_, _) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/forgot-password',
          builder: (_, _) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: '/2fa',
          builder: (_, _) => const TwoFactorScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) => const HomeShellScreen(),
        ),
        GoRoute(
          path: '/purchase',
          builder: (_, state) {
            final product = state.extra;
            if (product is! CatalogProduct) {
              return const HomeShellScreen();
            }
            return PurchaseScreen(product: product);
          },
        ),
      ],
    );

    if (widget.authCubitOverride == null) {
      _authCubit.checkSession();
    }
  }

  void _dismissOpenModals() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final nav = _rootNavigatorKey.currentState;
      if (nav == null || !nav.mounted) return;
      nav.popUntil((route) => route is! PopupRoute || !route.isActive);
    });
  }

  void _resetUserSessionCaches() {
    _catalogRepo.clearCache();
    _accountCubit.reset();
    _catalogCubit.reset();
    _historyCubit.reset();
    _purchaseCubit.reset();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _authCubit.setAppForeground(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _authCubit.setAppForeground(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authResetSub?.cancel();
    _refreshListenable.dispose();
    _router.dispose();
    if (widget.themeCubitOverride == null) _themeCubit.close();
    if (widget.authCubitOverride == null) _authCubit.close();
    if (widget.accountCubitOverride == null) _accountCubit.close();
    if (widget.catalogCubitOverride == null) _catalogCubit.close();
    if (widget.purchaseCubitOverride == null) _purchaseCubit.close();
    if (widget.historyCubitOverride == null) _historyCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _themeCubit),
        BlocProvider.value(value: _authCubit),
        BlocProvider.value(value: _accountCubit),
        BlocProvider.value(value: _catalogCubit),
        BlocProvider.value(value: _purchaseCubit),
        BlocProvider.value(value: _historyCubit),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp.router(
            title: 'GestoPago Banco Digital',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}

class _CubitRefreshListenable extends ChangeNotifier {
  _CubitRefreshListenable(Stream<dynamic> stream) {
    _sub = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
