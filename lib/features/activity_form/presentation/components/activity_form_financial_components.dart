import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';
import 'package:renda_na_rota/features/activity_form/presentation/components/activity_form_components.dart';
import 'package:renda_na_rota/features/vehicles/domain/driver_vehicle.dart';

class ActivityDateCard extends StatelessWidget {
  const ActivityDateCard({
    required this.dateTime,
    required this.onChooseDate,
    required this.onChooseTime,
    super.key,
  });

  final DateTime dateTime;
  final VoidCallback onChooseDate;
  final VoidCallback onChooseTime;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final isToday = DateUtils.isSameDay(dateTime, DateTime.now());
    final dateLabel = localizations.formatMediumDate(dateTime);
    final timeLabel = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(dateTime),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: activityFormBorder),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.calendar_month_rounded,
            color: activityIncomeColor,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              key: const ValueKey('activity-date'),
              onTap: onChooseDate,
              borderRadius: BorderRadius.circular(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isToday ? 'DATA DA CORRIDA · HOJE' : 'DATA DA CORRIDA',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: activityFormMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isToday ? 'Hoje, $dateLabel' : dateLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: activityFormText,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 34, color: activityFormBorder),
          const SizedBox(width: 8),
          InkWell(
            key: const ValueKey('activity-time'),
            onTap: onChooseTime,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
              child: Column(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: activityFormMuted,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: activityFormText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VehicleSelector extends StatelessWidget {
  const VehicleSelector({
    required this.vehicles,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });

  final List<DriverVehicle> vehicles;
  final String? selectedId;
  final ValueChanged<DriverVehicle?> onSelected;

  @override
  Widget build(BuildContext context) {
    final available = vehicles
        .where((vehicle) => !vehicle.isArchived || vehicle.id == selectedId)
        .toList(growable: false);
    return DropdownButtonFormField<String?>(
      initialValue: selectedId,
      decoration: InputDecoration(
        labelText: 'Veículo (opcional)',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: activityFormBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: activityFormBorder),
        ),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('Sem veículo'),
        ),
        ...available.map(
          (vehicle) => DropdownMenuItem<String?>(
            value: vehicle.id,
            child: Text(
              '${vehicle.name}${vehicle.isArchived ? ' · arquivado' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (id) {
        DriverVehicle? selected;
        for (final vehicle in available) {
          if (vehicle.id == id) selected = vehicle;
        }
        onSelected(selected);
      },
    );
  }
}

class PlatformFeeCard extends StatelessWidget {
  const PlatformFeeCard({
    required this.controller,
    required this.grossCents,
    required this.onChanged,
    required this.validator,
    required this.onPresetSelected,
    super.key,
  });

  final TextEditingController controller;
  final int grossCents;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String> validator;
  final ValueChanged<int> onPresetSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: activityFormBorder),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.percent_rounded,
                size: 17,
                color: activityIncomeColor,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'TAXA DA PLATAFORMA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: activityFormMuted,
                  ),
                ),
              ),
              Text(
                'Opcional · vazio = R\$ 0,00',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: const ValueKey('activity-platform-fee'),
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            onChanged: onChanged,
            validator: validator,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: activityFormText,
            ),
            decoration: const InputDecoration(
              hintText: '0,00',
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              errorStyle: TextStyle(fontSize: 11),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [0, 15, 20, 25]
                .map((percentage) {
                  return ActionChip(
                    key: ValueKey('activity-fee-preset-$percentage'),
                    label: Text(percentage == 0 ? 'Sem taxa' : '$percentage%'),
                    labelStyle: const TextStyle(
                      color: activityIncomeColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    backgroundColor: const Color(0xFFF0F2F0),
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onPressed: () => onPresetSelected(percentage),
                  );
                })
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class TripMetricsCard extends StatelessWidget {
  const TripMetricsCard({
    required this.distanceController,
    required this.durationController,
    required this.fuelRateController,
    required this.onChanged,
    required this.distanceValidator,
    required this.durationValidator,
    required this.fuelRateValidator,
    super.key,
  });

  final TextEditingController distanceController;
  final TextEditingController durationController;
  final TextEditingController fuelRateController;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String> distanceValidator;
  final FormFieldValidator<String> durationValidator;
  final FormFieldValidator<String> fuelRateValidator;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _MetricField(
            key: const ValueKey('activity-distance'),
            controller: distanceController,
            label: 'Distância',
            suffix: 'km',
            hint: '0,0',
            decimal: true,
            validator: distanceValidator,
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricField(
            key: const ValueKey('activity-duration'),
            controller: durationController,
            label: 'Duração',
            suffix: 'min',
            hint: '0',
            validator: durationValidator,
            onChanged: onChanged,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ActivityFuelRateField(
            controller: fuelRateController,
            onChanged: onChanged,
            validator: fuelRateValidator,
          ),
        ),
      ],
    );
  }
}

class _MetricField extends StatelessWidget {
  const _MetricField({
    required this.controller,
    required this.label,
    required this.suffix,
    required this.hint,
    required this.validator,
    required this.onChanged,
    this.decimal = false,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String suffix;
  final String hint;
  final FormFieldValidator<String> validator;
  final ValueChanged<String> onChanged;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]'),
        ),
      ],
      onChanged: onChanged,
      validator: validator,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 15,
        color: activityFormText,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: activityFormBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: activityFormBorder),
        ),
      ),
    );
  }
}

class TripBreakdownCard extends StatelessWidget {
  const TripBreakdownCard({
    required this.grossCents,
    required this.platformFeeCents,
    required this.distanceKm,
    required this.fuelRateCents,
    required this.fuelCostCents,
    required this.netCents,
    super.key,
  });

  final int grossCents;
  final int platformFeeCents;
  final double distanceKm;
  final int fuelRateCents;
  final int fuelCostCents;
  final int netCents;

  @override
  Widget build(BuildContext context) {
    final receivedCents = grossCents - platformFeeCents;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F3F1),
        border: Border.all(color: const Color(0xFFD8E0DA)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bolt_rounded, size: 17, color: activityIncomeColor),
              SizedBox(width: 5),
              Text(
                'PRÉVIA DA CORRIDA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: activityIncomeColor,
                ),
              ),
              Spacer(),
              Text(
                'AO VIVO',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: activityIncomeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _BreakdownRow(
            label: 'Valor bruto',
            value: formatCurrencyCents(grossCents),
          ),
          const SizedBox(height: 7),
          _BreakdownRow(
            label: 'Taxa da plataforma',
            value: '− ${formatCurrencyCents(platformFeeCents)}',
            valueColor: activityDeductionColor,
          ),
          const Divider(height: 17, color: Color(0xFFD8E0DA)),
          _BreakdownRow(
            label: 'Recebido no app',
            value: formatCurrencyCents(receivedCents),
            valueColor: activityIncomeColor,
            bold: true,
          ),
          const SizedBox(height: 7),
          _BreakdownRow(
            label: distanceKm > 0
                ? 'Combustível estimado (${distanceKm.toStringAsFixed(1)} km)'
                : 'Combustível estimado',
            value: '− ${formatCurrencyCents(fuelCostCents)}',
            valueColor: activityDeductionColor,
          ),
          const Divider(height: 19, color: Color(0xFFD8E0DA)),
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SALDO ESTIMADO NO BOLSO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.35,
                        color: activityFormText,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Após taxas e combustível',
                      style: TextStyle(fontSize: 10, color: activityFormMuted),
                    ),
                  ],
                ),
              ),
              Text(
                formatCurrencyCents(netCents),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: netCents >= 0
                      ? activityIncomeColor
                      : activityDeductionColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Combustível: ${formatCurrencyCents(fuelRateCents)}/km',
            style: const TextStyle(fontSize: 10, color: activityFormMuted),
          ),
        ],
      ),
    );
  }
}

class ActivityNotesField extends StatelessWidget {
  const ActivityNotesField({
    required this.controller,
    required this.onChanged,
    required this.isTrip,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool isTrip;

  @override
  Widget build(BuildContext context) {
    final length = controller.text.characters.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'OBSERVAÇÕES',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: activityFormMuted,
              ),
            ),
            Text(
              '$length/100',
              style: const TextStyle(fontSize: 10, color: activityFormMuted),
            ),
          ],
        ),
        const SizedBox(height: 7),
        TextFormField(
          key: const ValueKey('activity-notes'),
          controller: controller,
          maxLength: 100,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: isTrip
                ? 'Ex.: corrida dinâmica, gorjeta...'
                : 'Ex.: posto, combustível...',
            counterText: '',
            filled: true,
            fillColor: Colors.white,
            prefixIcon: const Icon(
              Icons.notes_rounded,
              color: activityIncomeColor,
              size: 20,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: activityFormBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: activityFormBorder),
            ),
          ),
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.value,
    this.valueColor = activityFormText,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: const Color(0xFF404943),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
