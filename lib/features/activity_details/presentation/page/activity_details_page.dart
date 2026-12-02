import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/core/routes/app_routes.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';

class ActivityDetailsPage extends StatelessWidget {
  const ActivityDetailsPage({required this.activityId, super.key});

  final String activityId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActivityBloc, ActivityState>(
      builder: (context, state) {
        DriverActivity? activity;
        for (final item in state.activities) {
          if (item.id == activityId) {
            activity = item;
            break;
          }
        }
        if (activity == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detalhes do lançamento')),
            body: Center(
              child: state.loadStatus == ActivityLoadStatus.loading
                  ? const CircularProgressIndicator()
                  : const Text('Lançamento não encontrado.'),
            ),
          );
        }
        return _ActivityDetailsContent(activity: activity);
      },
    );
  }
}

class _ActivityDetailsContent extends StatelessWidget {
  const _ActivityDetailsContent({required this.activity});

  final DriverActivity activity;

  bool get _isTrip => activity.kind == ActivityKind.trip;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ActivityBloc, ActivityState>(
      listenWhen: (previous, current) =>
          previous.mutationStatus != current.mutationStatus,
      listener: (context, state) {
        if (state.mutationStatus == ActivityMutationStatus.success &&
            state.mutationType == ActivityMutationType.delete) {
          context.pop();
        } else if (state.mutationStatus == ActivityMutationStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.mutationFailure?.message ??
                    'Não foi possível excluir o lançamento.',
              ),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(_isTrip ? 'Detalhes da corrida' : 'Detalhes da despesa'),
          backgroundColor: Theme.of(context).colorScheme.surface,
          actions: [
            IconButton(
              tooltip: 'Copiar resumo',
              onPressed: () => _copyDetails(context),
              icon: const Icon(Icons.share_outlined),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _MainActivityCard(activity: activity),
              const SizedBox(height: 18),
              if (_isTrip) ...[
                _RouteCard(activity: activity),
                const SizedBox(height: 18),
                _FinancialBreakdown(activity: activity),
                const SizedBox(height: 18),
              ],
              _DetailsCard(activity: activity),
              const SizedBox(height: 24),
              BlocBuilder<ActivityBloc, ActivityState>(
                builder: (context, state) {
                  final isBusy =
                      state.mutationStatus == ActivityMutationStatus.loading;
                  return Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: isBusy
                              ? null
                              : () => context.push(
                                  AppRoutes.editActivityPath(activity.id),
                                ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFE7EBE8),
                            foregroundColor: const Color(0xFF004D36),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: const Icon(Icons.edit_rounded),
                          label: const Text('Editar lançamento'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: isBusy
                              ? null
                              : () => _confirmDelete(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFB3261E),
                            backgroundColor: const Color(0xFFFFDAD6),
                            side: BorderSide.none,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Excluir lançamento'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir lançamento?'),
        content: const Text('Esta ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<ActivityBloc>().add(ActivityDeleted(activity.id));
    }
  }

  void _copyDetails(BuildContext context) {
    Clipboard.setData(
      ClipboardData(
        text:
            '${activity.title} • ${formatActivityDate(activity.occurredAt)} • ${formatCurrencyCents(activity.netCents)}',
      ),
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Resumo copiado.')));
  }
}

class _MainActivityCard extends StatelessWidget {
  const _MainActivityCard({required this.activity});

  final DriverActivity activity;

  @override
  Widget build(BuildContext context) {
    final isTrip = activity.kind == ActivityKind.trip;
    final amountColor = activity.netCents < 0
        ? const Color(0xFFB3261E)
        : const Color(0xFF005138);
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F0),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFE6EAE7),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              isTrip ? '✓  Ganho registrado' : '✓  Despesa registrada',
              style: const TextStyle(
                color: Color(0xFF315C49),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '${activity.netCents < 0 ? '−' : '+'} ${formatCurrencyCents(activity.netCents.abs())}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w900,
              color: amountColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${activity.category}  •  ${activity.title}',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            '${formatActivityDate(activity.occurredAt)} às ${formatActivityTime(activity.occurredAt)}',
            style: const TextStyle(color: Color(0xFF56645C)),
          ),
          if (isTrip) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _HeroMetric(
                      label: 'Valor / km',
                      value: activity.distanceKm == 0
                          ? '—'
                          : '${formatCurrencyCents((activity.netCents / activity.distanceKm).round())}/km',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 38,
                    color: const Color(0xFFDCE1DE),
                  ),
                  Expanded(
                    child: _HeroMetric(
                      label: 'Lucro / hora',
                      value: activity.durationMinutes == 0
                          ? '—'
                          : '${formatCurrencyCents((activity.netCents * 60 / activity.durationMinutes).round())}/h',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        style: const TextStyle(color: Color(0xFF56645C), fontSize: 12),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: Color(0xFF005138),
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    ],
  );
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.activity});

  final DriverActivity activity;

  @override
  Widget build(BuildContext context) {
    if (activity.origin.isEmpty && activity.destination.isEmpty) {
      return const SizedBox.shrink();
    }
    return _DetailSection(
      title: 'TRAJETO',
      children: [
        if (activity.origin.isNotEmpty)
          _DetailRow(label: 'Origem', value: activity.origin),
        if (activity.destination.isNotEmpty)
          _DetailRow(label: 'Destino', value: activity.destination),
      ],
    );
  }
}

class _FinancialBreakdown extends StatelessWidget {
  const _FinancialBreakdown({required this.activity});

  final DriverActivity activity;

  @override
  Widget build(BuildContext context) {
    return _DetailSection(
      title: 'DEMONSTRATIVO FINANCEIRO',
      children: [
        _DetailRow(
          label: 'Valor bruto',
          value: formatCurrencyCents(activity.amountCents),
        ),
        _DetailRow(
          label: 'Taxa da plataforma',
          value: '− ${formatCurrencyCents(activity.platformFeeCents)}',
        ),
        _DetailRow(
          label: 'Combustível estimado',
          value: '− ${formatCurrencyCents(activity.fuelCostCents)}',
        ),
        _DetailRow(
          label: 'Saldo líquido estimado',
          value: formatCurrencyCents(activity.netCents),
          emphasize: true,
        ),
      ],
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.activity});

  final DriverActivity activity;

  @override
  Widget build(BuildContext context) {
    return _DetailSection(
      title: 'INFORMAÇÕES',
      children: [
        _DetailRow(label: 'Categoria', value: activity.category),
        _DetailRow(
          label: 'Data',
          value:
              '${formatActivityDate(activity.occurredAt)} • ${formatActivityTime(activity.occurredAt)}',
        ),
        if (activity.note.isNotEmpty)
          _DetailRow(label: 'Observação', value: activity.note),
      ],
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE4E7E5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: Color(0xFF707973),
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF707973), fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: emphasize
                    ? const Color(0xFF006C4C)
                    : const Color(0xFF191C1A),
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
