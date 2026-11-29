import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/core/routes/app_routes.dart';
import 'package:renda_na_rota/core/theme/app_theme.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:renda_na_rota/firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  setupDependencies();
  runApp(const RendaNaRotaApp());
}

class RendaNaRotaApp extends StatelessWidget {
  const RendaNaRotaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AuthBloc>(),
      child: const _RendaNaRotaRouterApp(),
    );
  }
}

class _RendaNaRotaRouterApp extends StatefulWidget {
  const _RendaNaRotaRouterApp();

  @override
  State<_RendaNaRotaRouterApp> createState() => _RendaNaRotaRouterAppState();
}

class _RendaNaRotaRouterAppState extends State<_RendaNaRotaRouterApp> {
  late final GoRouter _router;
  late final AuthRouterRefreshListenable _authRouterRefresh;

  @override
  void initState() {
    super.initState();
    final authBloc = context.read<AuthBloc>();
    _authRouterRefresh = AuthRouterRefreshListenable(authBloc.stream);
    _router = AppRoutes.createRouter(
      authBloc: authBloc,
      refreshListenable: _authRouterRefresh,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _authRouterRefresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Renda na Rota',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      routerConfig: _router,
    );
  }
}
