import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:renda_na_rota/features/activity_form/presentation/components/activity_form_components.dart';
import 'package:renda_na_rota/features/activity_form/presentation/components/activity_form_financial_components.dart';
import 'package:renda_na_rota/features/activities/domain/entity/driver_activity.dart';
import 'package:renda_na_rota/features/dashboard/presentation/components/greeting_header.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('cabeçalho inicial não mostra o selo de atualização', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: GreetingHeader(name: 'Motorista')),
      ),
    );

    expect(find.text('ATUALIZADO'), findsNothing);
    expect(
      find.text('Confira seus ganhos e despesas do período'),
      findsOneWidget,
    );
  });

  const screenSize = Size(390, 844);
  final amountController = TextEditingController();
  final feeController = TextEditingController();
  final distanceController = TextEditingController();
  final durationController = TextEditingController();
  final fuelController = TextEditingController(text: '0,50');

  tearDown(() {
    amountController.clear();
    feeController.clear();
    distanceController.clear();
    durationController.clear();
  });

  testWidgets('centraliza valores e mantém o cadastro de despesas verde', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = screenSize;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: activityFormBackground,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ActivityKindSelector(
                    selected: ActivityKind.expense,
                    onChanged: _ignoreKindChange,
                  ),
                  const SizedBox(height: 14),
                  ActivityAmountField(
                    controller: amountController,
                    isTrip: false,
                    onChanged: (_) {},
                    validator: (_) => null,
                    onPresetSelected: (_) {},
                  ),
                  const SizedBox(height: 14),
                  PlatformFeeCard(
                    controller: feeController,
                    grossCents: 0,
                    onChanged: (_) {},
                    validator: (_) => null,
                    onPresetSelected: (_) {},
                  ),
                  const SizedBox(height: 14),
                  TripMetricsCard(
                    distanceController: distanceController,
                    durationController: durationController,
                    fuelRateController: fuelController,
                    onChanged: (_) {},
                    distanceValidator: (_) => null,
                    durationValidator: (_) => null,
                    fuelRateValidator: (_) => null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);

    final selectedExpense = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer).at(1),
    );
    expect(
      (selectedExpense.decoration! as BoxDecoration).color,
      activityIncomeColor,
    );

    final amountInput = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const ValueKey('activity-amount')),
        matching: find.byType(EditableText),
      ),
    );
    expect(amountInput.textAlign, TextAlign.center);
    expect(amountInput.style.color, activityIncomeColor);
    final feeInput = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const ValueKey('activity-platform-fee')),
        matching: find.byType(EditableText),
      ),
    );
    expect(feeInput.textAlign, TextAlign.center);

    for (final key in const [
      ValueKey('activity-distance'),
      ValueKey('activity-duration'),
      ValueKey('activity-fuel-rate'),
    ]) {
      final input = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byType(EditableText),
        ),
      );
      expect(
        input.textAlign,
        TextAlign.center,
        reason: '$key deve centralizar',
      );
    }

    for (final key in const [
      ValueKey('activity-amount'),
      ValueKey('activity-platform-fee'),
    ]) {
      final field = find.byKey(key);
      final editable = find.descendant(
        of: field,
        matching: find.byType(EditableText),
      );
      expect(
        (tester.getRect(editable).center.dx - tester.getRect(field).center.dx)
            .abs(),
        lessThan(1),
      );
    }
  });
}

void _ignoreKindChange(ActivityKind _) {}
