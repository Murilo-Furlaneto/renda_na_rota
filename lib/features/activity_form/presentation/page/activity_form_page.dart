import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_bloc.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_event.dart';
import 'package:renda_na_rota/features/activities/presentation/bloc/activity_state.dart';
import 'package:renda_na_rota/features/activity_form/presentation/components/activity_form_components.dart';
import 'package:renda_na_rota/features/activity_form/presentation/components/activity_form_financial_components.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option_repository.dart';
import 'package:renda_na_rota/features/vehicles/domain/driver_vehicle.dart';
import 'package:renda_na_rota/features/vehicles/domain/vehicle_repository.dart';

class ActivityFormPage extends StatefulWidget {
  const ActivityFormPage({this.activityId, super.key});

  final String? activityId;

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  static const _fuelCostCentsPerKilometer = 50;
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _feeController = TextEditingController();
  final _fuelRateController = TextEditingController(text: '0,50');
  final _distanceController = TextEditingController();
  final _durationController = TextEditingController();
  final _originController = TextEditingController();
  final _destinationController = TextEditingController();
  final _noteController = TextEditingController();

  ActivityKind _kind = ActivityKind.trip;
  String _category = 'Uber';
  DateTime _occurredAt = DateTime.now();
  bool _initialized = false;
  bool _controllersLoaded = false;
  bool _extrasLoaded = false;
  bool _optionsLoadFailed = false;
  bool _vehiclesLoadFailed = false;
  List<CustomOption> _customOptions = const [];
  List<DriverVehicle> _vehicles = const [];
  String? _selectedVehicleId;

  bool get _isTrip => _kind == ActivityKind.trip;
  int get _amountCents => _parseCents(_amountController.text) ?? 0;
  int get _platformFeeCents => _parseCents(_feeController.text) ?? 0;
  int get _fuelRateCents =>
      _parseCents(_fuelRateController.text) ?? _fuelCostCentsPerKilometer;
  double get _distanceKm =>
      double.tryParse(_distanceController.text.trim().replaceAll(',', '.')) ??
      0;
  int get _fuelCostCents => (_distanceKm * _fuelRateCents).round();
  int get _estimatedNetCents => _isTrip
      ? _amountCents - _platformFeeCents - _fuelCostCents
      : -_amountCents;

  List<String> get _categoryOptions {
    final type = _isTrip
        ? CustomOptionType.platform
        : CustomOptionType.expenseCategory;
    final options = List<String>.of(
      _isTrip ? defaultPlatforms : defaultExpenseCategories,
    )..addAll(
        _customOptions
            .where((option) => option.type == type && !option.isArchived)
            .map((option) => option.name),
      );
    if (!options.contains(_category)) options.add(_category);
    return options;
  }

  String? get _categoryOptionId {
    final type = _isTrip
        ? CustomOptionType.platform
        : CustomOptionType.expenseCategory;
    for (final option in _customOptions) {
      if (option.type == type && option.name == _category) return option.id;
    }
    return null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<ActivityBloc>().add(const ActivityMutationFeedbackCleared());
    if (!_extrasLoaded) {
      _extrasLoaded = true;
      unawaited(_loadFormOptions());
    }
  }

  Future<void> _loadFormOptions() async {
    final optionsFuture = getIt.isRegistered<CustomOptionRepository>()
        ? getIt<CustomOptionRepository>().getOptions()
        : null;
    final vehiclesFuture = getIt.isRegistered<VehicleRepository>()
        ? getIt<VehicleRepository>().getVehicles()
        : null;
    final options = optionsFuture == null ? null : await optionsFuture;
    final vehicles = vehiclesFuture == null ? null : await vehiclesFuture;
    if (!mounted) return;
    setState(() {
      if (options != null) {
        options.fold((_) => _optionsLoadFailed = true, (values) {
          _customOptions = values;
        });
      }
      if (vehicles != null) {
        vehicles.fold((_) => _vehiclesLoadFailed = true, (values) {
          _vehicles = values;
        });
      }
    });
  }

  void _selectVehicle(DriverVehicle? vehicle) {
    setState(() {
      _selectedVehicleId = vehicle?.id;
      _fuelRateController.text = _amountText(
        vehicle?.fuelCostPerKmCents ?? _fuelCostCentsPerKilometer,
      );
    });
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
    final activityState = context.watch<ActivityBloc>().state;
    final existing = _findActivity(activityState);
    if (existing != null && !_controllersLoaded) _loadActivity(existing);
    if (widget.activityId != null && existing == null) {
      if (activityState.loadStatus == ActivityLoadStatus.loading ||
          activityState.loadStatus == ActivityLoadStatus.initial) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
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
        backgroundColor: activityFormBackground,
        appBar: AppBar(
          backgroundColor: activityFormBackground,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          title: Text(
            existing == null ? 'Novo Lançamento' : 'Editar Lançamento',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: activityFormText,
            ),
          ),
          leading: IconButton(
            tooltip: 'Fechar',
            onPressed: () => context.pop(),
            icon: const Icon(
              Icons.close_rounded,
              color: activityFormText,
            ),
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: Color(0xFFE0EEE5),
                child: Icon(
                  Icons.person_rounded,
                  size: 19,
                  color: activityIncomeColor,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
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
                        const SizedBox(height: 14),
                        ActivityAmountField(
                          controller: _amountController,
                          isTrip: _isTrip,
                          onChanged: (_) => setState(() {}),
                          validator: _validateAmount,
                          onPresetSelected: (cents) {
                            setState(() {
                              _amountController.text = _amountText(cents);
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                        ActivityDateCard(
                          dateTime: _occurredAt,
                          onChooseDate: _chooseDate,
                          onChooseTime: _chooseTime,
                        ),
                        const SizedBox(height: 16),
                        ActivityCategorySelector(
                          isTrip: _isTrip,
                          selected: _category,
                          options: _categoryOptions,
                          onSelected: (category) =>
                              setState(() => _category = category),
                        ),
                        if (_optionsLoadFailed) ...[
                          const SizedBox(height: 6),
                          const Text(
                            'Não foi possível carregar suas opções personalizadas.',
                            style: TextStyle(color: Color(0xFFB3261E), fontSize: 12),
                          ),
                        ],
                        if (_isTrip) ...[
                          const SizedBox(height: 14),
                          VehicleSelector(
                            vehicles: _vehicles,
                            selectedId: _selectedVehicleId,
                            onSelected: _selectVehicle,
                          ),
                          if (_vehiclesLoadFailed) ...[
                            const SizedBox(height: 6),
                            const Text(
                              'Não foi possível carregar seus veículos.',
                              style: TextStyle(color: Color(0xFFB3261E), fontSize: 12),
                            ),
                          ],
                          const SizedBox(height: 14),
                          PlatformFeeCard(
                            controller: _feeController,
                            grossCents: _amountCents,
                            onChanged: (_) => setState(() {}),
                            validator: _validatePlatformFee,
                            onPresetSelected: (percentage) {
                              setState(() {
                                final feeCents = (_amountCents * percentage / 100)
                                    .round();
                                _feeController.text = _amountText(feeCents);
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          TripMetricsCard(
                            distanceController: _distanceController,
                            durationController: _durationController,
                            fuelRateController: _fuelRateController,
                            onChanged: (_) => setState(() {}),
                            distanceValidator: _validateDistance,
                            durationValidator: _validateDuration,
                            fuelRateValidator: _validateFuelRate,
                          ),
                          const SizedBox(height: 14),
                          TripBreakdownCard(
                            grossCents: _amountCents,
                            platformFeeCents: _platformFeeCents,
                            distanceKm: _distanceKm,
                            fuelRateCents: _fuelRateCents,
                            fuelCostCents: _fuelCostCents,
                            netCents: _estimatedNetCents,
                          ),
                          const SizedBox(height: 16),
                        ] else
                          const SizedBox(height: 16),
                        ActivityNotesField(
                          controller: _noteController,
                          onChanged: (_) => setState(() {}),
                          isTrip: _isTrip,
                        ),
                      ],
                    ),
                  ),
                ),
                _buildSaveBar(existing),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveBar(DriverActivity? existing) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      decoration: BoxDecoration(
        color: activityFormBackground,
        border: Border(
          top: BorderSide(color: activityFormBorder.withValues(alpha: 0.8)),
        ),
      ),
      child: BlocBuilder<ActivityBloc, ActivityState>(
        buildWhen: (previous, current) =>
            previous.mutationStatus != current.mutationStatus,
        builder: (context, state) {
          final isSaving =
              state.mutationStatus == ActivityMutationStatus.loading;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isSaving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: _isTrip
                        ? const Color(0xFF004D36)
                        : activityExpenseColor,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded, size: 21),
                  label: Text(
                    isSaving
                        ? 'Salvando...'
                        : existing != null
                        ? 'Salvar alterações'
                        : _isTrip
                        ? 'Salvar Corrida'
                        : 'Salvar Despesa',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Sincronizado automaticamente com seu resumo diário',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: activityFormMuted,
                ),
              ),
            ],
          );
        },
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

  String? _validatePlatformFee(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final cents = _parseCents(value);
    if (cents == null) return 'Informe uma taxa válida.';
    if (cents > _amountCents) {
      return 'A taxa não pode superar o valor bruto.';
    }
    return null;
  }

  String? _validateDistance(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final distance = double.tryParse(value.trim().replaceAll(',', '.'));
    if (distance == null || !distance.isFinite || distance < 0) {
      return 'Distância inválida.';
    }
    return null;
  }

  String? _validateDuration(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final duration = int.tryParse(value.trim());
    if (duration == null || duration < 0) return 'Duração inválida.';
    return null;
  }

  String? _validateFuelRate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final cents = _parseCents(value);
    if (cents == null || cents < 0) {
      return 'Custo por km inválido.';
    }
    return null;
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _occurredAt.isAfter(today) ? today : _occurredAt,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (selected == null || !mounted) return;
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

  Future<void> _chooseTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _occurredAt = DateTime(
        _occurredAt.year,
        _occurredAt.month,
        _occurredAt.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final existing = _findActivity(context.read<ActivityBloc>().state);
    final activity = DriverActivity(
      id: existing?.id ?? '',
      kind: _kind,
      title: _isTrip ? 'Corrida $_category' : 'Despesa $_category',
      category: _category,
      occurredAt: _occurredAt,
      amountCents: _amountCents,
      platformFeeCents: _isTrip ? _platformFeeCents : 0,
      fuelCostCents: _isTrip ? _fuelCostCents : 0,
      fuelCostPerKmCents: _isTrip
          ? _fuelRateCents
          : _fuelCostCentsPerKilometer,
      distanceKm: _isTrip ? _distanceKm : 0,
      durationMinutes: _isTrip
          ? int.tryParse(_durationController.text) ?? 0
          : 0,
      origin: existing?.origin ?? _originController.text.trim(),
      destination: existing?.destination ?? _destinationController.text.trim(),
      note: _noteController.text.trim(),
      optionId: _categoryOptionId ?? existing?.optionId,
      vehicleId: _isTrip ? _selectedVehicleId : null,
      vehicleNameSnapshot: _isTrip
          ? _vehicleName(_selectedVehicleId) ?? existing?.vehicleNameSnapshot
          : null,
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
    if (amount == null || !amount.isFinite || amount < 0) return null;
    return (amount * 100).round();
  }

  String _amountText(int cents) {
    return (cents / 100).toStringAsFixed(2).replaceAll('.', ',');
  }

  String? _vehicleName(String? id) {
    for (final vehicle in _vehicles) {
      if (vehicle.id == id) return vehicle.name;
    }
    return null;
  }

  void _loadActivity(DriverActivity activity) {
    _controllersLoaded = true;
    _kind = activity.kind;
    _category = activity.category;
    _selectedVehicleId = activity.vehicleId;
    _occurredAt = activity.occurredAt;
    _amountController.text = _amountText(activity.amountCents);
    _feeController.text = activity.platformFeeCents == 0
        ? ''
        : _amountText(activity.platformFeeCents);
    _fuelRateController.text = _amountText(activity.fuelCostPerKmCents);
    _distanceController.text = activity.distanceKm == 0
        ? ''
        : activity.distanceKm.toString().replaceAll('.', ',');
    _durationController.text = activity.durationMinutes == 0
        ? ''
        : activity.durationMinutes.toString();
    _originController.text = activity.origin;
    _destinationController.text = activity.destination;
    _noteController.text = activity.note;
  }
}
