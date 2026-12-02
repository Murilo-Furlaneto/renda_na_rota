import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';

const activityFormBackground = Color(0xFFF7F8F6);
const activityFormBorder = Color(0xFFE1E5E2);
const activityFormText = Color(0xFF191C1A);
const activityFormMuted = Color(0xFF707973);
const activityIncomeColor = Color(0xFF006C4C);
const activityExpenseColor = activityIncomeColor;
const activityDeductionColor = Color(0xFFC62828);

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
        color: const Color(0xFFEAEEEB),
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
    final color = _isTrip ? activityIncomeColor : activityExpenseColor;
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
                  _isTrip
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 18,
                  color: selected ? Colors.white : const Color(0xFF404943),
                ),
                const SizedBox(width: 6),
                Text(
                  _isTrip ? 'Ganho' : 'Despesa',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: selected ? Colors.white : const Color(0xFF404943),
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
    required this.onChanged,
    required this.validator,
    required this.onPresetSelected,
    super.key,
  });

  final TextEditingController controller;
  final bool isTrip;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String> validator;
  final ValueChanged<int> onPresetSelected;

  @override
  Widget build(BuildContext context) {
    final color = isTrip ? activityIncomeColor : activityExpenseColor;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: activityFormBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isTrip ? 'VALOR BRUTO DA CORRIDA' : 'VALOR DA DESPESA',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: activityFormMuted,
                ),
              ),
              if (isTrip)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF1EF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Antes das taxas',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: activityIncomeColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          TextFormField(
            key: const ValueKey('activity-amount'),
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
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
              hintText: '0,00',
              hintStyle: const TextStyle(color: Color(0xFFB0BCB4)),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              errorStyle: const TextStyle(fontSize: 12),
            ),
          ),
          if (isTrip) ...[
            const Text(
              'Informe o valor total exibido no extrato.',
              style: TextStyle(fontSize: 11, color: activityFormMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [2500, 5000, 8500, 12000]
                  .map((cents) {
                    return ActionChip(
                      key: ValueKey('activity-amount-preset-$cents'),
                      label: Text(formatCurrencyCents(cents)),
                      labelStyle: const TextStyle(
                        color: activityIncomeColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      backgroundColor: const Color(0xFFF3F5F3),
                      side: const BorderSide(color: activityFormBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      onPressed: () => onPresetSelected(cents),
                    );
                  })
                  .toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }
}

class ActivityCategorySelector extends StatelessWidget {
  const ActivityCategorySelector({
    required this.isTrip,
    required this.selected,
    required this.options,
    required this.onSelected,
    super.key,
  });

  final bool isTrip;
  final String selected;
  final List<String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final accent = isTrip ? activityIncomeColor : activityExpenseColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTrip ? 'PLATAFORMA' : 'CATEGORIA DA DESPESA',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: activityFormMuted,
          ),
        ),
        const SizedBox(height: 10),
        if (isTrip)
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 8.0;
              final itemWidth = (constraints.maxWidth - spacing * 2) / 3;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: options
                    .map((option) {
                      final isSelected = option == selected;
                      return SizedBox(
                        width: itemWidth,
                        child: Material(
                          color: isSelected
                              ? const Color(0xFFEDF1EE)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            key: ValueKey('activity-platform-$option'),
                            onTap: () => onSelected(option),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? accent
                                      : activityFormBorder,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 15,
                                    backgroundColor: isSelected
                                        ? accent
                                        : const Color(0xFFF2F5F3),
                                    child: Text(
                                      _platformMark(option),
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : activityFormMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _platformLabel(option),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSelected
                                          ? accent
                                          : const Color(0xFF404943),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    })
                    .toList(growable: false),
              );
            },
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options
                .map((option) {
                  final isSelected = option == selected;
                  return ChoiceChip(
                    label: Text(option),
                    selected: isSelected,
                    selectedColor: accent,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF404943),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    side: BorderSide(
                      color: isSelected
                          ? Colors.transparent
                          : activityFormBorder,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onSelected: (_) => onSelected(option),
                  );
                })
                .toList(growable: false),
          ),
      ],
    );
  }

  String _platformLabel(String value) => value == '99' ? '99 Pop' : value;

  String _platformMark(String value) {
    if (value == '99') return '99';
    if (value.toLowerCase().contains('particular')) return 'P';
    return value.isEmpty ? '?' : value[0].toUpperCase();
  }
}

class ActivityFuelRateField extends StatelessWidget {
  const ActivityFuelRateField({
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
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 15,
        color: activityFormText,
      ),
      decoration: InputDecoration(
        labelText: 'Combustível',
        hintText: '0,50',
        suffixText: '/km',
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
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
