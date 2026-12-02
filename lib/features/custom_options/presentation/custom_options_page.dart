import 'package:flutter/material.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option.dart';
import 'package:renda_na_rota/features/custom_options/domain/custom_option_repository.dart';

class CustomOptionsPage extends StatefulWidget {
  const CustomOptionsPage({super.key});

  @override
  State<CustomOptionsPage> createState() => _CustomOptionsPageState();
}

class _CustomOptionsPageState extends State<CustomOptionsPage> {
  CustomOptionType _type = CustomOptionType.platform;
  List<CustomOption> _options = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final result = await getIt<CustomOptionRepository>().getOptions();
    if (!mounted) return;
    result.fold((failure) => setState(() { _loading = false; _error = failure.message; }), (options) {
      setState(() { _options = options; _loading = false; });
    });
  }

  Future<void> _edit([CustomOption? option]) async {
    final controller = TextEditingController(text: option?.name ?? '');
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(option == null ? 'Nova opção' : 'Renomear opção'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Nome'),
            validator: (value) => CustomOption.validateName(value ?? ''),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(context, controller.text);
          }, child: const Text('Salvar')),
        ],
      ),
    );
    controller.dispose();
    if (name == null) return;
    final result = await getIt<CustomOptionRepository>().saveOption(type: _type, name: name, id: option?.id);
    if (!mounted) return;
    result.fold(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message))),
      (_) => _load(),
    );
  }

  Future<void> _archive(CustomOption option) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Arquivar opção?'),
        content: const Text('Ela deixa de aparecer em novos lançamentos. Os nomes salvos nos lançamentos antigos permanecem iguais.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Arquivar')),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await getIt<CustomOptionRepository>().archiveOption(option.id);
    if (!mounted) return;
    result.fold(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message))),
      (_) => _load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final defaults = _type == CustomOptionType.platform ? defaultPlatforms : defaultExpenseCategories;
    final options = _options.where((option) => option.type == _type).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Plataformas e categorias')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Adicionar'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: SegmentedButton<CustomOptionType>(
            segments: const [
              ButtonSegment(value: CustomOptionType.platform, label: Text('Plataformas')),
              ButtonSegment(value: CustomOptionType.expenseCategory, label: Text('Despesas')),
            ],
            selected: {_type},
            showSelectedIcon: false,
            onSelectionChanged: (selection) => setState(() => _type = selection.first),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), const SizedBox(height: 12), FilledButton(onPressed: _load, child: const Text('Tentar novamente'))]))
                  : ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 100), children: [
                      Text('Padrões do app', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      for (final name in defaults) ListTile(leading: const Icon(Icons.lock_outline), title: Text(name), subtitle: const Text('Opção padrão · não pode ser alterada')),
                      const SizedBox(height: 16),
                      Text('Personalizadas', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      if (options.isEmpty) const Text('Nenhuma opção personalizada. Use Adicionar para criar uma.'),
                      for (final option in options) Card(color: Colors.white, child: ListTile(
                        title: Text(option.name),
                        subtitle: Text(option.isArchived ? 'Arquivada' : 'Disponível para novos lançamentos'),
                        trailing: option.isArchived
                            ? const Icon(Icons.archive_outlined)
                            : PopupMenuButton<String>(
                                onSelected: (action) => action == 'rename' ? _edit(option) : _archive(option),
                                itemBuilder: (context) => const [
                                  PopupMenuItem(value: 'rename', child: Text('Renomear')),
                                  PopupMenuItem(value: 'archive', child: Text('Arquivar')),
                                ],
                              ),
                      )),
                      const SizedBox(height: 12),
                      Text('Até $maxCustomOptionsPerType opções personalizadas por tipo. Opções arquivadas continuam nos registros antigos.'),
                    ]),
        ),
      ]),
    );
  }
}
