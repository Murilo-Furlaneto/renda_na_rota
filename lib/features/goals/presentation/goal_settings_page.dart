import 'package:flutter/material.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';
import 'package:renda_na_rota/features/goals/domain/driver_goal.dart';
import 'package:renda_na_rota/features/goals/domain/goal_period.dart';
import 'package:renda_na_rota/features/goals/domain/goal_repository.dart';

class GoalSettingsPage extends StatefulWidget {
  const GoalSettingsPage({super.key});

  @override
  State<GoalSettingsPage> createState() => _GoalSettingsPageState();
}

class _GoalSettingsPageState extends State<GoalSettingsPage> {
  final _controllers = {
    for (final period in GoalPeriod.values) period: TextEditingController(),
  };
  final Map<GoalPeriod, DriverGoal> _goals = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await getIt<GoalRepository>().getGoals();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (goals) {
        _goals
          ..clear()
          ..addEntries(goals.map((goal) => MapEntry(goal.period, goal)));
        for (final entry in _controllers.entries) {
          final goal = _goals[entry.key];
          entry.value.text = goal == null ? '' : _moneyText(goal.targetCents);
        }
        setState(() => _loading = false);
      },
    );
  }

  Future<void> _save(GoalPeriod period) async {
    final cents = _parseCents(_controllers[period]!.text);
    final validation = validateGoalTargetCents(cents);
    if (validation != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(validation)));
      return;
    }
    final now = DateTime.now();
    final previous = _goals[period];
    final result = await getIt<GoalRepository>().saveGoal(
      DriverGoal(
        period: period,
        targetCents: cents!,
        createdAt: previous?.createdAt ?? now,
        updatedAt: now,
      ),
    );
    if (!mounted) return;
    result.fold(
      (failure) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message))),
      (_) async {
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Meta ${period.label.toLowerCase()} salva.'),
            ),
          );
        }
      },
    );
  }

  Future<void> _delete(GoalPeriod period) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover meta?'),
        content: Text(
          'A meta ${period.label.toLowerCase()} será removida. Lançamentos não serão alterados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await getIt<GoalRepository>().deleteGoal(period);
    if (!mounted) return;
    result.fold(
      (failure) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message))),
      (_) => _load(),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Metas de saldo')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? _LoadError(message: _error!, onRetry: _load)
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Defina uma meta independente para cada período. O progresso usa o saldo real das corridas e despesas.',
              ),
              const SizedBox(height: 18),
              for (final period in GoalPeriod.values) ...[
                _GoalEditor(
                  period: period,
                  controller: _controllers[period]!,
                  existing: _goals[period],
                  onSave: () => _save(period),
                  onDelete: () => _delete(period),
                ),
                const SizedBox(height: 14),
              ],
            ],
          ),
  );
}

class _GoalEditor extends StatelessWidget {
  const _GoalEditor({
    required this.period,
    required this.controller,
    required this.existing,
    required this.onSave,
    required this.onDelete,
  });
  final GoalPeriod period;
  final TextEditingController controller;
  final DriverGoal? existing;
  final VoidCallback onSave;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Meta ${period.label.toLowerCase()}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Valor-alvo',
              prefixText: 'R\$ ',
              hintText: '0,00',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onSave,
                  child: Text(existing == null ? 'Criar meta' : 'Salvar meta'),
                ),
              ),
              if (existing != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Remover meta',
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}

class GoalProgressCard extends StatelessWidget {
  const GoalProgressCard({
    required this.goal,
    required this.balanceCents,
    super.key,
  });
  final DriverGoal goal;
  final int balanceCents;

  @override
  Widget build(BuildContext context) {
    final progress = GoalProgress(
      targetCents: goal.targetCents,
      balanceCents: balanceCents,
    );
    final status = progress.reached
        ? 'Meta atingida · excedente ${formatCurrencyCents(progress.exceededCents)}'
        : 'Faltam ${formatCurrencyCents(progress.remainingCents)}';
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.flag_outlined, color: Color(0xFF005138)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Meta ${goal.period.label.toLowerCase()}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '${(progress.fraction * 100).round()}%',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress.fraction,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 8),
            Text(
              '${formatCurrencyCents(balanceCents)} de ${formatCurrencyCents(goal.targetCents)} · $status',
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Tentar novamente')),
      ],
    ),
  );
}

int? _parseCents(String value) {
  var text = value.trim();
  if (text.isEmpty) return null;
  if (text.contains(',')) text = text.replaceAll('.', '').replaceAll(',', '.');
  final amount = double.tryParse(text);
  if (amount == null || !amount.isFinite || amount <= 0) return null;
  return (amount * 100).round();
}

String _moneyText(int cents) =>
    (cents / 100).toStringAsFixed(2).replaceAll('.', ',');
