import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

enum InventoryFilter { all, lowStock }

class DetergentInventoryScreen extends StatefulWidget {
  const DetergentInventoryScreen({
    super.key,
    this.initialFilter = InventoryFilter.all,
    this.initialBranchId,
  });

  final InventoryFilter initialFilter;
  final String? initialBranchId;

  @override
  State<DetergentInventoryScreen> createState() =>
      _DetergentInventoryScreenState();
}

class _DetergentInventoryScreenState extends State<DetergentInventoryScreen> {
  late InventoryFilter _filter = widget.initialFilter;
  late String? _branchId = widget.initialBranchId;
  String _query = '';

  String _branchLabel(AppState state, String branchId) {
    if (branchId == 'all') return 'All branches';
    return state.branchById(branchId)?.name ?? 'Branch';
  }

  Future<void> _adjust(
    BuildContext context,
    DetergentItem item,
    double delta,
  ) async {
    final state = context.read<AppState>();
    final ok = await state.adjustDetergentStock(item, delta);
    if (!context.mounted) return;
    if (!ok) {
      showMsg(context, 'Unable to update stock.');
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${item.name}: ${delta > 0 ? '+' : ''}${delta.toStringAsFixed(0)} ${item.unit}',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              final current = state.detergents
                  .where((d) => d.id == item.id)
                  .firstOrNull;
              if (current != null) {
                state.adjustDetergentStock(current, -delta);
              }
            },
          ),
        ),
      );
  }

  Future<void> _confirmDelete(BuildContext context, DetergentItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove detergent?'),
        content: Text(
          'Remove "${item.name}" from inventory? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AppState>().deleteDetergent(item.id);
      if (context.mounted) showMsg(context, '${item.name} removed.');
    }
  }

  Future<void> _openForm(
    BuildContext context, {
    DetergentItem? existing,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _DetergentFormSheet(existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = context.appColors;

    final branchItems = state.detergentsForBranch(_branchId);
    final lowCount = branchItems.where((d) => d.needsAttention).length;
    final q = _query.trim().toLowerCase();
    final shown = branchItems.where((item) {
      final matchesFilter =
          _filter == InventoryFilter.all || item.needsAttention;
      final matchesQuery =
          q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.brand.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Detergent inventory')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add detergent'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search detergent, brand, or category',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outline),
                  ),
                  child: DropdownButton<String?>(
                    value: _branchId,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All branches'),
                      ),
                      for (final b in state.branches)
                        DropdownMenuItem<String?>(
                          value: b.id,
                          child: Text(b.name),
                        ),
                    ],
                    onChanged: (v) => setState(() => _branchId = v),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('All (${branchItems.length})'),
                  selected: _filter == InventoryFilter.all,
                  onSelected: (_) =>
                      setState(() => _filter = InventoryFilter.all),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Low / Out ($lowCount)'),
                  selected: _filter == InventoryFilter.lowStock,
                  onSelected: (_) =>
                      setState(() => _filter = InventoryFilter.lowStock),
                ),
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No detergents match your filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: shown.length,
                    itemBuilder: (_, i) {
                      final item = shown[i];
                      final statusColor = item.isOutOfStock
                          ? scheme.error
                          : item.isLowStock
                          ? colors.warning
                          : colors.success;
                      final statusLabel = item.isOutOfStock
                          ? 'Out of stock'
                          : item.isLowStock
                          ? 'Low stock'
                          : 'In stock';

                      return AppCard(
                        selected: item.isOutOfStock,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    Icons.cleaning_services_outlined,
                                    color: scheme.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${item.category}${item.brand.isNotEmpty ? ' · ${item.brand}' : ''} · ${_branchLabel(state, item.branchId)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withAlpha(28),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: TextStyle(
                                      color: statusColor,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: item.fillRatio,
                                minHeight: 8,
                                color: statusColor,
                                backgroundColor: scheme.primaryContainer,
                              ),
                            ),
                            if (item.note.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                item.note,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(
                                  '${item.stock.toStringAsFixed(1)} ${item.unit}',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '  (alert ≤ ${item.minStock.toStringAsFixed(0)} ${item.unit})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const Spacer(),
                                IconButton.outlined(
                                  tooltip: 'Use 1 ${item.unit}',
                                  onPressed: item.stock <= 0
                                      ? null
                                      : () => _adjust(context, item, -1),
                                  icon: const Icon(Icons.remove),
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(44, 44),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton.filledTonal(
                                  tooltip: 'Restock 1 ${item.unit}',
                                  onPressed: () => _adjust(context, item, 1),
                                  icon: const Icon(Icons.add),
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(44, 44),
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: 'More options',
                                  onSelected: (action) {
                                    if (action == 'restock5') {
                                      _adjust(context, item, 5);
                                    } else if (action == 'edit') {
                                      _openForm(context, existing: item);
                                    } else if (action == 'delete') {
                                      _confirmDelete(context, item);
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'restock5',
                                      child: Text('Restock +5 ${item.unit}'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit details'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Remove'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DetergentFormSheet extends StatefulWidget {
  const _DetergentFormSheet({this.existing});
  final DetergentItem? existing;

  @override
  State<_DetergentFormSheet> createState() => _DetergentFormSheetState();
}

class _DetergentFormSheetState extends State<_DetergentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _brand = TextEditingController(text: widget.existing?.brand ?? '');
  late final _stock = TextEditingController(
    text: (widget.existing?.stock ?? 10).toString(),
  );
  late final _min = TextEditingController(
    text: (widget.existing?.minStock ?? 5).toString(),
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');

  late String _category =
      widget.existing?.category ?? AppState.detergentCategories.first;
  late String _unit = widget.existing?.unit ?? AppState.detergentUnits.first;
  late String _branchId = widget.existing?.branchId ?? 'all';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _brand, _stock, _min, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final stock = double.parse(_stock.text.trim());
    final min = double.parse(_min.text.trim());

    final String? err;
    if (widget.existing == null) {
      err = await state.addDetergent(
        name: _name.text,
        brand: _brand.text,
        category: _category,
        stock: stock,
        minStock: min,
        unit: _unit,
        branchId: _branchId,
        note: _note.text,
      );
    } else {
      err = await state.updateDetergent(
        widget.existing!.copyWith(
          name: _name.text,
          brand: _brand.text,
          category: _category,
          stock: stock,
          minStock: min,
          unit: _unit,
          branchId: _branchId,
          note: _note.text,
        ),
      );
    }
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final branches = context.watch<AppState>().branches;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null ? 'Add detergent' : 'Edit detergent',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Product name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _brand,
                decoration: const InputDecoration(labelText: 'Brand (optional)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: AppState.detergentCategories.contains(_category)
                    ? _category
                    : AppState.detergentCategories.first,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final c in AppState.detergentCategories)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue:
                    _branchId == 'all' || branches.any((b) => b.id == _branchId)
                    ? _branchId
                    : 'all',
                decoration: const InputDecoration(labelText: 'Branch'),
                items: [
                  const DropdownMenuItem(
                    value: 'all',
                    child: Text('All branches (shared)'),
                  ),
                  for (final b in branches)
                    DropdownMenuItem(value: b.id, child: Text(b.name)),
                ],
                onChanged: (v) => setState(() => _branchId = v ?? 'all'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Stock'),
                      validator: (v) {
                        final n = double.tryParse(v?.trim() ?? '');
                        return (n == null || n < 0) ? 'Invalid' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _min,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Low alert'),
                      validator: (v) {
                        final n = double.tryParse(v?.trim() ?? '');
                        return (n == null || n < 0) ? 'Invalid' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: AppState.detergentUnits.contains(_unit)
                          ? _unit
                          : AppState.detergentUnits.first,
                      decoration: const InputDecoration(labelText: 'Unit'),
                      items: [
                        for (final u in AppState.detergentUnits)
                          DropdownMenuItem(value: u, child: Text(u)),
                      ],
                      onChanged: (v) => setState(() => _unit = v ?? _unit),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              BigButton(
                label: _saving
                    ? 'Saving...'
                    : (widget.existing == null
                          ? 'Add detergent'
                          : 'Save changes'),
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}