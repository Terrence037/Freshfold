import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';
import 'fresh_map.dart';

/// Map for one order: the branch, and the rider while the order is out for
/// delivery. It stays hidden when there is nothing useful to show, since the
/// map is optional.
class OrderMapCard extends StatelessWidget {
  const OrderMapCard({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final branch = context.watch<AppState>().branchById(order.branchId);
    final outForDelivery =
        order.delivery && order.status == OrderStatus.outForDelivery;
    final showRider = outForDelivery && order.hasRiderLocation;

    final pins = <MapPin>[
      if (branch != null && branch.hasLocation)
        MapPin(
          lat: branch.lat!,
          lng: branch.lng!,
          label: branch.name,
          icon: Icons.store,
        ),
      if (showRider)
        MapPin(
          lat: order.riderLat!,
          lng: order.riderLng!,
          label: 'Your rider',
          icon: Icons.delivery_dining,
          color: scheme.tertiary,
        ),
    ];
    if (pins.isEmpty && !outForDelivery) return const SizedBox.shrink();

    final String caption;
    if (showRider) {
      final t = order.riderUpdatedAt;
      caption = t == null
          ? 'Your rider is on the way.'
          : 'Your rider is on the way. Last position shared at ${timeLabel(t)}.';
    } else if (outForDelivery) {
      caption = 'Your rider is on the way but has not shared a live position yet.';
    } else if (!order.delivery) {
      caption = branch == null
          ? 'Drop off and collect your laundry at the shop.'
          : 'Drop off and collect at ${branch.name}, ${branch.address}.';
    } else {
      caption = branch == null ? '' : branch.address;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(order.delivery ? 'Live location' : 'Shop location'),
        if (pins.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FreshMap(
              pins: pins,
              height: 220,
              semanticLabel: showRider
                  ? 'Map showing the shop and your rider'
                  : 'Map showing the shop',
            ),
          ),
        if (caption.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              caption,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}
