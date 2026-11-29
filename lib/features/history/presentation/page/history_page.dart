import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/core/widgets/dashboard_bottom_navigation_bar.dart';
import 'package:renda_na_rota/core/routes/app_routes.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/domain/enum/activity_period.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_tile.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HISTÓRICO FINANCEIRO',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: Color(0xFF006C4C),
              ),
            ),
            Text(
              'Minhas corridas e gastos',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF191C1A),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Copiar resumo',
            onPressed: () => _copySummary(context),
            icon: const Icon(Icons.file_download_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<ActivityBloc, ActivityState>(
          builder: (context, state) {
            if (state.loadStatus == ActivityLoadStatus.loading ||
                state.loadStatus == ActivityLoadStatus.initial) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.loadStatus == ActivityLoadStatus.failure) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    state.failure?.message ??
                        'Não foi possível carregar o histórico.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final activities = _filterActivities(
              state.activities,
              state.filter,
            );
            return Column(
              children: [
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: ActivityFilter.values
                        .map(
                          (filter) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              selected: state.filter == filter,
                              label: Text(_filterLabel(filter)),
                              onSelected: (_) => context
                                  .read<ActivityBloc>()
                                  .add(ActivityFilterChanged(filter)),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: _SummaryBanner(activities: activities),
                ),
                Expanded(
                  child: activities.isEmpty
                      ? const Center(
                          child: Text('Nenhum lançamento para este filtro.'),
                        )
                      : _GroupedActivityList(activities: activities),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Adicionar lançamento',
        onPressed: () => context.push(AppRoutes.newActivity),
        backgroundColor: const Color(0xFF004D36),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: DashboardBottomNavigationBar(
        selectedIndex: 1,
        onSelected: (index) => _navigateToTab(context, index),
      ),
    );
  }

  List<DriverActivity> _filterActivities(
    List<DriverActivity> activities,
    ActivityFilter filter,
  ) {
    return activities
        .where((activity) {
          switch (filter) {
            case ActivityFilter.all:
              return true;
            case ActivityFilter.uber:
              return activity.category.toLowerCase().contains('uber');
            case ActivityFilter.ninetyNine:
              return activity.category.toLowerCase().contains('99');
            case ActivityFilter.income:
              return activity.kind == ActivityKind.trip;
            case ActivityFilter.expenses:
              return activity.kind == ActivityKind.expense;
            case ActivityFilter.fuel:
              return activity.category.toLowerCase().contains('combustível');
          }
        })
        .toList(growable: false);
  }

  String _filterLabel(ActivityFilter filter) => switch (filter) {
    ActivityFilter.all => 'Todos',
    ActivityFilter.uber => 'Uber',
    ActivityFilter.ninetyNine => '99',
    ActivityFilter.income => 'Ganhos',
    ActivityFilter.expenses => 'Despesas',
    ActivityFilter.fuel => 'Combustível',
  };

  void _copySummary(BuildContext context) {
    final activities = context.read<ActivityBloc>().state.activities;
    final total = activities.fold<int>(
      0,
      (sum, activity) => sum + activity.netCents,
    );
    Clipboard.setData(
      ClipboardData(
        text:
            'Renda na Rota: ${activities.length} lançamentos, saldo líquido ${formatCurrencyCents(total)}',
      ),
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Resumo copiado.')));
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

class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({required this.activities});

  final List<DriverActivity> activities;

  @override
  Widget build(BuildContext context) {
    final net = activities.fold<int>(
      0,
      (total, activity) => total + activity.netCents,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3EDE6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Saldo líquido filtrado',
                style: TextStyle(fontSize: 11, color: Color(0xFF707973)),
              ),
              Text(
                formatCurrencyCents(net),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          Text(
            '${activities.length} registros',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF006C4C),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupedActivityList extends StatelessWidget {
  const _GroupedActivityList({required this.activities});

  final List<DriverActivity> activities;

  @override
  Widget build(BuildContext context) {
    final groups = <DateTime, List<DriverActivity>>{};
    for (final activity in activities) {
      final date = DateTime(
        activity.occurredAt.year,
        activity.occurredAt.month,
        activity.occurredAt.day,
      );
      groups.putIfAbsent(date, () => []).add(activity);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      children: [
        for (final entry in groups.entries) ...[
          _DateSectionHeader(date: entry.key, activities: entry.value),
          const SizedBox(height: 10),
          for (final activity in entry.value) ...[
            ActivityTile(
              activity: activity,
              onTap: () =>
                  context.push(AppRoutes.activityDetailsPath(activity.id)),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _DateSectionHeader extends StatelessWidget {
  const _DateSectionHeader({required this.date, required this.activities});

  final DateTime date;
  final List<DriverActivity> activities;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final label = _isSameDate(date, today)
        ? 'HOJE'
        : _isSameDate(date, yesterday)
        ? 'ONTEM'
        : formatActivityDate(date);
    final net = activities.fold<int>(
      0,
      (total, activity) => total + activity.netCents,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: Color(0xFF707973),
          ),
        ),
        Text(
          'Líquido: ${formatCurrencyCents(net)}',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF006C4C),
          ),
        ),
      ],
    );
  }

  bool _isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
