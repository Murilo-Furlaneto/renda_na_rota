import 'package:flutter/material.dart';
import 'package:renda_na_rota/features/dashboard/domain/entity/activity_summary.dart';
import 'package:renda_na_rota/features/dashboard/domain/enum/dashboard_period.dart';
import 'package:renda_na_rota/features/dashboard/presentation/components/activity_formatters.dart';

class DashboardAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DashboardAppBar({required this.onProfileTap, super.key});

  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      backgroundColor: const Color(0xFFF2FCF5),
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFF006C4C).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.alt_route_rounded,
              color: Color(0xFF006C4C),
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RENDA NA ROTA',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  fontSize: 10,
                  color: const Color(0xFF006C4C),
                ),
              ),
              Text(
                'Painel principal',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF191C1A),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Perfil',
          onPressed: onProfileTap,
          icon: const Icon(Icons.person_outline_rounded),
          color: const Color(0xFF191C1A),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class DashboardPeriodSelector extends StatelessWidget {
  const DashboardPeriodSelector({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final DashboardPeriod selected;
  final ValueChanged<DashboardPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = {
      DashboardPeriod.today: 'Hoje',
      DashboardPeriod.week: 'Semana',
      DashboardPeriod.month: 'Mês',
    };
    return SegmentedButton<DashboardPeriod>(
      segments: DashboardPeriod.values
          .map(
            (period) =>
                ButtonSegment(value: period, label: Text(labels[period]!)),
          )
          .toList(growable: false),
      selected: {selected},
      onSelectionChanged: (selection) => onChanged(selection.first),
      showSelectedIcon: false,
    );
  }
}

class DashboardBalanceCard extends StatelessWidget {
  const DashboardBalanceCard({
    required this.summary,
    required this.period,
    required this.isVisible,
    required this.onVisibilityChanged,
    super.key,
  });

  final ActivitySummary summary;
  final DashboardPeriod period;
  final bool isVisible;
  final VoidCallback onVisibilityChanged;

  @override
  Widget build(BuildContext context) {
    final label = switch (period) {
      DashboardPeriod.today => 'Saldo líquido de hoje',
      DashboardPeriod.week => 'Saldo líquido da semana',
      DashboardPeriod.month => 'Saldo líquido do mês',
    };
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF004D36),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF004D36).withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Color(0xFF8CF8C4),
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                tooltip: isVisible ? 'Ocultar saldo' : 'Mostrar saldo',
                onPressed: onVisibilityChanged,
                icon: Icon(
                  isVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.white70,
                  size: 20,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isVisible ? formatCurrencyCents(summary.netCents) : '••••••••',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${summary.activities.length} lançamentos no período',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class DashboardOverview extends StatelessWidget {
  const DashboardOverview({required this.summary, super.key});

  final ActivitySummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Visão geral',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF191C1A),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _OverviewCard(
                title: 'Ganhos brutos',
                amount: formatCurrencyCents(summary.grossCents),
                detail: '${summary.tripCount} corridas',
                icon: Icons.directions_car_outlined,
                iconColor: const Color(0xFF006C4C),
                iconBackground: const Color(0xFFD4E8DC),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _OverviewCard(
                title: 'Despesas',
                amount: formatCurrencyCents(summary.expenseCents),
                detail: 'Lançamentos registrados',
                icon: Icons.receipt_long_outlined,
                iconColor: const Color(0xFFD32F2F),
                iconBackground: const Color(0xFFFFEBEE),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.amount,
    required this.detail,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });

  final String title;
  final String amount;
  final String detail;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3EDE6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF404943),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconBackground,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF191C1A),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF707973),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardPerformanceMetrics extends StatelessWidget {
  const DashboardPerformanceMetrics({required this.summary, super.key});

  final ActivitySummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE3EDE6)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _PerformanceMetric(
              icon: Icons.speed_rounded,
              title: 'Renda por hora',
              value: summary.durationMinutes == 0
                  ? '—'
                  : '${formatCurrencyCents(summary.netPerHour.round())}/h',
              background: const Color(0xFFD6F5FF),
              color: const Color(0xFF0277BD),
            ),
          ),
          Container(
            height: 34,
            width: 1,
            color: const Color(0xFFE3EDE6),
            margin: const EdgeInsets.symmetric(horizontal: 10),
          ),
          Expanded(
            child: _PerformanceMetric(
              icon: Icons.route_rounded,
              title: 'Distância',
              value: '${summary.distanceKm.toStringAsFixed(1)} km',
              background: const Color(0xFFE8F5E9),
              color: const Color(0xFF2E7D32),
            ),
          ),
        ],
      ),
    );
  }
}

class _PerformanceMetric extends StatelessWidget {
  const _PerformanceMetric({
    required this.icon,
    required this.title,
    required this.value,
    required this.background,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 19),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFF404943)),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF191C1A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class RecentActivitiesHeader extends StatelessWidget {
  const RecentActivitiesHeader({
    required this.count,
    required this.onViewAll,
    super.key,
  });

  final int count;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            'Movimentações recentes ($count)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF191C1A),
            ),
          ),
        ),
        TextButton(onPressed: onViewAll, child: const Text('Ver todas')),
      ],
    );
  }
}

class DashboardBottomNavigationBar extends StatelessWidget {
  const DashboardBottomNavigationBar({
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selectedIndex,
      backgroundColor: const Color(0xFFF2FCF5),
      indicatorColor: const Color(0xFFD4E8DC),
      onDestinationSelected: onSelected,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.grid_view_rounded),
          label: 'Início',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          label: 'Histórico',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          label: 'Perfil',
        ),
      ],
    );
  }
}
