import 'package:flutter/material.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option_repository.dart';
import 'package:renda_na_rota/features/recurring_expenses/data/local/recurring_notification_service.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense.dart';
import 'package:renda_na_rota/features/recurring_expenses/domain/recurring_expense_repository.dart';

class RecurringExpensesPage extends StatefulWidget {
  const RecurringExpensesPage({super.key});

  @override
  State<RecurringExpensesPage> createState() => _RecurringExpensesPageState();
}

class _RecurringExpensesPageState extends State<RecurringExpensesPage> {
  List<RecurringExpense> _expenses = const [];
  bool _loading = true;
  String? _error;
  bool? _notificationsAllowed;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
    _refreshNotificationPermission();
  }

  Future<void> _refreshNotificationPermission() async {
    try {
      final allowed = await RecurringNotificationService.instance
          .notificationsEnabled();
      if (mounted) setState(() => _notificationsAllowed = allowed);
    } on Object {
      if (mounted) setState(() => _notificationsAllowed = false);
    }
  }

  Future<void> _openNotificationSettings() async {
    try {
      await RecurringNotificationService.instance.openNotificationSettings();
    } on Object {
      _message(
        'Abra os ajustes do aparelho e ative as notificações do Renda na Rota.',
      );
    }
    await _refreshNotificationPermission();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await getIt<RecurringExpenseRepository>()
        .getRecurringExpenses();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (values) => setState(() {
        _loading = false;
        _expenses = values;
      }),
    );
  }

  Future<void> _edit([RecurringExpense? current]) async {
    final optionResult = await getIt<CustomOptionRepository>().getOptions();
    if (!mounted) return;
    final customOptions = optionResult.fold<List<CustomOption>>(
      (_) => const [],
      (options) => options
          .where(
            (option) =>
                option.type == CustomOptionType.expenseCategory &&
                !option.isArchived,
          )
          .toList(growable: false),
    );
    final description = TextEditingController(text: current?.description ?? '');
    final amount = TextEditingController(
      text: current == null ? '' : _moneyText(current.amountCents),
    );
    final categories = <String>{
      ...defaultExpenseCategories,
      ...customOptions.map((option) => option.name),
      if (current != null &&
          !defaultExpenseCategories.contains(current.category) &&
          !customOptions.any((option) => option.name == current.category))
        current.category,
    }.toList(growable: false);
    var category = categories.contains(current?.category)
        ? current!.category
        : categories.first;
    var frequency = current?.frequency ?? RecurrenceFrequency.monthly;
    var dueAt =
        current?.dueAt ??
        DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day + 1,
          9,
        );
    var notify = current?.notify ?? true;
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<List<Object?>?>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            current == null ? 'Nova despesa recorrente' : 'Editar recorrência',
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: description,
                    maxLength: 60,
                    decoration: const InputDecoration(labelText: 'Descrição'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe a descrição.'
                        : null,
                  ),
                  TextFormField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Valor',
                      prefixText: 'R\$ ',
                    ),
                    validator: (value) =>
                        _parseCents(value ?? '') == null ||
                            _parseCents(value ?? '')! <= 0
                        ? 'Informe um valor maior que zero.'
                        : null,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    items: categories
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setDialogState(() => category = value);
                    },
                  ),
                  DropdownButtonFormField<RecurrenceFrequency>(
                    initialValue: frequency,
                    decoration: const InputDecoration(labelText: 'Frequência'),
                    items: const [
                      DropdownMenuItem(
                        value: RecurrenceFrequency.weekly,
                        child: Text('Semanal'),
                      ),
                      DropdownMenuItem(
                        value: RecurrenceFrequency.monthly,
                        child: Text('Mensal'),
                      ),
                      DropdownMenuItem(
                        value: RecurrenceFrequency.yearly,
                        child: Text('Anual'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => frequency = value);
                      }
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Próximo vencimento'),
                    subtitle: Text(
                      MaterialLocalizations.of(context).formatMediumDate(dueAt),
                    ),
                    trailing: const Icon(Icons.calendar_month_outlined),
                    onTap: () async {
                      final chosen = await showDatePicker(
                        context: context,
                        initialDate: dueAt,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 3650),
                        ),
                        lastDate: DateTime.now().add(
                          const Duration(days: 3650),
                        ),
                      );
                      if (chosen != null) {
                        setDialogState(
                          () => dueAt = DateTime(
                            chosen.year,
                            chosen.month,
                            chosen.day,
                            dueAt.hour,
                            dueAt.minute,
                          ),
                        );
                      }
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Lembrar neste aparelho'),
                    subtitle: const Text(
                      'A notificação depende da permissão do sistema.',
                    ),
                    value: notify,
                    onChanged: (value) => setDialogState(() => notify = value),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, [
                    description.text,
                    amount.text,
                    category,
                    frequency,
                    dueAt,
                    notify,
                  ]);
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    description.dispose();
    amount.dispose();
    if (result == null) return;
    final saved = await getIt<RecurringExpenseRepository>()
        .saveRecurringExpense(
          RecurringExpense(
            id: current?.id ?? '',
            description: result[0] as String,
            amountCents: _parseCents(result[1] as String)!,
            category: result[2] as String,
            frequency: result[3] as RecurrenceFrequency,
            dueAt: result[4] as DateTime,
            status: current?.status ?? RecurringExpenseStatus.active,
            notify: result[5] as bool,
            createdAt: current?.createdAt ?? DateTime.now(),
            updatedAt: DateTime.now(),
            categoryOptionId:
                _optionIdForCategory(customOptions, result[2] as String) ??
                (current?.category == result[2]
                    ? current?.categoryOptionId
                    : null),
            billingDay: current == null || current.dueAt != dueAt
                ? dueAt.day
                : current.billingDay ?? dueAt.day,
            billingMonth: current == null || current.dueAt != dueAt
                ? dueAt.month
                : current.billingMonth ?? dueAt.month,
          ),
        );
    if (!mounted) return;
    await saved.match((failure) async => _message(failure.message), (
      expense,
    ) async {
      try {
        await RecurringNotificationService.instance.schedule(expense);
      } on Object {
        /* Cadastro continua acessível pela lista se o SO bloquear o lembrete. */
      }
      await _refreshNotificationPermission();
      await _load();
    });
  }

  Future<void> _pay(RecurringExpense expense) async {
    var paidAt = DateTime.now();
    final noteController = TextEditingController();
    final confirmation = await showDialog<List<Object?>?>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Confirmar pagamento?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Valor do lançamento: ${formatCurrencyCents(expense.amountCents)}',
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Data do pagamento'),
                subtitle: Text(
                  MaterialLocalizations.of(context).formatMediumDate(paidAt),
                ),
                trailing: const Icon(Icons.calendar_month_outlined),
                onTap: () async {
                  final selected = await showDatePicker(
                    context: context,
                    initialDate: paidAt,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (selected != null) {
                    setDialogState(
                      () => paidAt = DateTime(
                        selected.year,
                        selected.month,
                        selected.day,
                        paidAt.hour,
                        paidAt.minute,
                      ),
                    );
                  }
                },
              ),
              TextField(
                controller: noteController,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
                ),
              ),
              const Text('O saldo só muda depois desta confirmação.'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, [paidAt, noteController.text]),
              child: const Text('Marcar como paga'),
            ),
          ],
        ),
      ),
    );
    noteController.dispose();
    if (confirmation == null) return;
    final completed = await _run(expense.id, () async {
      final result = await getIt<RecurringExpenseRepository>().confirmPayment(
        expense: expense,
        dueAt: expense.dueAt,
        paidAt: confirmation[0] as DateTime,
        note: (confirmation[1] as String).trim(),
      );
      return result.match((failure) => failure.message, (activity) => null);
    });
    if (!completed || !mounted) return;
    final updated = _expenses
        .where((value) => value.id == expense.id)
        .firstOrNull;
    if (updated != null && updated.dueAt != expense.dueAt) {
      await RecurringNotificationService.instance.schedule(updated);
    } else {
      await RecurringNotificationService.instance.cancel(expense.id);
    }
  }

  Future<void> _skip(RecurringExpense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pular este vencimento?'),
        content: const Text(
          'Nenhuma despesa será criada. A próxima data será calculada a partir deste vencimento.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pular'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final completed = await _run(expense.id, () async {
      final result = await getIt<RecurringExpenseRepository>().skipOccurrence(
        expense: expense,
        dueAt: expense.dueAt,
      );
      return result.match((failure) => failure.message, (_) => null);
    });
    if (!completed || !mounted) return;
    final updated = _expenses
        .where((value) => value.id == expense.id)
        .firstOrNull;
    if (updated != null && updated.dueAt != expense.dueAt) {
      await RecurringNotificationService.instance.schedule(updated);
    } else {
      await RecurringNotificationService.instance.cancel(expense.id);
    }
  }

  Future<void> _toggle(RecurringExpense expense) async {
    final next = expense.status == RecurringExpenseStatus.active
        ? RecurringExpenseStatus.paused
        : RecurringExpenseStatus.active;
    final result = await getIt<RecurringExpenseRepository>().setStatus(
      expense.id,
      next,
    );
    if (!mounted) return;
    await result.match((failure) async => _message(failure.message), (_) async {
      if (next == RecurringExpenseStatus.paused) {
        await RecurringNotificationService.instance.cancel(expense.id);
      }
      await _load();
      final updated = _expenses
          .where((value) => value.id == expense.id)
          .firstOrNull;
      if (updated?.status == RecurringExpenseStatus.active) {
        await RecurringNotificationService.instance.schedule(updated!);
      }
    });
  }

  Future<void> _archive(RecurringExpense expense) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Arquivar recorrência?'),
        content: const Text('O histórico já confirmado será mantido.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Arquivar'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final result = await getIt<RecurringExpenseRepository>().setStatus(
      expense.id,
      RecurringExpenseStatus.archived,
    );
    if (!mounted) return;
    await result.match((failure) async => _message(failure.message), (_) async {
      await RecurringNotificationService.instance.cancel(expense.id);
      await _load();
    });
  }

  Future<bool> _run(String id, Future<String?> Function() action) async {
    setState(() => _busy.add(id));
    final error = await action();
    if (!mounted) return false;
    setState(() => _busy.remove(id));
    if (error != null) {
      _message(error);
      return false;
    }
    await _load();
    return true;
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final active = _expenses
        .where((item) => item.status == RecurringExpenseStatus.active)
        .toList();
    final paused = _expenses
        .where((item) => item.status == RecurringExpenseStatus.paused)
        .toList();
    final archived = _expenses
        .where((item) => item.status == RecurringExpenseStatus.archived)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Despesas recorrentes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('Adicionar'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Tentar novamente'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  if (_notificationsAllowed == false &&
                      _expenses.any(
                        (item) =>
                            item.notify &&
                            item.status == RecurringExpenseStatus.active,
                      ))
                    Card(
                      color: const Color(0xFFFFF4DB),
                      child: ListTile(
                        leading: const Icon(Icons.notifications_off_outlined),
                        title: const Text('Notificações desativadas'),
                        subtitle: const Text(
                          'As despesas continuam em A vencer. Ative os lembretes nos ajustes do aparelho.',
                        ),
                        trailing: TextButton(
                          onPressed: _openNotificationSettings,
                          child: const Text('Ajustes'),
                        ),
                      ),
                    ),
                  Card(
                    color: Colors.white,
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'As recorrências não alteram o saldo. O lançamento só aparece no histórico quando você confirma o pagamento.',
                      ),
                    ),
                  ),
                  if (active.isEmpty && paused.isEmpty && archived.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Nenhuma despesa recorrente cadastrada.'),
                    ),
                  if (active.isNotEmpty) ...[
                    _section('A vencer', active),
                    ...active.map(_tile),
                  ],
                  if (paused.isNotEmpty) ...[
                    _section('Pausadas', paused),
                    ...paused.map(_tile),
                  ],
                  if (archived.isNotEmpty) ...[
                    _section('Arquivadas', archived),
                    ...archived.map(_tile),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _section(String title, List<RecurringExpense> values) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(
      '$title (${values.length})',
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );

  Widget _tile(RecurringExpense expense) {
    final overdue =
        expense.status == RecurringExpenseStatus.active &&
        expense.dueAt.isBefore(DateTime.now());
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.description,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${expense.category} · ${_frequencyName(expense.frequency)}',
                      ),
                    ],
                  ),
                ),
                Text(
                  formatCurrencyCents(expense.amountCents),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${overdue ? 'Vencida' : 'Próximo vencimento'} · ${MaterialLocalizations.of(context).formatMediumDate(expense.dueAt)}${expense.notify ? (_notificationsAllowed == false ? ' · lembrete desativado' : ' · lembrete local') : ''}',
              style: TextStyle(
                color: overdue ? Colors.deepOrange : Colors.black54,
              ),
            ),
            if (expense.status != RecurringExpenseStatus.archived)
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 4,
                children: [
                  if (expense.status == RecurringExpenseStatus.active)
                    TextButton(
                      onPressed: _busy.contains(expense.id)
                          ? null
                          : () => _pay(expense),
                      child: const Text('Marcar como paga'),
                    ),
                  if (expense.status == RecurringExpenseStatus.active)
                    TextButton(
                      onPressed: _busy.contains(expense.id)
                          ? null
                          : () => _skip(expense),
                      child: const Text('Pular ocorrência'),
                    ),
                  IconButton(
                    tooltip: 'Editar',
                    onPressed: _busy.contains(expense.id)
                        ? null
                        : () => _edit(expense),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) => value == 'archive'
                        ? _archive(expense)
                        : _toggle(expense),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          expense.status == RecurringExpenseStatus.active
                              ? 'Pausar'
                              : 'Reativar',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'archive',
                        child: Text('Arquivar'),
                      ),
                    ],
                  ),
                ],
              ),
            if (_busy.contains(expense.id)) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

String _frequencyName(RecurrenceFrequency value) => switch (value) {
  RecurrenceFrequency.weekly => 'Semanal',
  RecurrenceFrequency.monthly => 'Mensal',
  RecurrenceFrequency.yearly => 'Anual',
};

String? _optionIdForCategory(List<CustomOption> options, String category) {
  for (final option in options) {
    if (option.name == category) return option.id;
  }
  return null;
}

String _moneyText(int cents) =>
    (cents / 100).toStringAsFixed(2).replaceAll('.', ',');
int? _parseCents(String value) {
  var normalized = value.trim();
  if (normalized.contains(',')) {
    normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
  }
  final amount = double.tryParse(normalized);
  if (amount == null ||
      !amount.isFinite ||
      amount <= 0 ||
      amount > 1000000000) {
    return null;
  }
  return (amount * 100).round();
}
