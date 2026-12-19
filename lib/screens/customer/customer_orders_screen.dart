import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets.dart';
import '../../widgets/order_map_card.dart';

void openOrder(BuildContext context, String orderId) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => OrderTrackingScreen(orderId: orderId),
    ),
  );
}

class OrderTile extends StatelessWidget {
  const OrderTile({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      onTap: () => openOrder(context, order.id),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#${order.id}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  order.summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                Text(
                  shortDate(order.createdAt),
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                money(order.total),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              StatusChip(order.status, delivery: order.delivery),
            ],
          ),
        ],
      ),
    );
  }
}

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context) {
    final order = context.watch<AppState>().orderById(orderId);
    final scheme = Theme.of(context).colorScheme;
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Order not found.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('Order #${order.id}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: StatusChip(order.status, delivery: order.delivery),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Placed ${shortDate(order.createdAt)}, ${timeLabel(order.createdAt)}',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          AppCard(child: StatusTimeline(order: order)),
          OrderMapCard(order: order),
          const SectionTitle('Order details'),
          AppCard(
            child: Column(
              children: [
                for (final l in order.lines)
                  InfoRow(
                    '${l.name} (${qtyLabel(l.qty, l.unit)})',
                    money(l.amount),
                  ),
                if (order.delivery)
                  InfoRow('Pickup and delivery fee', money(order.deliveryFee)),
                const Divider(),
                InfoRow('Total', money(order.total), bold: true),
                InfoRow(
                  'Payment',
                  order.paid ? '${order.payment} (paid)' : order.payment,
                ),
                InfoRow(
                  'Handling',
                  order.delivery
                      ? 'Rider pick-up and delivery'
                      : 'Drop-off and collect at the shop',
                ),
                InfoRow(
                  order.delivery ? 'Pickup' : 'Drop-off',
                  '${shortDate(order.pickupDate)}, ${order.slot}',
                ),
                InfoRow(order.delivery ? 'Address' : 'Branch', order.address),
              ],
            ),
          ),
          _FeedbackCard(order: order),
        ],
      ),
    );
  }
}

class _FeedbackCard extends StatefulWidget {
  const _FeedbackCard({required this.order});
  final Order order;

  @override
  State<_FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends State<_FeedbackCard> {
  int _stars = 0;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await context.read<AppState>().submitFeedback(
      widget.order,
      _stars,
      _comment.text,
    );
    if (!mounted) return;
    showMsg(
      context,
      ok ? 'Thank you for your feedback!' : 'Feedback could not be saved.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    if (o.rating != null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your feedback',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  Icon(
                    i <= o.rating! ? Icons.star : Icons.star_border,
                    color: colors.star,
                  ),
              ],
            ),
            if ((o.feedback ?? '').isNotEmpty) Text(o.feedback!),
          ],
        ),
      );
    }
    final enabled = o.status == OrderStatus.completed;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rate your order',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          if (!enabled)
            Text(
              'Available after delivery',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i star${i == 1 ? '' : 's'}',
                  onPressed: enabled ? () => setState(() => _stars = i) : null,
                  icon: Icon(
                    _stars >= i ? Icons.star : Icons.star_border,
                    color: enabled ? colors.star : scheme.outline,
                  ),
                ),
            ],
          ),
          TextField(
            controller: _comment,
            enabled: enabled,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Comment (optional)'),
          ),
          const SizedBox(height: 10),
          BigButton(
            label: 'Submit feedback',
            onPressed: enabled && _stars > 0 ? _submit : null,
          ),
        ],
      ),
    );
  }
}

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  Widget _list(BuildContext context, List<Order> orders, String empty) {
    if (orders.isEmpty) {
      return EmptyState(
        icon: Icons.local_laundry_service_outlined,
        title: empty,
        message: 'When you book a service you can follow every step here.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [for (final o in orders) OrderTile(order: o)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<AppState>().myOrders;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My orders'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Active'),
              Tab(text: 'Completed'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _list(
              context,
              orders.where((o) => o.isActive).toList(),
              'No active orders.',
            ),
            _list(
              context,
              orders.where((o) => !o.isActive).toList(),
              'No completed orders yet.',
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              children: [
                InfoRow('Name', user?.name ?? ''),
                InfoRow('Email', user?.email ?? ''),
                InfoRow('Mobile', user?.phone ?? ''),
              ],
            ),
          ),
          const SizedBox(height: 10),
          BigButton(
            label: 'Log out',
            outlined: true,
            icon: Icons.logout,
            onPressed: () {
              Navigator.of(context).popUntil((r) => r.isFirst);
              state.logout();
            },
          ),
        ],
      ),
    );
  }
}