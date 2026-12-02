import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/features/auth/presentation/pages/forgot_password.dart';
import 'package:renda_na_rota/features/auth/presentation/pages/login_page.dart';
import 'package:renda_na_rota/features/auth/presentation/pages/sign_up_page.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_state.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activity_details/presentation/page/activity_details_page.dart';
import 'package:renda_na_rota/features/activity_form/presentation/page/activity_form_page.dart';
import 'package:renda_na_rota/features/dashboard/presentation/page/dashboard_page.dart';
import 'package:renda_na_rota/features/history/presentation/page/history_page.dart';
import 'package:renda_na_rota/features/profile/presentation/page/profile_page.dart';
import 'package:renda_na_rota/features/goals/presentation/goal_settings_page.dart';
import 'package:renda_na_rota/features/custom_options/presentation/custom_options_page.dart';
import 'package:renda_na_rota/features/vehicles/presentation/vehicles_page.dart';
import 'package:renda_na_rota/features/recurring_expenses/presentation/recurring_expenses_page.dart';
import 'package:renda_na_rota/features/reports/presentation/reports_page.dart';

class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const dashboard = '/dashboard';
  static const history = '/dashboard/history';
  static const profile = '/dashboard/profile';
  static const reports = '/dashboard/reports';
  static const goals = '/dashboard/goals';
  static const customOptions = '/dashboard/settings/options';
  static const vehicles = '/dashboard/settings/vehicles';
  static const recurringExpenses = '/dashboard/recurring-expenses';
  static const newActivity = '/dashboard/activities/new';
  static const _activityDetails = '/dashboard/activities/:activityId';
  static const _activityEdit = '/dashboard/activities/:activityId/edit';

  static String activityDetailsPath(String id) =>
      '/dashboard/activities/${Uri.encodeComponent(id)}';

  static String editActivityPath(String id) =>
      '${activityDetailsPath(id)}/edit';

  static GoRouter createRouter({
    required AuthBloc authBloc,
    required Listenable refreshListenable,
  }) {
    return GoRouter(
      initialLocation: login,
      refreshListenable: refreshListenable,
      redirect: (context, state) {
        final isAuthenticated = authBloc.state.user != null;
        final isAuthenticationRoute = {
          login,
          signUp,
          forgotPassword,
        }.contains(state.matchedLocation);

        if (!isAuthenticated && !isAuthenticationRoute) return login;
        if (isAuthenticated && isAuthenticationRoute) return dashboard;
        return null;
      },
      routes: [
        GoRoute(path: login, builder: (context, state) => const LoginPage()),
        GoRoute(path: signUp, builder: (context, state) => const SingUpPage()),
        GoRoute(
          path: forgotPassword,
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        ShellRoute(
          builder: (context, state, child) => BlocProvider(
            create: (_) =>
                getIt<ActivityBloc>()..add(const ActivitiesStarted()),
            child: child,
          ),
          routes: [
            GoRoute(
              path: dashboard,
              builder: (context, state) => const DashboardPage(),
            ),
            GoRoute(
              path: history,
              builder: (context, state) => const HistoryPage(),
            ),
            GoRoute(
              path: profile,
              builder: (context, state) => const ProfilePage(),
            ),
            GoRoute(
              path: reports,
              builder: (context, state) => const ReportsPage(),
            ),
            GoRoute(
              path: goals,
              builder: (context, state) => const GoalSettingsPage(),
            ),
            GoRoute(
              path: customOptions,
              builder: (context, state) => const CustomOptionsPage(),
            ),
            GoRoute(
              path: vehicles,
              builder: (context, state) => const VehiclesPage(),
            ),
            GoRoute(
              path: recurringExpenses,
              builder: (context, state) => const RecurringExpensesPage(),
            ),
            GoRoute(
              path: newActivity,
              builder: (context, state) => const ActivityFormPage(),
            ),
            GoRoute(
              path: _activityDetails,
              builder: (context, state) => ActivityDetailsPage(
                activityId: state.pathParameters['activityId']!,
              ),
            ),
            GoRoute(
              path: _activityEdit,
              builder: (context, state) => ActivityFormPage(
                activityId: state.pathParameters['activityId']!,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class AuthRouterRefreshListenable extends ChangeNotifier {
  AuthRouterRefreshListenable(Stream<AuthState> authStateStream) {
    _subscription = authStateStream.listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<AuthState> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
