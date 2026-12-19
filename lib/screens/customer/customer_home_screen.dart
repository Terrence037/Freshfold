import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets.dart';
import '../../widgets/fresh_map.dart';
import 'customer_orders_screen.dart';
import 'shop_catalog_screens.dart';

class CustomerHome extends StatelessWidget {
  const CustomerHome({super.key, required this.onOpenOrders});
  final VoidCallback onOpenOrders;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final first = (state.currentUser?.name ?? '').split(' ').first;
    final active = state.myOrders.where((o) => o.isActive).toList();
    final recent = state.myOrders.where((o) => !o.isActive).take(3).toList();
    final located = [
      for (final b in state.branches)
        if (b.active && b.hasLocation) b,
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            HeroHeader(
              icon: Icons.local_laundry_service,
              title: 'Hello, $first',
              subtitle: 'Ready for fresh laundry?',
              trailing: const OnHero(child: NotificationButton()),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: scheme.primary,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => openShopSearch(context),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Book a laundry service'),
              ),
            ),
            const SectionTitle('Your orders'),
            if (active.isEmpty)
              AppCard(
                color: scheme.surface,
                child: Row(
                  children: [
                    Icon(Icons.inbox_outlined, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'No active order. Select a branch to book your first pickup or drop-off.',
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final o in active.take(2)) _ActiveOrderCard(order: o),
            const SectionTitle('Quick actions'),
            Row(
              children: [
                Expanded(
                  child: _ActionTile(
                    icon: Icons.local_laundry_service_outlined,
                    label: 'Book a service',
                    onTap: () => openShopSearch(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.receipt_long_outlined,
                    label: 'My orders',
                    onTap: onOpenOrders,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.sell_outlined,
                    label: 'Price list',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PriceListScreen(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (located.isNotEmpty) ...[
              const SectionTitle('Our branches'),
              FreshMap(
                height: 190,
                semanticLabel: 'Map of our branches',
                pins: [
                  for (final b in located)
                    MapPin(lat: b.lat!, lng: b.lng!, label: b.name),
                ],
              ),
            ],
            SectionTitle(
              'Recent orders',
              trailing: TextButton(
                onPressed: onOpenOrders,
                child: const Text('See all'),
              ),
            ),
            if (recent.isEmpty)
              Text(
                'Finished orders will appear here.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              )
            else
              for (final o in recent) OrderTile(order: o),
          ],
        ),
      ),
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  const _ActiveOrderCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final stages = order.stages;
    final reached = stages.indexOf(order.status) + 1;
    final step = reached < 1 ? 1 : reached;
    return AppCard(
      onTap: () => openOrder(context, order.id),
      color: colors.mintSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                order.delivery ? 'Active order \u00b7 rider service' : 'Active order \u00b7 drop-off',
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                'Step $step of ${stages.length}',
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${order.id} \u00b7 ${order.lines.first.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                money(order.total),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: step / stages.length,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              StatusChip(order.status, delivery: order.delivery),
              const Spacer(),
              Text(
                'Track order',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: scheme.primary),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 24, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prices differ by branch, so the list is grouped by branch.
class PriceListScreen extends StatelessWidget {
  const PriceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final branches = state.branches.where((b) => b.active).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Price list')),
      body: branches.isEmpty
          ? const EmptyState(
              icon: Icons.sell_outlined,
              title: 'No prices to show yet',
              message: 'Prices appear here once a branch is open.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  state.shopName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                for (final b in branches) ...[
                  SectionTitle(b.name),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      InfoBadge(
                        b.offersDelivery ? 'Delivery' : 'Drop-off only',
                        icon: b.offersDelivery
                            ? Icons.delivery_dining
                            : Icons.storefront_outlined,
                      ),
                      InfoBadge(
                        b.offersHandwash ? 'Hand wash' : 'No hand wash',
                        icon: Icons.back_hand_outlined,
                        on: b.offersHandwash,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final s in state.servicesForBranch(b.id))
                    AppCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  s.available
                                      ? s.description
                                      : 'Currently unavailable',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${money(s.price)} per ${unitText(s.unit)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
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
