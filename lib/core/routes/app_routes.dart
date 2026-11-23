import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/features/auth/presentation/pages/forgot_password.dart';
import 'package:renda_na_rota/features/auth/presentation/pages/login_page.dart';
import 'package:renda_na_rota/features/auth/presentation/pages/sign_up_page.dart';

class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';

  static final GoRouter router = GoRouter(
    initialLocation: login,
    routes: [
      GoRoute(path: login, builder: (context, state) => const LoginPage()),
      GoRoute(path: signUp, builder: (context, state) => const SingUpPage()),
      GoRoute(
        path: forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
    ],
  );
}
