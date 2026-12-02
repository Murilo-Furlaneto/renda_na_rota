import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/core/widgets/dashboard_bottom_navigation_bar.dart';
import 'package:renda_na_rota/core/routes/app_routes.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_state.dart';
import 'package:renda_na_rota/features/activities/domain/entity/activity_summary.dart';
import 'package:renda_na_rota/features/activities/domain/enum/activity_period.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_tile.dart';
import 'package:renda_na_rota/features/dashboard/presentation/components/dashboard_components.dart';
import 'package:renda_na_rota/features/dashboard/presentation/components/greeting_header.dart';
import 'package:renda_na_rota/features/goals/domain/driver_goal.dart';
import 'package:renda_na_rota/features/goals/domain/goal_period.dart';
import 'package:renda_na_rota/features/goals/domain/goal_repository.dart';
import 'package:renda_na_rota/features/goals/presentation/goal_settings_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _isBalanceVisible = true;
  Future<List<DriverGoal>>? _goalsFuture;

  @override
  void initState() {
    super.initState();
    context.read<ActivityBloc>().add(const ActivitiesStarted());
    if (getIt.isRegistered<GoalRepository>()) _goalsFuture = _loadGoals();
  }

  Future<List<DriverGoal>> _loadGoals() async {
    final result = await getIt<GoalRepository>().getGoals();
    return result.fold(
      (failure) => throw StateError(failure.message),
      (goals) => goals,
    );
  }

  Future<void> _openGoalSettings() async {
    await context.push(AppRoutes.goals);
    if (!mounted || !getIt.isRegistered<GoalRepository>()) return;
    setState(() => _goalsFuture = _loadGoals());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: DashboardAppBar(
        onProfileTap: () => context.go(AppRoutes.profile),
      ),
      body: SafeArea(
        child: BlocBuilder<ActivityBloc, ActivityState>(
          builder: (context, state) {
            if (state.loadStatus == ActivityLoadStatus.initial ||
                state.loadStatus == ActivityLoadStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.loadStatus == ActivityLoadStatus.failure) {
              return _DashboardLoadError(
                message:
                    state.failure?.message ??
                    'Não foi possível carregar os dados.',
              );
            }

            final summary = ActivitySummary.fromActivities(
              state.activities,
              state.period,
            );
            return _buildContent(context, theme, state, summary);
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Adicionar lançamento',
        onPressed: () => context.push(AppRoutes.newActivity),
        backgroundColor: const Color(0xFF004D36),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, size: 28),
      ),
      bottomNavigationBar: DashboardBottomNavigationBar(
        selectedIndex: 0,
        onSelected: (index) => _navigateToTab(context, index),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ThemeData theme,
    ActivityState state,
    ActivitySummary summary,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        context.read<ActivityBloc>().add(const ActivitiesStarted());
        await context.read<ActivityBloc>().stream.firstWhere(
          (next) => next.loadStatus == ActivityLoadStatus.loaded,
        );
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) =>
                GreetingHeader(name: authState.user?.name ?? ''),
          ),
          const SizedBox(height: 18),
          ActivityPeriodSelector(
            selected: state.period,
            onChanged: (period) =>
                context.read<ActivityBloc>().add(ActivityPeriodChanged(period)),
          ),
          const SizedBox(height: 20),
          DashboardBalanceCard(
            summary: summary,
            period: state.period,
            isVisible: _isBalanceVisible,
            onVisibilityChanged: () =>
                setState(() => _isBalanceVisible = !_isBalanceVisible),
          ),
          if (_goalsFuture != null) ...[
            const SizedBox(height: 14),
            FutureBuilder<List<DriverGoal>>(
              future: _goalsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(height: 4);
                }
                if (snapshot.hasError) {
                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: const Icon(Icons.flag_outlined),
                      title: const Text('Não foi possível carregar as metas'),
                      trailing: IconButton(
                        tooltip: 'Tentar novamente',
                        onPressed: () =>
                            setState(() => _goalsFuture = _loadGoals()),
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  );
                }
                final period = switch (state.period) {
                  ActivityPeriod.today => GoalPeriod.day,
                  ActivityPeriod.week => GoalPeriod.week,
                  ActivityPeriod.month => GoalPeriod.month,
                };
                DriverGoal? goal;
                for (final item in snapshot.data ?? const <DriverGoal>[]) {
                  if (item.period == period) goal = item;
                }
                return goal == null
                    ? Card(
                        color: Colors.white,
                        child: ListTile(
                          leading: const Icon(Icons.flag_outlined),
                          title: Text(
                            'Defina uma meta ${period.label.toLowerCase()}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _openGoalSettings,
                        ),
                      )
                    : GoalProgressCard(
                        goal: goal,
                        balanceCents: summary.netCents,
                      );
              },
            ),
          ],
          const SizedBox(height: 24),
          DashboardOverview(summary: summary),
          const SizedBox(height: 16),
          DashboardPerformanceMetrics(summary: summary),
          const SizedBox(height: 24),
          RecentActivitiesHeader(
            count: summary.activities.length,
            onViewAll: () => context.go(AppRoutes.history),
          ),
          const SizedBox(height: 12),
          if (summary.activities.isEmpty)
            const _EmptyActivities()
          else
            ...summary.activities
                .take(3)
                .map(
                  (activity) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ActivityTile(
                      activity: activity,
                      onTap: () => context.push(
                        AppRoutes.activityDetailsPath(activity.id),
                      ),
                    ),
                  ),
                ),
          if (summary.activities.isNotEmpty) ...[
            const SizedBox(height: 18),
            _QuickTip(
              message: 'Registre corridas e despesas para acompanhar seu resultado real.',
              theme: theme,
            ),
          ],
          const SizedBox(height: 88),
        ],
      ),
    );
  }

  void _navigateToTab(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(AppRoutes.dashboard);
      case 1:
        context.go(AppRoutes.history);
      case 2:
        context.go(AppRoutes.profile);
    }
  }
}

class _DashboardLoadError extends StatelessWidget {
  const _DashboardLoadError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () =>
                  context.read<ActivityBloc>().add(const ActivitiesStarted()),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyActivities extends StatelessWidget {
  const _EmptyActivities();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4E7E5)),
      ),
      child: const Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 32, color: Color(0xFF006C4C)),
          SizedBox(height: 8),
          Text(
            'Ainda não há lançamentos neste período.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF404943)),
          ),
        ],
      ),
    );
  }
}

class _QuickTip extends StatelessWidget {
  const _QuickTip({required this.message, required this.theme});

  final String message;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE1E5E2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFF0277BD)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFF404943),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
