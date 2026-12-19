import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../location_service.dart';
import '../../models.dart';
import '../../widgets.dart';
import '../../widgets/order_map_card.dart';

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
                ? const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders in this list',
                    message: 'Try another filter or clear the search.',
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
              StatusChip(o.status, delivery: o.delivery),
            ],
          ),
          const SizedBox(height: 6),
          Text(o.summary),
          Text(
            '${o.delivery ? 'Pickup' : 'Drop-off'}: ${shortDate(o.pickupDate)}, ${o.slot}',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 6),
          InfoBadge(
            o.delivery ? 'Rider service' : 'Customer drop-off',
            icon: o.delivery ? Icons.delivery_dining : Icons.storefront_outlined,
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

  Future<void> _advance(Order o, OrderStatus target) async {
    if (target == OrderStatus.completed) {
      final ok = await confirmAction(
        context,
        title: 'Complete this order?',
        message:
            'Order ${o.id} will be marked completed and the customer can rate it. This cannot be undone.',
        confirmLabel: 'Complete order',
      );
      if (!ok || !mounted) return;
    }
    final ok = await context.read<AppState>().setStatus(o, target);
    if (!mounted) return;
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
    final next = o.nextStatus;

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
                StatusChip(o.status, delivery: o.delivery),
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
                if (o.delivery)
                  InfoRow('Pickup and delivery fee', money(o.deliveryFee)),
                const Divider(),
                InfoRow('Total', money(o.total), bold: true),
                InfoRow('Payment', o.paid ? '${o.payment} (paid)' : o.payment),
                InfoRow(
                  'Handling',
                  o.delivery ? 'Rider pick-up and delivery' : 'Customer drop-off',
                ),
                InfoRow(
                  o.delivery ? 'Pickup' : 'Drop-off',
                  '${shortDate(o.pickupDate)}, ${o.slot}',
                ),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (next == null)
                  Row(
                    children: [
                      Icon(Icons.task_alt, color: scheme.primary),
                      const SizedBox(width: 10),
                      const Expanded(child: Text('This order is complete.')),
                    ],
                  )
                else ...[
                  Text(
                    o.accepted
                        ? 'Next step: ${next.labelFor(o.delivery)}'
                        : 'Accept the order before updating its status.',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  BigButton(
                    label: 'Mark as ${next.labelFor(o.delivery)}',
                    icon: Icons.arrow_forward,
                    onPressed: o.accepted && state.canManageOrder(o)
                        ? () => _advance(o, next)
                        : null,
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
              ],
            ),
          ),
          if (o.delivery &&
              o.accepted &&
              o.status != OrderStatus.completed &&
              state.canManageOrder(o)) ...[
            const SectionTitle('Rider location (optional)'),
            _RiderLocationCard(order: o),
          ],
          OrderMapCard(order: o),
          const SectionTitle('Status history'),
          AppCard(child: StatusTimeline(order: o)),
        ],
      ),
    );
  }
}

/// Lets the rider share a position on the order so the customer can follow
/// the delivery on a map. It is optional and only runs while this screen is
/// open.
class _RiderLocationCard extends StatefulWidget {
  const _RiderLocationCard({required this.order});
  final Order order;

  @override
  State<_RiderLocationCard> createState() => _RiderLocationCardState();
}

class _RiderLocationCardState extends State<_RiderLocationCard> {
  Timer? _timer;
  bool _live = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _share() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final r = await currentLocation();
    if (!mounted) return;
    if (r.ok) {
      await state.updateRiderLocation(widget.order, r.lat!, r.lng!);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = r.ok ? null : r.error;
      if (!r.ok) _setLive(false);
    });
  }

  void _setLive(bool on) {
    _live = on;
    _timer?.cancel();
    _timer = on
        ? Timer.periodic(const Duration(seconds: 20), (_) => _share())
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final o = widget.order;
    final t = o.riderUpdatedAt;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t == null
                ? 'Customers can see your position on their order map once you share it.'
                : 'Last shared at ${timeLabel(t)}.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          BigButton(
            label: 'Share my location now',
            outlined: true,
            icon: Icons.my_location,
            busy: _busy,
            onPressed: _share,
          ),
          OptionSwitch(
            title: 'Keep sharing',
            description: 'Updates every 20 seconds while this screen is open.',
            value: _live,
            onChanged: (v) {
              setState(() => _setLive(v));
              if (v) _share();
            },
          ),
          if (_error != null) ErrorBanner(_error!),
        ],
      ),
    );
  }
}
