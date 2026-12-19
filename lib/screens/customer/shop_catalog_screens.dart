import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../widgets.dart';
import '../../widgets/fresh_map.dart';
import 'pickup_details_screen.dart';

void openShopSearch(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const ShopSearchScreen()),
  );
}

class ShopSearchScreen extends StatefulWidget {
  const ShopSearchScreen({super.key});

  @override
  State<ShopSearchScreen> createState() => _ShopSearchScreenState();
}

class _ShopSearchScreenState extends State<ShopSearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(Branch b) {
    context.read<AppState>().startCart(b);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CatalogScreen(branch: b)),
    );
  }

  Widget _body(BuildContext context, AppState state) {
    final scheme = Theme.of(context).colorScheme;
    final q = _controller.text.trim().toLowerCase();
    final activeBranches = state.branches.where((b) => b.active).toList();
    final results = q.isEmpty
        ? activeBranches
        : activeBranches
              .where(
                (b) =>
                    b.name.toLowerCase().contains(q) ||
                    b.address.toLowerCase().contains(q) ||
                    b.shopName.toLowerCase().contains(q),
              )
              .toList();

    if (activeBranches.isEmpty) {
      return const EmptyState(
        icon: Icons.storefront_outlined,
        title: 'No branches are open for booking',
        message: 'Please check back later.',
      );
    }

    if (results.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: 'No branch matches "$q"',
        message: 'Clear the search to see all branches.',
      );
    }

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '${state.shopName} · ${results.length} branch${results.length == 1 ? '' : 'es'}',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ),
        for (final b in results)
          AppCard(
            onTap: () => _open(b),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.storefront_outlined,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        b.address,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        b.hours,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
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
                          if (b.offersHandwash)
                            const InfoBadge('Hand wash', icon: Icons.back_hand_outlined),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Select a branch')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Filter branches by name or street',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_controller.clear),
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(child: _body(context, state)),
          ],
        ),
      ),
    );
  }
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.branch});
  final Branch branch;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String _category = 'All';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final branchServices = state.servicesForBranch(widget.branch.id);
    final categories = <String>[
      'All',
      ...{for (final s in branchServices) s.category},
    ];
    // A category can disappear when the branch changes its options.
    final activeCategory = categories.contains(_category) ? _category : 'All';
    final shown = branchServices
        .where((s) => activeCategory == 'All' || s.category == activeCategory)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.shopName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              widget.branch.name,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BranchInfoCard(branch: widget.branch),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final c in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: activeCategory == c,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (shown.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: EmptyState(
                icon: Icons.local_laundry_service_outlined,
                title: 'No services here yet',
                message: 'This branch has not added services in this category.',
              ),
            ),
          for (final s in shown)
            AppCard(
              selected: state.qtyOf(s.id) > 0,
              child: Row(
                children: [
                  ServiceImage(service: s, size: 52),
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
                        Text(
                          s.description,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (s.available)
                    QtyStepper(
                      qty: state.qtyOf(s.id),
                      onMinus: () => state.changeQty(s, -1),
                      onPlus: () => state.changeQty(s, 1),
                    )
                  else
                    Text(
                      'Unavailable',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(top: BorderSide(color: scheme.outline)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Subtotal',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      money(state.cartSubtotal),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      widget.branch.offersDelivery
                          ? 'Delivery fee is added if you choose rider service'
                          : 'No delivery fee: drop off and collect at the shop',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 160,
                child: BigButton(
                  label: widget.branch.offersDelivery
                      ? 'Book pickup'
                      : 'Book drop-off',
                  onPressed: state.cartEmpty
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PickupDetailsScreen(),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Address, hours and what this branch offers, with its map position when the
/// owner has set one.
class _BranchInfoCard extends StatelessWidget {
  const _BranchInfoCard({required this.branch});
  final Branch branch;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (branch.hasLocation)
            FreshMap(
              pins: [
                MapPin(
                  lat: branch.lat!,
                  lng: branch.lng!,
                  label: branch.name,
                ),
              ],
              height: 130,
              semanticLabel: 'Map showing ${branch.name}',
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.place_outlined, size: 18, color: scheme.primary),
                    const SizedBox(width: 6),
                    Expanded(child: Text(branch.address)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.schedule, size: 18, color: scheme.primary),
                    const SizedBox(width: 6),
                    Expanded(child: Text(branch.hours)),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    InfoBadge(
                      branch.offersDelivery
                          ? 'Pick-up and delivery'
                          : 'Drop-off and collect at shop',
                      icon: branch.offersDelivery
                          ? Icons.delivery_dining
                          : Icons.storefront_outlined,
                    ),
                    InfoBadge(
                      branch.offersHandwash ? 'Hand wash available' : 'No hand wash',
                      icon: Icons.back_hand_outlined,
                      on: branch.offersHandwash,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
