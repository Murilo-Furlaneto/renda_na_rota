import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/features/dashboard/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:renda_na_rota/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:renda_na_rota/features/dashboard/presentation/bloc/dashboard_state.dart';

class ActivityFormPage extends StatefulWidget {
  const ActivityFormPage({this.activityId, super.key});

  final String? activityId;

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _feeController = TextEditingController();
  final _fuelController = TextEditingController();
  final _distanceController = TextEditingController();
  final _durationController = TextEditingController();
  final _originController = TextEditingController();
  final _destinationController = TextEditingController();
  final _noteController = TextEditingController();
  ActivityKind _kind = ActivityKind.trip;
  String _category = 'Uber';
  DateTime _occurredAt = DateTime.now();
  bool _initialized = false;

  bool get _isTrip => _kind == ActivityKind.trip;
  bool _controllersLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<DashboardBloc>().add(const DashboardMutationFeedbackCleared());
  }

  DriverActivity? _findActivity(DashboardState state) {
    final id = widget.activityId;
    if (id == null) return null;
    for (final activity in state.activities) {
      if (activity.id == id) return activity;
    }
    return null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _feeController.dispose();
    _fuelController.dispose();
    _distanceController.dispose();
    _durationController.dispose();
    _originController.dispose();
    _destinationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashboardState = context.watch<DashboardBloc>().state;
    final existing = _findActivity(dashboardState);
    if (existing != null && !_controllersLoaded) {
      _loadActivity(existing);
    }
    if (widget.activityId != null && existing == null) {
      if (dashboardState.loadStatus == DashboardLoadStatus.loading ||
          dashboardState.loadStatus == DashboardLoadStatus.initial) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Lançamento')),
        body: const Center(child: Text('Lançamento não encontrado.')),
      );
    }

    return BlocListener<DashboardBloc, DashboardState>(
      listenWhen: (previous, current) =>
          previous.mutationStatus != current.mutationStatus,
      listener: (context, state) {
        if (state.mutationStatus == DashboardMutationStatus.success) {
          context.pop();
        } else if (state.mutationStatus == DashboardMutationStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.mutationFailure?.message ??
                    'Não foi possível salvar o lançamento.',
              ),
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF2FCF5),
        appBar: AppBar(
          title: Text(
            existing == null ? 'Novo lançamento' : 'Editar lançamento',
          ),
          backgroundColor: const Color(0xFFF2FCF5),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<ActivityKind>(
                    segments: const [
                      ButtonSegment(
                        value: ActivityKind.trip,
                        label: Text('Corrida'),
                        icon: Icon(Icons.directions_car_outlined),
                      ),
                      ButtonSegment(
                        value: ActivityKind.expense,
                        label: Text('Despesa'),
                        icon: Icon(Icons.receipt_long_outlined),
                      ),
                    ],
                    selected: {_kind},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _kind = selection.first;
                        _category = _isTrip ? 'Uber' : 'Combustível';
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Descrição',
                      hintText: 'Ex.: Corrida UberX ou abastecimento',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe uma descrição.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: InputDecoration(
                      labelText: _isTrip ? 'Plataforma' : 'Categoria',
                      border: const OutlineInputBorder(),
                    ),
                    items:
                        (_isTrip
                                ? const ['Uber', '99', 'Outra plataforma']
                                : const [
                                    'Combustível',
                                    'Alimentação',
                                    'Manutenção',
                                    'Outro',
                                  ])
                            .map(
                              (value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ),
                            )
                            .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) setState(() => _category = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  _moneyField(
                    controller: _amountController,
                    label: _isTrip
                        ? 'Valor bruto (R\$)'
                        : 'Valor da despesa (R\$)',
                    required: true,
                  ),
                  if (_isTrip) ...[
                    const SizedBox(height: 16),
                    _moneyField(
                      controller: _feeController,
                      label: 'Taxa da plataforma (R\$)',
                    ),
                    const SizedBox(height: 16),
                    _moneyField(
                      controller: _fuelController,
                      label: 'Combustível estimado (R\$)',
                    ),
                    const SizedBox(height: 16),
                    _numberField(
                      controller: _distanceController,
                      label: 'Distância (km)',
                      decimal: true,
                    ),
                    const SizedBox(height: 16),
                    _numberField(
                      controller: _durationController,
                      label: 'Duração (minutos)',
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _originController,
                      decoration: const InputDecoration(
                        labelText: 'Origem (opcional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _destinationController,
                      decoration: const InputDecoration(
                        labelText: 'Destino (opcional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Observação (opcional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _chooseDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      'Data: ${MaterialLocalizations.of(context).formatMediumDate(_occurredAt)}',
                    ),
                  ),
                  const SizedBox(height: 24),
                  BlocBuilder<DashboardBloc, DashboardState>(
                    buildWhen: (previous, current) =>
                        previous.mutationStatus != current.mutationStatus,
                    builder: (context, state) {
                      final isSaving =
                          state.mutationStatus ==
                          DashboardMutationStatus.loading;
                      return FilledButton(
                        onPressed: isSaving ? null : _submit,
                        child: isSaving
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                existing == null
                                    ? 'Salvar lançamento'
                                    : 'Salvar alterações',
                              ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _moneyField({
    required TextEditingController controller,
    required String label,
    bool required = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(
        labelText: label,
        prefixText: 'R\$ ',
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (!required && (value == null || value.trim().isEmpty)) return null;
        final cents = _parseCents(value ?? '');
        if (cents == null || cents < 0 || (required && cents == 0)) {
          return 'Informe um valor válido.';
        }
        return null;
      },
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    bool decimal = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
        ),
      ],
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return null;
        final parsed = double.tryParse(value.replaceAll(',', '.'));
        if (parsed == null || parsed < 0) return 'Informe um valor válido.';
        return null;
      },
    );
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) {
      setState(() {
        _occurredAt = DateTime(
          selected.year,
          selected.month,
          selected.day,
          _occurredAt.hour,
          _occurredAt.minute,
        );
      });
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final existing = _findActivity(context.read<DashboardBloc>().state);
    final amountCents = _parseCents(_amountController.text)!;
    final activity = DriverActivity(
      id: existing?.id ?? '',
      kind: _kind,
      title: _titleController.text.trim(),
      category: _category,
      occurredAt: _occurredAt,
      amountCents: amountCents,
      platformFeeCents: _isTrip ? _parseCents(_feeController.text) ?? 0 : 0,
      fuelCostCents: _isTrip ? _parseCents(_fuelController.text) ?? 0 : 0,
      distanceKm: _isTrip
          ? double.tryParse(_distanceController.text.replaceAll(',', '.')) ?? 0
          : 0,
      durationMinutes: _isTrip
          ? int.tryParse(_durationController.text) ?? 0
          : 0,
      origin: _isTrip ? _originController.text.trim() : '',
      destination: _isTrip ? _destinationController.text.trim() : '',
      note: _noteController.text.trim(),
    );
    context.read<DashboardBloc>().add(DashboardActivitySaved(activity));
  }

  int? _parseCents(String input) {
    var normalized = input.trim();
    if (normalized.isEmpty) return null;
    if (normalized.contains(',')) {
      normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
    }
    final amount = double.tryParse(normalized);
    if (amount == null || !amount.isFinite) return null;
    return (amount * 100).round();
  }

  String _amountText(int cents) => (cents / 100).toStringAsFixed(2);

  void _loadActivity(DriverActivity activity) {
    _controllersLoaded = true;
    _kind = activity.kind;
    _category = activity.category;
    _occurredAt = activity.occurredAt;
    _titleController.text = activity.title;
    _amountController.text = _amountText(activity.amountCents);
    _feeController.text = _amountText(activity.platformFeeCents);
    _fuelController.text = _amountText(activity.fuelCostCents);
    _distanceController.text = activity.distanceKm == 0
        ? ''
        : activity.distanceKm.toString();
    _durationController.text = activity.durationMinutes == 0
        ? ''
        : activity.durationMinutes.toString();
    _originController.text = activity.origin;
    _destinationController.text = activity.destination;
    _noteController.text = activity.note;
  }
}
