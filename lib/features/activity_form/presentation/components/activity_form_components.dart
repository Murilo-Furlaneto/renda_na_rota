import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';

class ActivityKindSelector extends StatelessWidget {
  const ActivityKindSelector({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final ActivityKind selected;
  final ValueChanged<ActivityKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE3EDE6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _KindOption(
            kind: ActivityKind.trip,
            selected: selected == ActivityKind.trip,
            onTap: () => onChanged(ActivityKind.trip),
          ),
          _KindOption(
            kind: ActivityKind.expense,
            selected: selected == ActivityKind.expense,
            onTap: () => onChanged(ActivityKind.expense),
          ),
        ],
      ),
    );
  }
}

class _KindOption extends StatelessWidget {
  const _KindOption({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final ActivityKind kind;
  final bool selected;
  final VoidCallback onTap;

  bool get _isTrip => kind == ActivityKind.trip;

  @override
  Widget build(BuildContext context) {
    final color = _isTrip ? const Color(0xFF006C4C) : const Color(0xFFC62828);
    final label = _isTrip ? 'Ganho (Corrida)' : 'Despesa';
    final icon = _isTrip
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            decoration: BoxDecoration(
              color: selected ? color : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : const Color(0xFF404943),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: selected ? Colors.white : const Color(0xFF404943),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ActivityAmountField extends StatelessWidget {
  const ActivityAmountField({
    required this.controller,
    required this.isTrip,
    required this.hasPlatformFee,
    required this.onChanged,
    required this.validator,
    super.key,
  });

  final TextEditingController controller;
  final bool isTrip;
  final bool hasPlatformFee;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    final color = isTrip ? const Color(0xFF006C4C) : const Color(0xFFC62828);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE3EDE6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isTrip
                ? hasPlatformFee
                      ? 'VALOR BRUTO (R\$)'
                      : 'VALOR RECEBIDO (R\$)'
                : 'VALOR DA DESPESA (R\$)',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: Color(0xFF707973),
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: const ValueKey('activity-amount'),
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            onChanged: onChanged,
            validator: validator,
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: color,
            ),
            decoration: InputDecoration(
              prefixText: 'R\$ ',
              prefixStyle: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: color,
              ),
              hintText: '0,00',
              hintStyle: const TextStyle(color: Color(0xFFB0BCB4)),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              errorStyle: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class ActivityCategorySelector extends StatelessWidget {
  const ActivityCategorySelector({
    required this.isTrip,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final bool isTrip;
  final String selected;
  final ValueChanged<String> onSelected;

  List<String> get _items => isTrip
      ? const ['Uber', '99', 'Particular', 'Outro', 'Outra plataforma']
      : const [
          'Combustível',
          'Alimentação',
          'Manutenção',
          'Lavagem',
          'Outros',
          'Outro',
        ];

  @override
  Widget build(BuildContext context) {
    final color = isTrip ? const Color(0xFF006C4C) : const Color(0xFFC62828);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTrip ? 'PLATAFORMA' : 'CATEGORIA DA DESPESA',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: Color(0xFF707973),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _items
              .map(
                (item) => ChoiceChip(
                  label: Text(item),
                  selected: item == selected,
                  selectedColor: color,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: item == selected
                        ? Colors.white
                        : const Color(0xFF404943),
                  ),
                  side: BorderSide(
                    color: item == selected
                        ? Colors.transparent
                        : const Color(0xFFE3EDE6),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  onSelected: (_) => onSelected(item),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }
}

class FuelCostPerKmField extends StatelessWidget {
  const FuelCostPerKmField({
    required this.controller,
    required this.onChanged,
    required this.validator,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: const ValueKey('activity-fuel-rate'),
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      onChanged: onChanged,
      validator: validator,
      decoration: InputDecoration(
        labelText: 'Custo de combustível por km',
        hintText: '0,50',
        helperText: 'Padrão quando vazio: R\$ 0,50/km',
        prefixText: 'R\$ ',
        suffixText: '/km',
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
}

class ActivityFuelEstimateCard extends StatelessWidget {
  const ActivityFuelEstimateCard({
    required this.fuelCostCents,
    required this.fuelCostPerKmCents,
    required this.netCents,
    this.platformFeeCents = 0,
    super.key,
  });

  final int fuelCostCents;
  final int fuelCostPerKmCents;
  final int netCents;
  final int platformFeeCents;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC8E6C9)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LUCRO LÍQUIDO ESTIMADO',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: Color(0xFF006C4C),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Combustível est.: − ${formatCurrencyCents(fuelCostCents)} '
                  '(${formatCurrencyCents(fuelCostPerKmCents)}/km)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF404943),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (platformFeeCents > 0)
                  Text(
                    'Taxa da plataforma: − ${formatCurrencyCents(platformFeeCents)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF404943),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatCurrencyCents(netCents),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF004D36),
            ),
          ),
        ],
      ),
    );
  }
}
