import 'package:flutter/material.dart';
import 'package:renda_na_rota/core/di/injection_container.dart';
import 'package:renda_na_rota/features/activities/presentation/components/activity_formatters.dart';
import 'package:renda_na_rota/features/vehicles/domain/driver_vehicle.dart';
import 'package:renda_na_rota/features/vehicles/domain/vehicle_repository.dart';

class VehiclesPage extends StatefulWidget {
  const VehiclesPage({super.key});

  @override
  State<VehiclesPage> createState() => _VehiclesPageState();
}

class _VehiclesPageState extends State<VehiclesPage> {
  List<DriverVehicle> _vehicles = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final result = await getIt<VehicleRepository>().getVehicles();
    if (!mounted) return;
    result.fold((failure) => setState(() { _loading = false; _error = failure.message; }), (values) {
      setState(() { _vehicles = values; _loading = false; });
    });
  }

  Future<void> _edit([DriverVehicle? vehicle]) async {
    final name = TextEditingController(text: vehicle?.name ?? '');
    final make = TextEditingController(text: vehicle?.make ?? '');
    final model = TextEditingController(text: vehicle?.model ?? '');
    final year = TextEditingController(text: vehicle?.year?.toString() ?? '');
    final rate = TextEditingController(text: _moneyText(vehicle?.fuelCostPerKmCents ?? defaultFuelCostPerKmCents));
    final form = GlobalKey<FormState>();
    final values = await showDialog<List<String>?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(vehicle == null ? 'Novo veículo' : 'Editar veículo'),
        content: Form(key: form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'Nome curto'), validator: (value) => DriverVehicle.validateName(value ?? '')),
          TextFormField(controller: make, decoration: const InputDecoration(labelText: 'Marca (opcional)')),
          TextFormField(controller: model, decoration: const InputDecoration(labelText: 'Modelo (opcional)')),
          TextFormField(controller: year, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ano (opcional)'), validator: (value) {
            if (value == null || value.trim().isEmpty) return null;
            final parsed = int.tryParse(value);
            if (parsed == null || parsed < 1886 || parsed > DateTime.now().year + 1) return 'Informe um ano válido.';
            return null;
          }),
          TextFormField(controller: rate, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Combustível por km', prefixText: 'R\$ '), validator: (value) => _parseCents(value ?? '') == null ? 'Informe um custo válido.' : null),
        ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(context, [name.text, make.text, model.text, year.text, rate.text]); }, child: const Text('Salvar')),
        ],
      ),
    );
    name.dispose(); make.dispose(); model.dispose(); year.dispose(); rate.dispose();
    if (values == null) return;
    final now = DateTime.now();
    final saved = await getIt<VehicleRepository>().saveVehicle(DriverVehicle(
      id: vehicle?.id ?? '',
      name: values[0],
      make: values[1],
      model: values[2],
      year: values[3].trim().isEmpty ? null : int.tryParse(values[3]),
      fuelCostPerKmCents: _parseCents(values[4]) ?? defaultFuelCostPerKmCents,
      note: vehicle?.note ?? '',
      isArchived: false,
      createdAt: vehicle?.createdAt ?? now,
      updatedAt: now,
    ));
    if (!mounted) return;
    saved.fold((failure) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message))), (_) => _load());
  }

  Future<void> _archive(DriverVehicle vehicle) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Arquivar veículo?'),
      content: const Text('Ele não poderá ser escolhido em novas corridas. Corridas antigas continuam vinculadas a ele.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Arquivar'))],
    ));
    if (confirmed != true) return;
    final result = await getIt<VehicleRepository>().archiveVehicle(vehicle.id);
    if (!mounted) return;
    result.fold((failure) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message))), (_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _vehicles.where((vehicle) => !vehicle.isArchived).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Veículos')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: activeCount >= maxActiveVehicles ? null : () => _edit(),
        icon: const Icon(Icons.add), label: const Text('Adicionar'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), const SizedBox(height: 12), FilledButton(onPressed: _load, child: const Text('Tentar novamente'))]))
              : ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
                  Text('$activeCount de $maxActiveVehicles veículos ativos'),
                  const SizedBox(height: 12),
                  if (_vehicles.isEmpty) const Text('Cadastre um veículo para preencher automaticamente o custo por km em novas corridas.'),
                  for (final vehicle in _vehicles) Card(color: Colors.white, child: ListTile(
                    leading: const Icon(Icons.directions_car_outlined),
                    title: Text(vehicle.name),
                    subtitle: Text([
                      if (vehicle.make.isNotEmpty || vehicle.model.isNotEmpty) '${vehicle.make} ${vehicle.model}'.trim(),
                      'Combustível: ${formatCurrencyCents(vehicle.fuelCostPerKmCents)}/km',
                      if (vehicle.year != null) '${vehicle.year}',
                      if (vehicle.isArchived) 'Arquivado',
                    ].join(' · ')),
                    isThreeLine: true,
                    trailing: vehicle.isArchived ? const Icon(Icons.archive_outlined) : PopupMenuButton<String>(
                      onSelected: (action) => action == 'edit' ? _edit(vehicle) : _archive(vehicle),
                      itemBuilder: (context) => const [PopupMenuItem(value: 'edit', child: Text('Editar')), PopupMenuItem(value: 'archive', child: Text('Arquivar'))],
                    ),
                  )),
                ]),
    );
  }
}

int? _parseCents(String value) {
  var text = value.trim();
  if (text.isEmpty) return null;
  if (text.contains(',')) text = text.replaceAll('.', '').replaceAll(',', '.');
  final amount = double.tryParse(text);
  if (amount == null || !amount.isFinite || amount < 0) return null;
  return (amount * 100).round();
}

String _moneyText(int cents) => (cents / 100).toStringAsFixed(2).replaceAll('.', ',');
