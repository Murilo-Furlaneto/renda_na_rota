import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/core/routes/app_routes.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';
import 'package:renda_na_rota/features/reports/domain/period_report.dart';
import 'package:renda_na_rota/features/vehicles/domain/driver_vehicle.dart';
import 'package:renda_na_rota/features/vehicles/domain/vehicle_repository.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late DateTime _start;
  late DateTime _end;
  ReportKind _kind = ReportKind.all;
  String? _category;
  String? _vehicleFilter;
  List<DriverVehicle> _vehicles = const [];
  String? _vehicleError;

  static const _allVehicles = '__all__';
  static const _noVehicle = '__none__';

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _start = today.subtract(const Duration(days: 6));
    _end = today;
    _loadVehicles();
  }

  Future<void> _loadVehicles() async {
    if (!getIt.isRegistered<VehicleRepository>()) return;
    final result = await getIt<VehicleRepository>().getVehicles();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() => _vehicleError = failure.message),
      (vehicles) => setState(() {
        _vehicles = vehicles;
        _vehicleError = null;
      }),
    );
  }

  Future<void> _pickDate({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        _start = selected;
      } else {
        _end = selected;
      }
    });
  }

  void _setRange(DateTime start, DateTime end) => setState(() {
    _start = DateUtils.dateOnly(start);
    _end = DateUtils.dateOnly(end);
  });

  String get _dateRangeLabel =>
      '${formatActivityDate(_start)} – ${formatActivityDate(_end)}';

  ReportFilters get _filters => ReportFilters(
    start: _start,
    end: _end,
    kind: _kind,
    category: _category,
    vehicleId: switch (_vehicleFilter) {
      null || _allVehicles => null,
      _noVehicle => '',
      final id => id,
    },
  );

  Future<void> _exportCsv(PeriodReport report) async {
    final rows = <List<String>>[
      [
        'Data',
        'Tipo',
        'Categoria',
        'Veículo',
        'Descrição',
        'Bruto',
        'Taxa',
        'Combustível',
        'Despesa',
        'Saldo',
        'Distância km',
        'Duração min',
      ],
      for (final activity in report.activities)
        [
          '${formatActivityDate(activity.occurredAt)} ${formatActivityTime(activity.occurredAt)}',
          activity.kind == ActivityKind.trip ? 'Corrida' : 'Despesa',
          activity.category,
          activity.vehicleNameSnapshot ??
              (activity.vehicleId == null ? 'Sem veículo' : 'Veículo'),
          activity.title,
          formatCurrencyCents(
            activity.kind == ActivityKind.trip ? activity.amountCents : 0,
          ),
          formatCurrencyCents(activity.platformFeeCents),
          formatCurrencyCents(activity.fuelCostCents),
          formatCurrencyCents(
            activity.kind == ActivityKind.expense ? activity.amountCents : 0,
          ),
          formatCurrencyCents(activity.netCents),
          activity.distanceKm.toStringAsFixed(1).replaceAll('.', ','),
          activity.durationMinutes.toString(),
        ],
    ];
    final content = rows.map((row) => row.map(_csvCell).join(';')).join('\r\n');
    final now = DateTime.now();
    final fileDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    try {
      final path = await FlutterFileDialog.saveFile(
        params: SaveFileDialogParams(
          data: Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(content)]),
          fileName: 'relatorio_renda_na_rota_$fileDate.csv',
          mimeTypesFilter: const ['text/csv', 'text/plain'],
        ),
      );
      if (!mounted || path == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório CSV salvo no dispositivo.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível salvar o CSV.')),
      );
    }
  }

  String _csvCell(String value) => '"${value.replaceAll('"', '""')}"';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Relatórios'),
      actions: [
        IconButton(
          tooltip: 'Configurar metas',
          onPressed: () => context.push(AppRoutes.goals),
          icon: const Icon(Icons.flag_outlined),
        ),
      ],
    ),
    body: BlocBuilder<ActivityBloc, ActivityState>(
      builder: (context, state) {
        if (state.loadStatus == ActivityLoadStatus.loading ||
            state.loadStatus == ActivityLoadStatus.initial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.loadStatus == ActivityLoadStatus.failure) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  state.failure?.message ??
                      'Não foi possível carregar os lançamentos.',
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => context.read<ActivityBloc>().add(
                    const ActivitiesRetryRequested(),
                  ),
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          );
        }
        final validation = _filters.validationError;
        PeriodReport? report;
        if (validation == null) {
          report = calculatePeriodReport(
            activities: state.activities,
            filters: _filters,
          );
        }
        final categories =
            state.activities
                .map((activity) => activity.category)
                .toSet()
                .toList()
              ..sort();
        final categoryValue = categories.contains(_category) ? _category : null;
        final selectableVehicles = _vehicles;
        final maxBar =
            report?.days.fold<int>(
              1,
              (maximum, day) =>
                  maximum > day.netCents.abs() ? maximum : day.netCents.abs(),
            ) ??
            1;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () {
                    final today = DateUtils.dateOnly(DateTime.now());
                    _setRange(today.subtract(const Duration(days: 6)), today);
                  },
                  child: const Text('7 dias'),
                ),
                OutlinedButton(
                  onPressed: () {
                    final now = DateTime.now();
                    _setRange(
                      DateTime(now.year, now.month),
                      DateTime(now.year, now.month + 1, 0),
                    );
                  },
                  child: const Text('Mês atual'),
                ),
                OutlinedButton(
                  onPressed: () {
                    final now = DateTime.now();
                    _setRange(
                      DateTime(now.year, now.month - 1),
                      DateTime(now.year, now.month, 0),
                    );
                  },
                  child: const Text('Mês anterior'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(start: true),
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(formatActivityDate(_start)),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('até'),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(start: false),
                    icon: const Icon(Icons.event_outlined),
                    label: Text(formatActivityDate(_end)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ReportKind>(
              initialValue: _kind,
              decoration: const InputDecoration(
                labelText: 'Tipo de lançamento',
              ),
              items: const [
                DropdownMenuItem(value: ReportKind.all, child: Text('Todos')),
                DropdownMenuItem(
                  value: ReportKind.trips,
                  child: Text('Corridas'),
                ),
                DropdownMenuItem(
                  value: ReportKind.expenses,
                  child: Text('Despesas'),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _kind = value);
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              initialValue: categoryValue,
              decoration: const InputDecoration(
                labelText: 'Plataforma ou categoria',
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todas'),
                ),
                ...categories.map(
                  (category) => DropdownMenuItem<String?>(
                    value: category,
                    child: Text(category),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _category = value),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _vehicleFilter ?? _allVehicles,
              decoration: const InputDecoration(labelText: 'Veículo'),
              items: [
                const DropdownMenuItem(
                  value: _allVehicles,
                  child: Text('Todos os veículos'),
                ),
                const DropdownMenuItem(
                  value: _noVehicle,
                  child: Text('Sem veículo'),
                ),
                ...selectableVehicles.map(
                  (vehicle) => DropdownMenuItem(
                    value: vehicle.id,
                    child: Text(vehicle.name),
                  ),
                ),
              ],
              onChanged: (value) => setState(
                () => _vehicleFilter = value == _allVehicles ? null : value,
              ),
            ),
            if (_vehicleError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Filtro de veículos indisponível: $_vehicleError',
                  style: const TextStyle(color: Color(0xFFB3261E)),
                ),
              ),
            if (validation != null) ...[
              const SizedBox(height: 12),
              Text(
                validation,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ] else if (report != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _dateRangeLabel,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _exportCsv(report!),
                    tooltip: 'Exportar CSV',
                    icon: const Icon(Icons.download_outlined),
                  ),
                ],
              ),
              if (report.activities.isEmpty)
                const Card(
                  color: Colors.white,
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'Nenhum lançamento neste período e com esses filtros.',
                    ),
                  ),
                )
              else ...[
                _ReportSummary(report: report),
                const SizedBox(height: 14),
                Text(
                  'Saldo por dia',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final day in report.days)
                  _DayBar(day: day, maxAbsCents: maxBar),
              ],
            ],
          ],
        );
      },
    ),
  );
}

class _ReportSummary extends StatelessWidget {
  const _ReportSummary({required this.report});
  final PeriodReport report;
  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryLine(
            label: 'Ganhos brutos',
            value: formatCurrencyCents(report.grossCents),
          ),
          _SummaryLine(
            label: 'Taxas de plataforma',
            value: formatCurrencyCents(report.platformFeeCents),
          ),
          _SummaryLine(
            label: 'Combustível estimado',
            value: formatCurrencyCents(report.fuelCostCents),
          ),
          _SummaryLine(
            label: 'Despesas',
            value: formatCurrencyCents(report.expensesCents),
          ),
          const Divider(),
          _SummaryLine(
            label: 'Saldo líquido',
            value: formatCurrencyCents(report.netCents),
            bold: true,
          ),
          _SummaryLine(label: 'Corridas', value: '${report.tripCount}'),
          _SummaryLine(
            label: 'Distância / duração',
            value:
                '${report.distanceKm.toStringAsFixed(1)} km · ${report.durationMinutes} min',
          ),
        ],
      ),
    ),
  );
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.bold = false,
  });
  final String label;
  final String value;
  final bool bold;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.normal,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _DayBar extends StatelessWidget {
  const _DayBar({required this.day, required this.maxAbsCents});
  final ReportDay day;
  final int maxAbsCents;
  @override
  Widget build(BuildContext context) {
    final amount = formatCurrencyCents(day.netCents);
    final typeSummary =
        '${day.tripCount} corridas, ${day.expenseCount} despesas';
    return Semantics(
      label: '${formatActivityDate(day.date)}: $amount, $typeSummary',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            SizedBox(
              width: 78,
              child: Text(
                formatActivityDate(day.date),
                style: const TextStyle(fontSize: 11),
              ),
            ),
            Expanded(
              child: LinearProgressIndicator(
                value: day.netCents.abs() / maxAbsCents,
                minHeight: 8,
                backgroundColor: const Color(0xFFE9ECE9),
                color: day.netCents < 0
                    ? const Color(0xFFB3261E)
                    : const Color(0xFF006C4C),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 92,
              child: Text(
                amount,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
