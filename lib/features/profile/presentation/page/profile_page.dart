import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/core/widgets/dashboard_bottom_navigation_bar.dart';
import 'package:renda_na_rota/core/routes/app_routes.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_event.dart';
import 'package:renda_na_rota/features/auth/presentation/bloc/auth_state.dart';
import 'package:renda_na_rota/features/auth/domain/enum/auth_operation.dart';
import 'package:renda_na_rota/features/auth/domain/enum/auth_status.dart';
import 'package:renda_na_rota/features/activities/domain/entity/activity_summary.dart';
import 'package:renda_na_rota/features/activities/domain/enum/activity_period.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.operation == AuthOperation.signOut &&
          (current.status == AuthStatus.success ||
              current.status == AuthStatus.failure),
      listener: (context, state) {
        if (state.status == AuthStatus.success) {
          context.go(AppRoutes.login);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.failure?.message ?? 'Não foi possível sair da conta.',
              ),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(
          title: const Text('Meu perfil'),
          backgroundColor: Theme.of(context).colorScheme.surface,
        ),
        body: SafeArea(
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) =>
                BlocBuilder<ActivityBloc, ActivityState>(
                  builder: (context, dashboardState) {
                    final summary = ActivitySummary.fromActivities(
                      dashboardState.activities,
                      ActivityPeriod.month,
                    );
                    return ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        _DriverCard(
                          name: authState.user?.name ?? '',
                          email: authState.user?.email ?? '',
                        ),
                        const SizedBox(height: 18),
                        _MonthlyStats(summary: summary),
                        const SizedBox(height: 24),
                        const Text(
                          'CONTA & AJUDA',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: Color(0xFF707973),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          color: Colors.white,
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.lock_reset_outlined),
                                title: const Text('Redefinir senha'),
                                subtitle: const Text(
                                  'Enviar instruções para seu e-mail',
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                ),
                                onTap: () =>
                                    context.push(AppRoutes.forgotPassword),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'FERRAMENTAS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: Color(0xFF707973),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          color: Colors.white,
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.bar_chart_rounded),
                                title: const Text('Relatórios por período'),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: () => context.push(AppRoutes.reports),
                              ),
                              ListTile(
                                leading: const Icon(Icons.flag_outlined),
                                title: const Text('Metas de saldo'),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: () => context.push(AppRoutes.goals),
                              ),
                              ListTile(
                                leading: const Icon(Icons.tune_rounded),
                                title: const Text('Plataformas e categorias'),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: () => context.push(AppRoutes.customOptions),
                              ),
                              ListTile(
                                leading: const Icon(Icons.directions_car_outlined),
                                title: const Text('Veículos'),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: () => context.push(AppRoutes.vehicles),
                              ),
                              ListTile(
                                leading: const Icon(Icons.event_repeat_rounded),
                                title: const Text('Despesas recorrentes'),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: () => context.push(AppRoutes.recurringExpenses),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, state) {
                            final isSigningOut = state.isLoadingFor(
                              AuthOperation.signOut,
                            );
                            return OutlinedButton.icon(
                              onPressed: isSigningOut
                                  ? null
                                  : () => _confirmSignOut(context),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                                foregroundColor: const Color(0xFFD32F2F),
                                side: const BorderSide(
                                  color: Color(0xFFFFCDD2),
                                ),
                              ),
                              icon: isSigningOut
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.logout_rounded),
                              label: Text(
                                isSigningOut ? 'Saindo...' : 'Sair da conta',
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 28),
                        const Center(
                          child: Text(
                            'Renda na Rota',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF707973),
                            ),
                          ),
                        ),
                        const SizedBox(height: 90),
                      ],
                    );
                  },
                ),
          ),
        ),
        bottomNavigationBar: DashboardBottomNavigationBar(
          selectedIndex: 2,
          onSelected: (index) {
            switch (index) {
              case 0:
                context.go(AppRoutes.dashboard);
              case 1:
                context.go(AppRoutes.history);
              case 2:
                context.go(AppRoutes.profile);
            }
          },
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Deseja realmente sair?'),
        content: const Text(
          'Seus lançamentos continuarão salvos na sua conta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<AuthBloc>().add(const AuthSignOutRequested());
    }
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({required this.name, required this.email});

  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    final displayName = name.trim().isEmpty ? 'Motorista' : name.trim();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE3EDE6)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 32,
            backgroundColor: Color(0xFFD4E8DC),
            child: Icon(Icons.person, size: 38, color: Color(0xFF006C4C)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF707973),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyStats extends StatelessWidget {
  const _MonthlyStats({required this.summary});

  final ActivitySummary summary;

  @override
  Widget build(BuildContext context) {
    final activeDays = summary.activities
        .map(
          (activity) => DateTime(
            activity.occurredAt.year,
            activity.occurredAt.month,
            activity.occurredAt.day,
          ),
        )
        .toSet()
        .length;
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            title: 'Saldo líquido no mês',
            value: formatCurrencyCents(summary.netCents),
            subtitle: '${summary.activities.length} lançamentos',
            icon: Icons.account_balance_wallet_outlined,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            title: 'Dias com atividade',
            value: '$activeDays',
            subtitle: 'Neste mês',
            icon: Icons.calendar_today_rounded,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3EDE6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF006C4C)),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 11, color: Color(0xFF707973)),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10, color: Color(0xFF707973)),
          ),
        ],
      ),
    );
  }
}
