import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';
import 'package:renda_na_rota/features/activity_form/presentation/components/activity_form_components.dart';

class ActivityFormPage extends StatefulWidget {
  const ActivityFormPage({this.activityId, super.key});

  final String? activityId;

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  static const _fuelCostCentsPerKilometer = 50;

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _feeController = TextEditingController();
  final _fuelRateController = TextEditingController();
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
  double get _distanceKm =>
      double.tryParse(_distanceController.text.replaceAll(',', '.')) ?? 0;
  int get _fuelRateCents =>
      _parseCents(_fuelRateController.text) ?? _fuelCostCentsPerKilometer;
  int get _fuelCostCents => (_distanceKm * _fuelRateCents).round();
  int get _amountCents => _parseCents(_amountController.text) ?? 0;
  int get _platformFeeCents => _parseCents(_feeController.text) ?? 0;
  int get _estimatedNetCents => _isTrip
      ? _amountCents - _platformFeeCents - _fuelCostCents
      : -_amountCents;
  bool _controllersLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<ActivityBloc>().add(const ActivityMutationFeedbackCleared());
  }

  DriverActivity? _findActivity(ActivityState state) {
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
    _fuelRateController.dispose();
    _distanceController.dispose();
    _durationController.dispose();
    _originController.dispose();
    _destinationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashboardState = context.watch<ActivityBloc>().state;
    final existing = _findActivity(dashboardState);
    if (existing != null && !_controllersLoaded) {
      _loadActivity(existing);
    }
    if (widget.activityId != null && existing == null) {
      if (dashboardState.loadStatus == ActivityLoadStatus.loading ||
          dashboardState.loadStatus == ActivityLoadStatus.initial) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Lançamento')),
        body: const Center(child: Text('Lançamento não encontrado.')),
      );
    }

    return BlocListener<ActivityBloc, ActivityState>(
      listenWhen: (previous, current) =>
          previous.mutationStatus != current.mutationStatus,
      listener: (context, state) {
        if (state.mutationStatus == ActivityMutationStatus.success) {
          context.pop();
        } else if (state.mutationStatus == ActivityMutationStatus.failure) {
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
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(
          title: Text(
            existing == null ? 'Adicionar Lançamento' : 'Editar Lançamento',
          ),
          backgroundColor: Theme.of(context).colorScheme.surface,
          leading: IconButton(
            tooltip: 'Fechar',
            onPressed: () => context.pop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ActivityKindSelector(
                          selected: _kind,
                          onChanged: (kind) {
                            setState(() {
                              _kind = kind;
                              _category = _isTrip ? 'Uber' : 'Combustível';
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        ActivityAmountField(
                          controller: _amountController,
                          isTrip: _isTrip,
                          hasPlatformFee: _platformFeeCents > 0,
                          onChanged: (_) => setState(() {}),
                          validator: _validateAmount,
                        ),
                        const SizedBox(height: 20),
                        ActivityCategorySelector(
                          isTrip: _isTrip,
                          selected: _category,
                          onSelected: (category) =>
                              setState(() => _category = category),
                        ),
                        if (_isTrip) ...[
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: _numberField(
                                  key: const ValueKey('activity-distance'),
                                  controller: _distanceController,
                                  label: 'Distância (km)',
                                  decimal: true,
                                  icon: Icons.route_rounded,
                                  hint: 'Ex.: 8,4',
                                  onChanged: (_) => setState(() {}),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _numberField(
                                  key: const ValueKey('activity-duration'),
                                  controller: _durationController,
                                  label: 'Duração (min)',
                                  icon: Icons.timer_outlined,
                                  hint: 'Ex.: 18',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          FuelCostPerKmField(
                            controller: _fuelRateController,
                            onChanged: (_) => setState(() {}),
                            validator: _validateFuelRate,
                          ),
                          const SizedBox(height: 20),
                          ActivityFuelEstimateCard(
                            fuelCostCents: _fuelCostCents,
                            fuelCostPerKmCents: _fuelRateCents,
                            platformFeeCents: _platformFeeCents,
                            netCents: _estimatedNetCents,
                          ),
                          const SizedBox(height: 20),
                          _textField(
                            controller: _originController,
                            label: 'Origem (opcional)',
                            icon: Icons.trip_origin_rounded,
                          ),
                          const SizedBox(height: 12),
                          _textField(
                            controller: _destinationController,
                            label: 'Destino (opcional)',
                            icon: Icons.location_on_outlined,
                          ),
                        ],
                        const SizedBox(height: 20),
                        _textField(
                          controller: _titleController,
                          key: const ValueKey('activity-title'),
                          label: 'Descrição',
                          hint: _isTrip
                              ? 'Ex.: Corrida UberX'
                              : 'Ex.: Abastecimento',
                          icon: Icons.edit_note_rounded,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Informe uma descrição.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        _textField(
                          controller: _noteController,
                          label: 'Observações (opcional)',
                          hint: _isTrip
                              ? 'Ex.: Gorjeta, pedágio...'
                              : 'Ex.: posto e tipo de combustível...',
                          icon: Icons.notes_rounded,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _chooseDate,
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text(
                            'Data: ${MaterialLocalizations.of(context).formatMediumDate(_occurredAt)}',
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: const Color(0xFFE3EDE6).withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  child: BlocBuilder<ActivityBloc, ActivityState>(
                    buildWhen: (previous, current) =>
                        previous.mutationStatus != current.mutationStatus,
                    builder: (context, state) {
                      final isSaving =
                          state.mutationStatus ==
                          ActivityMutationStatus.loading;
                      return FilledButton.icon(
                        onPressed: isSaving ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: _isTrip
                              ? const Color(0xFF004D36)
                              : const Color(0xFFC62828),
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: isSaving
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.check_rounded, size: 22),
                        label: Text(
                          isSaving
                              ? 'Salvando...'
                              : existing != null
                              ? 'Salvar alterações'
                              : _isTrip
                              ? 'Salvar Corrida'
                              : 'Salvar Despesa',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _validateAmount(String? value) {
    final cents = _parseCents(value ?? '');
    if (cents == null || cents <= 0) {
      return 'Informe um valor válido maior que zero.';
    }
    return null;
  }

  String? _validateFuelRate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final cents = _parseCents(value);
    if (cents == null || cents < 0) {
      return 'Informe um custo válido por quilômetro.';
    }
    return null;
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    Key? key,
    String? hint,
    int maxLines = 1,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      textCapitalization: TextCapitalization.sentences,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF006C4C), size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFE3EDE6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFE3EDE6)),
        ),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    Key? key,
    bool decimal = false,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      onChanged: onChanged,
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
        ),
      ],
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF006C4C), size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFE3EDE6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFE3EDE6)),
        ),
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
    final existing = _findActivity(context.read<ActivityBloc>().state);
    final amountCents = _parseCents(_amountController.text)!;
    final activity = DriverActivity(
      id: existing?.id ?? '',
      kind: _kind,
      title: _titleController.text.trim(),
      category: _category,
      occurredAt: _occurredAt,
      amountCents: amountCents,
      platformFeeCents: _isTrip ? existing?.platformFeeCents ?? 0 : 0,
      fuelCostCents: _isTrip ? _fuelCostCents : 0,
      fuelCostPerKmCents: _isTrip ? _fuelRateCents : _fuelCostCentsPerKilometer,
      distanceKm: _isTrip ? _distanceKm : 0,
      durationMinutes: _isTrip
          ? int.tryParse(_durationController.text) ?? 0
          : 0,
      origin: _isTrip ? _originController.text.trim() : '',
      destination: _isTrip ? _destinationController.text.trim() : '',
      note: _noteController.text.trim(),
    );
    context.read<ActivityBloc>().add(ActivitySaved(activity));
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
    _fuelRateController.text = _amountText(activity.fuelCostPerKmCents);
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
