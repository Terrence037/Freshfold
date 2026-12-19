import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../widgets.dart';

class OwnerOrdersScreen extends StatefulWidget {
  const OwnerOrdersScreen({
    super.key,
    this.filter,
    this.onFilterChanged,
    this.branchId,
  });

  final String? filter;
  final ValueChanged<String>? onFilterChanged;
  final String? branchId;

  @override
  State<OwnerOrdersScreen> createState() => _OwnerOrdersScreenState();
}

class _OwnerOrdersScreenState extends State<OwnerOrdersScreen> {
  static const _filters = ['All', 'New', 'In progress', 'Ready', 'Done'];
  late String _localFilter = widget.filter ?? 'New';
  String _query = '';

  String get _activeFilter => widget.filter ?? _localFilter;

  void _setFilter(String f) {
    if (widget.onFilterChanged != null) {
      widget.onFilterChanged!(f);
    } else {
      setState(() => _localFilter = f);
    }
  }

  bool _inFilter(Order o, String f) {
    switch (f) {
      case 'New':
        return !o.accepted;
      case 'In progress':
        return o.accepted &&
            (o.status == OrderStatus.placed ||
                o.status == OrderStatus.pickedUp ||
                o.status == OrderStatus.washing);
      case 'Ready':
        return o.status == OrderStatus.ready ||
            o.status == OrderStatus.outForDelivery;
      case 'Done':
        return o.status == OrderStatus.completed;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final all = state.ordersForBranch(widget.branchId);
    final q = _query.trim().toLowerCase();
    final shown = all
        .where((o) => _inFilter(o, _activeFilter))
        .where(
          (o) =>
              q.isEmpty ||
              o.id.toLowerCase().contains(q) ||
              o.customerName.toLowerCase().contains(q),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search order no. or customer',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in _filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        f == 'All' || f == 'Done'
                            ? f
                            : '$f (${all.where((o) => _inFilter(o, f)).length})',
                      ),
                      selected: _activeFilter == f,
                      onSelected: (_) => _setFilter(f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(
                      'No orders in this list.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: shown.length,
                    itemBuilder: (_, i) => _OwnerOrderCard(order: shown[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _OwnerOrderCard extends StatelessWidget {
  const _OwnerOrderCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OwnerOrderDetail(orderId: o.id),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${o.id}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  o.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusChip(o.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(o.summary),
          Text(
            'Pickup: ${shortDate(o.pickupDate)}, ${o.slot}',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${money(o.total)} \u00b7 ${o.paid ? 'Paid' : 'Cash'}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (!o.accepted) ...[
                FilledButton(
                  onPressed: () async {
                    final ok = await context.read<AppState>().acceptOrder(o);
                    if (!context.mounted) return;
                    showMsg(
                      context,
                      ok
                          ? 'Order ${o.id} accepted. The customer was notified.'
                          : 'The order could not be accepted.',
                    );
                  },
                  child: const Text('Accept'),
                ),
                const SizedBox(width: 8),
              ],
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => OwnerOrderDetail(orderId: o.id),
                  ),
                ),
                child: const Text('View'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class OwnerOrderDetail extends StatefulWidget {
  const OwnerOrderDetail({super.key, required this.orderId});
  final String orderId;

  @override
  State<OwnerOrderDetail> createState() => _OwnerOrderDetailState();
}

class _OwnerOrderDetailState extends State<OwnerOrderDetail> {
  final _weight = TextEditingController();
  OrderStatus? _selected;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _updateWeight(Order o) async {
    final kg = double.tryParse(_weight.text.trim());
    if (kg == null || kg <= 0) {
      showMsg(context, 'Enter a valid weight in kilograms.');
      return;
    }
    final ok = await context.read<AppState>().updateWeight(o, kg);
    if (!mounted) return;
    showMsg(
      context,
      ok
          ? 'Price updated. New total: ${money(o.total)}'
          : 'This order has no weight-based service.',
    );
  }

  Future<void> _save(Order o) async {
    final target = _selected ?? o.status;
    if (!o.accepted) {
      showMsg(context, 'Accept the order first.');
      return;
    }
    if (target == o.status) {
      showMsg(context, 'Select the next status first.');
      return;
    }
    final ok = await context.read<AppState>().setStatus(o, target);
    if (!mounted) return;
    setState(() => _selected = null);
    showMsg(
      context,
      ok
          ? 'Status saved. The customer was notified.'
          : 'That status change is not allowed.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final o = state.orderById(widget.orderId);
    if (o == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Order not found.')),
      );
    }
    final next = o.status.next;
    final items = <OrderStatus>[o.status, ?next];
    final value = items.contains(_selected) ? _selected : o.status;

    return Scaffold(
      appBar: AppBar(title: Text('Order #${o.id}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.customerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(o.customerPhone),
                      Text(o.address),
                      if (o.note.isNotEmpty)
                        Text(
                          'Note: ${o.note}',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                StatusChip(o.status),
              ],
            ),
          ),
          AppCard(
            child: Column(
              children: [
                for (final l in o.lines)
                  InfoRow(
                    '${l.name} (${qtyLabel(l.qty, l.unit)} at ${money(l.price)})',
                    money(l.amount),
                  ),
                InfoRow('Pickup and delivery fee', money(o.deliveryFee)),
                const Divider(),
                InfoRow('Total', money(o.total), bold: true),
                InfoRow('Payment', o.paid ? '${o.payment} (paid)' : o.payment),
                InfoRow('Pickup', '${shortDate(o.pickupDate)}, ${o.slot}'),
              ],
            ),
          ),
          if (!o.accepted)
            BigButton(
              label: 'Accept order',
              onPressed: () async {
                final ok = await state.acceptOrder(o);
                if (!context.mounted) return;
                showMsg(
                  context,
                  ok
                      ? 'Order accepted. The customer was notified.'
                      : 'The order could not be accepted.',
                );
              },
            ),
          const SectionTitle('Weigh and update price'),
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _weight,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Actual weight (kg)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => _updateWeight(o),
                  child: const Text('Update price'),
                ),
              ],
            ),
          ),
          const SectionTitle('Update status'),
          AppCard(
            child: Column(
              children: [
                DropdownButton<OrderStatus>(
                  value: value,
                  isExpanded: true,
                  items: [
                    for (final s in items)
                      DropdownMenuItem<OrderStatus>(
                        value: s,
                        child: Text(s.label),
                      ),
                  ],
                  onChanged: o.accepted && next != null
                      ? (v) => setState(() => _selected = v)
                      : null,
                ),
                const SizedBox(height: 10),
                BigButton(
                  label: 'Save status',
                  onPressed: next == null ? null : () => _save(o),
                ),
                const SizedBox(height: 8),
                Text(
                  'The customer is notified each time the status changes. A stage cannot be skipped.',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Status history'),
          AppCard(child: StatusTimeline(order: o)),
        ],
      ),
    );
  }
}