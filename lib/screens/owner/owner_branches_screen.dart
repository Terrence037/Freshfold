import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../widgets.dart';
import '../../widgets/fresh_map.dart';
import 'branch_location_picker.dart';
import 'owner_staff_screen.dart';

/// Branch management. Owners see every branch; a manager sees only their own
/// and cannot add branches or change the shop name.
class OwnerBranchesScreen extends StatelessWidget {
  const OwnerBranchesScreen({super.key});

  Future<void> _editShopName(BuildContext context, AppState state) async {
    final text = await promptText(
      context,
      title: 'Shop name',
      label: 'Business name',
      initial: state.shopName,
    );
    if (text == null || !context.mounted) return;
    final ok = await state.setShopName(text);
    if (!context.mounted) return;
    showMsg(context, ok ? 'Shop name updated.' : 'Enter a valid shop name.');
  }

  Future<void> _editHours(BuildContext context, Branch b) async {
    final state = context.read<AppState>();
    final text = await promptText(
      context,
      title: 'Set hours',
      label: 'Opening hours',
      initial: b.hours,
    );
    if (text == null) return;
    await state.setBranchHours(b, text);
  }

  Future<void> _requestExpansion(BuildContext context) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => const _ExpansionDialog(),
    );
    if (sent == true && context.mounted) {
      showMsg(context, 'Expansion request sent to the developer.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final isOwner = state.isOwner;
    final n = state.now;
    final today = DateTime(n.year, n.month, n.day);
    final branches = isOwner
        ? state.branches
        : state.branches.where((b) => b.id == state.myBranchId).toList();
    final located = [
      for (final b in branches)
        if (b.hasLocation) b,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(isOwner ? 'Branches' : 'My branch')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isOwner)
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Shop name',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          state.shopName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => _editShopName(context, state),
                    child: const Text('Edit'),
                  ),
                ],
              ),
            ),
          if (located.isNotEmpty) ...[
            FreshMap(
              height: 190,
              semanticLabel: 'Map of branches',
              pins: [
                for (final b in located)
                  MapPin(lat: b.lat!, lng: b.lng!, label: b.name),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (branches.isEmpty)
            const EmptyState(
              icon: Icons.store_outlined,
              title: 'No branches yet',
              message: 'Add your first branch to start taking orders.',
              compact: true,
            ),
          for (final b in branches)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          b.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      InfoBadge(
                        b.active ? 'Open for booking' : 'Closed',
                        icon: b.active ? Icons.check_circle_outline : Icons.block,
                        on: b.active,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(b.address),
                  Text('Hours: ${b.hours}'),
                  Text(
                    'Orders today: ${state.ordersForBranch(b.id).where((o) => !o.createdAt.isBefore(today)).length}',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const Divider(height: 24),
                  OptionSwitch(
                    icon: Icons.delivery_dining,
                    title: 'Pick-up and delivery',
                    description: b.offersDelivery
                        ? 'Riders collect and return laundry. Customers can also drop off.'
                        : 'Off: customers drop off and collect at the shop.',
                    value: b.offersDelivery,
                    onChanged: (v) async {
                      final ok = await state.setBranchOptions(b, delivery: v);
                      if (!context.mounted) return;
                      showMsg(
                        context,
                        ok
                            ? (v
                                  ? 'Delivery is on for ${b.name}.'
                                  : 'Delivery is off for ${b.name}.')
                            : 'Could not save the change.',
                      );
                    },
                  ),
                  OptionSwitch(
                    icon: Icons.back_hand_outlined,
                    title: 'Hand wash',
                    description: b.offersHandwash
                        ? 'Hand wash services show for customers of this branch.'
                        : 'Off: hand wash services are hidden at this branch.',
                    value: b.offersHandwash,
                    onChanged: (v) async {
                      final ok = await state.setBranchOptions(b, handwash: v);
                      if (!context.mounted) return;
                      showMsg(
                        context,
                        ok
                            ? (v
                                  ? 'Hand wash is on for ${b.name}.'
                                  : 'Hand wash is off for ${b.name}.')
                            : 'Could not save the change.',
                      );
                    },
                  ),
                  Wrap(
                    spacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: () => _editHours(context, b),
                        icon: const Icon(Icons.schedule),
                        label: const Text('Set hours'),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BranchLocationPicker(branch: b),
                          ),
                        ),
                        icon: const Icon(Icons.place_outlined),
                        label: Text(
                          b.hasLocation ? 'Move on map' : 'Set map location',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => OwnerStaffScreen(
                              initialBranchId: b.id,
                              fixedBranchId: isOwner ? null : b.id,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.badge_outlined),
                        label: const Text('Staff & attendance'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (isOwner) ...[
            OutlinedButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const _AddBranchDialog(),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add branch'),
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'Request expansion',
              onPressed: () => _requestExpansion(context),
            ),
            const SizedBox(height: 8),
            Text(
              'Expansion requests (new branch, service category, or feature module) are sent to the developer for activation and billing.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SectionTitle('Expansion requests'),
            if (state.expansionRequests.isEmpty)
              Text(
                'No requests yet.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              )
            else
              for (final r in state.expansionRequests.reversed)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.type,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (r.note.isNotEmpty) Text(r.note),
                      Text(
                        '${r.status} \u00b7 ${shortDate(r.time)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _AddBranchDialog extends StatefulWidget {
  const _AddBranchDialog();

  @override
  State<_AddBranchDialog> createState() => _AddBranchDialogState();
}

class _AddBranchDialogState extends State<_AddBranchDialog> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _hours = TextEditingController(text: '8 AM to 8 PM');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final err = await context.read<AppState>().addBranch(
      name: _name.text,
      address: _address.text,
      hours: _hours.text,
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
    return AlertDialog(
      title: const Text('Add branch'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Branch name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _hours,
              decoration: const InputDecoration(labelText: 'Opening hours'),
            ),
            const SizedBox(height: 6),
            Text(
              'You can turn delivery and hand wash on and set the map location after adding the branch.',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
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

class _ExpansionDialog extends StatefulWidget {
  const _ExpansionDialog();

  @override
  State<_ExpansionDialog> createState() => _ExpansionDialogState();
}

class _ExpansionDialogState extends State<_ExpansionDialog> {
  static const _types = [
    'New branch',
    'New service category',
    'New feature module',
  ];
  String _type = _types.first;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request expansion'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButton<String>(
            value: _type,
            isExpanded: true,
            items: [
              for (final t in _types)
                DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _note,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Details (optional)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            await context.read<AppState>().requestExpansion(_type, _note.text);
            if (!context.mounted) return;
            Navigator.pop(context, true);
          },
          child: const Text('Send request'),
        ),
      ],
    );
  }
}
