import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../cloudinary_service.dart';
import '../../config.dart';
import '../../models.dart';
import '../../widgets.dart';
import '../detergent_inventory_screen.dart';

class OwnerServicesScreen extends StatelessWidget {
  const OwnerServicesScreen({super.key});

  Future<void> _changePhoto(BuildContext context, Service s) async {
    final state = context.read<AppState>();
    if (!cloudinaryConfigured) {
      showMsg(
        context,
        'Cloudinary is not set up yet. Fill in lib/config.dart.',
      );
      return;
    }
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );
      if (picked == null || !context.mounted) return;
      showMsg(context, 'Uploading photo...');
      final url = await uploadImage(picked.path);
      await state.setServiceImage(s, url);
      if (!context.mounted) return;
      showMsg(context, 'Photo updated.');
    } catch (e) {
      if (!context.mounted) return;
      showMsg(
        context,
        'Photo upload failed. Check your connection and settings.',
      );
    }
  }

  Future<void> _editPrice(BuildContext context, Service s) async {
    final state = context.read<AppState>();
    final text = await promptText(
      context,
      title: 'Edit price',
      label: 'Price per ${unitText(s.unit)}',
      initial: s.price.toStringAsFixed(2),
      number: true,
    );
    if (text == null || !context.mounted) return;
    final p = double.tryParse(text.trim());
    final ok = p != null && await state.setServicePrice(s, p);
    if (!context.mounted) return;
    if (!ok) {
      showMsg(context, 'Enter a valid price.');
    } else {
      showMsg(context, 'Price updated.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final isOwner = state.isOwner;
    final lowCount = state.lowStockDetergents().length;
    // A manager sees the shared services and their own branch's.
    final list = [
      for (final s in state.services)
        if (isOwner || s.branchId == 'all' || s.branchId == state.myBranchId) s,
    ];
    String scopeText(Service s) {
      if (s.branchId == 'all') return 'All branches';
      return state.branchById(s.branchId)?.name ?? 'One branch';
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Services and prices'),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Detergent inventory',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DetergentInventoryScreen(),
                ),
              ),
              icon: Badge(
                isLabelVisible: lowCount > 0,
                label: Text('$lowCount'),
                child: const Icon(Icons.cleaning_services_outlined),
              ),
            ),
          IconButton(
            tooltip: 'Add service',
            icon: const Icon(Icons.add),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const _AddServiceDialog(),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (list.isEmpty)
            const EmptyState(
              icon: Icons.local_laundry_service_outlined,
              title: 'No services yet',
              message: 'Tap + to add the first service for your customers.',
              compact: true,
            ),
          for (final s in list)
            AppCard(
              child: Row(
                children: [
                  ServiceImage(service: s, size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text('${money(s.price)} per ${unitText(s.unit)}'),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            InfoBadge(scopeText(s), icon: Icons.store_outlined),
                            if (s.isHandwash)
                              const InfoBadge(
                                'Hand wash',
                                icon: Icons.back_hand_outlined,
                              ),
                          ],
                        ),
                        if (state.canEditService(s))
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: () => _editPrice(context, s),
                                child: const Text('Edit price'),
                              ),
                              TextButton(
                                onPressed: () => _changePhoto(context, s),
                                child: const Text('Photo'),
                              ),
                            ],
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Set by the owner',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Switch(
                        value: s.available,
                        onChanged: state.canEditService(s)
                            ? (_) => state.toggleService(s)
                            : null,
                      ),
                      Text(
                        s.available ? 'On' : 'Off',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          if (isOwner)
            Text(
              'New service categories and extra features are activated through an expansion request (see Branches).',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

class _AddServiceDialog extends StatefulWidget {
  const _AddServiceDialog();

  @override
  State<_AddServiceDialog> createState() => _AddServiceDialogState();
}

class _AddServiceDialogState extends State<_AddServiceDialog> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  PriceUnit _unit = PriceUnit.kg;
  String _category = 'Wash';
  String _scope = 'all';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final err = await context.read<AppState>().addService(
      name: _name.text,
      category: _category,
      price: double.tryParse(_price.text.trim()) ?? 0,
      unit: _unit,
      branchId: _scope,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
    } else {
      setState(() => _error = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return AlertDialog(
      title: const Text('Add new service'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Service name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Price'),
            ),
            const SizedBox(height: 10),
            DropdownButton<PriceUnit>(
              value: _unit,
              isExpanded: true,
              items: const [
                DropdownMenuItem(
                  value: PriceUnit.kg,
                  child: Text('Per kilogram'),
                ),
                DropdownMenuItem(
                  value: PriceUnit.item,
                  child: Text('Per item'),
                ),
              ],
              onChanged: (v) => setState(() => _unit = v ?? _unit),
            ),
            if (state.isOwner)
              DropdownButton<String>(
                value: state.branches.any((b) => b.id == _scope) ? _scope : 'all',
                isExpanded: true,
                items: [
                  const DropdownMenuItem(
                    value: 'all',
                    child: Text('Offered at: all branches'),
                  ),
                  for (final b in state.branches)
                    DropdownMenuItem(
                      value: b.id,
                      child: Text('Offered at: ${b.name}'),
                    ),
                ],
                onChanged: (v) => setState(() => _scope = v ?? 'all'),
              ),
            DropdownButton<String>(
              value: _category,
              isExpanded: true,
              items: const [
                DropdownMenuItem(value: 'Wash', child: Text('Category: Wash')),
                DropdownMenuItem(
                  value: 'Hand wash',
                  child: Text('Category: Hand wash'),
                ),
                DropdownMenuItem(
                  value: 'Dry clean',
                  child: Text('Category: Dry clean'),
                ),
                DropdownMenuItem(
                  value: 'Bedding',
                  child: Text('Category: Bedding'),
                ),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ErrorBanner(_error!),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _add, child: const Text('Add')),
      ],
    );
  }
}