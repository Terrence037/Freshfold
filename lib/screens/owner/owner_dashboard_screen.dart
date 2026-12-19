import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets.dart';
import '../../widgets/clickable_kpi_card.dart';
import '../detergent_inventory_screen.dart';
import 'owner_branch_selector.dart';
import 'owner_orders_screen.dart';
import 'owner_report_screen.dart';
import 'owner_staff_screen.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({
    super.key,
    this.onOpenOrders,
    this.onOpenServices,
    this.onOpenReports,
    this.fixedBranchId,
  });

  final ValueChanged<String>? onOpenOrders;
  final VoidCallback? onOpenServices;
  final VoidCallback? onOpenReports;

  /// Set for a branch manager: the dashboard is locked to that branch.
  final String? fixedBranchId;

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  late String? _branchId = widget.fixedBranchId;
  int _days = 1;

  void _openInventory({bool lowOnly = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetergentInventoryScreen(
          initialFilter:
              lowOnly ? InventoryFilter.lowStock : InventoryFilter.all,
          initialBranchId: _branchId,
        ),
      ),
    );
  }

  void _openStaff() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OwnerStaffScreen(
          initialBranchId: _branchId,
          fixedBranchId: widget.fixedBranchId,
        ),
      ),
    );
  }

  void _openOrders(String filter) {
    if (widget.onOpenOrders != null) {
      widget.onOpenOrders!(filter);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OwnerOrdersScreen(
            filter: filter,
            branchId: widget.fixedBranchId,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final stats = state.stats(branchId: _branchId, days: _days);
    final week = state.weeklySales(branchId: _branchId);
    final top = state.topServices(branchId: _branchId, days: 7);
    final maxSales = week.fold<double>(0, (m, d) => d.sales > m ? d.sales : m);
    final pending = state
        .ordersForBranch(_branchId)
        .where((o) => o.status == OrderStatus.placed)
        .length;
    final period = _days == 1
        ? 'today'
        : (_days == 7 ? 'this week' : 'this month');

    final detergents = state.detergentsForBranch(_branchId);
    final lowDetergents = state.lowStockDetergents(branchId: _branchId);
    final staffCount = state.employeesForBranch(_branchId).where((e) => e.active).length;
    final clockedInCount = state.clockedInTodayCount(branchId: _branchId);
    final isManager = state.isManager;
    final branchName = _branchId == null
        ? 'All branches'
        : (state.branchById(_branchId!)?.name ?? 'Your branch');
    final first = (state.currentUser?.name ?? '').split(' ').first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Staff & attendance',
            onPressed: _openStaff,
            icon: const Icon(Icons.badge_outlined),
          ),
          if (!isManager)
            IconButton(
              tooltip: 'Detergent inventory',
              onPressed: () => _openInventory(),
              icon: Badge(
                isLabelVisible: lowDetergents.isNotEmpty,
                label: Text('${lowDetergents.length}'),
                child: const Icon(Icons.cleaning_services_outlined),
              ),
            ),
          const NotificationButton(),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.of(context).popUntil((r) => r.isFirst);
              state.logout();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HeroHeader(
            icon: isManager ? Icons.store : Icons.dashboard,
            title: 'Hello, $first',
            subtitle: isManager ? 'Managing $branchName' : 'Overview of $branchName',
            child: Row(
              children: [
                Expanded(
                  child: _HeroFigure(
                    label: 'Income $period',
                    value: money(stats.income),
                  ),
                ),
                Expanded(
                  child: _HeroFigure(
                    label: 'Orders $period',
                    value: '${stats.orderCount}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!isManager) ...[
            BranchSelector(
              value: _branchId,
              onChanged: (v) => setState(() => _branchId = v),
            ),
            const SizedBox(height: 12),
          ],
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('Today')),
              ButtonSegment(value: 7, label: Text('Week')),
              ButtonSegment(value: 30, label: Text('Month')),
            ],
            selected: {_days},
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.15,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [
              ClickableKpiCard(
                title: 'New orders',
                value: '${stats.newOrders}',
                subtitle: 'Review & accept',
                icon: Icons.fiber_new_outlined,
                accentColor: scheme.primary,
                onTap: () => _openOrders('New'),
              ),
              ClickableKpiCard(
                title: 'In progress',
                value: '${stats.inProgress}',
                subtitle: 'Pending pickups: $pending',
                icon: Icons.local_laundry_service_outlined,
                accentColor: colors.info,
                onTap: () => _openOrders('In progress'),
              ),
              ClickableKpiCard(
                title: 'Ready for delivery',
                value: '${stats.ready}',
                subtitle: 'Track dispatch',
                icon: Icons.local_shipping_outlined,
                accentColor: colors.warning,
                onTap: () => _openOrders('Ready'),
              ),
              ClickableKpiCard(
                title: 'Income $period',
                value: money(stats.income),
                subtitle: '${stats.orderCount} orders · View report',
                icon: Icons.payments_outlined,
                accentColor: colors.success,
                onTap: () {
                  if (widget.onOpenReports != null) {
                    widget.onOpenReports!();
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OwnerReportScreen(
                          fixedBranchId: widget.fixedBranchId,
                        ),
                      ),
                    );
                  }
                },
              ),
              if (!isManager)
                ClickableKpiCard(
                  title: 'Detergent stock',
                  value: '${detergents.length} items',
                  subtitle: lowDetergents.isEmpty
                      ? 'Stock healthy'
                      : '${lowDetergents.length} low / out',
                  icon: Icons.cleaning_services_outlined,
                  accentColor:
                      lowDetergents.isEmpty ? scheme.primary : colors.warning,
                  highlighted: lowDetergents.isNotEmpty,
                  onTap: () =>
                      _openInventory(lowOnly: lowDetergents.isNotEmpty),
                ),
              ClickableKpiCard(
                title: 'Staff attendance',
                value: '$clockedInCount / $staffCount',
                subtitle: staffCount == 0
                    ? 'Register branch staff'
                    : 'On shift today',
                icon: Icons.badge_outlined,
                accentColor: colors.success,
                onTap: _openStaff,
              ),
            ],
          ),
          const SectionTitle('Sales this week'),
          AppCard(
            child: SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final d in week)
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => showMsg(
                          context,
                          '${shortDate(d.date)}: ${d.orders} orders · ${money(d.sales)}',
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                height: maxSales == 0
                                    ? 4.0
                                    : (d.sales / maxSales * 100)
                                          .clamp(4.0, 100.0)
                                          .toDouble(),
                                decoration: BoxDecoration(
                                  color: d.sales == maxSales && maxSales > 0
                                      ? scheme.primary
                                      : colors.mintMuted,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'MTWTFSS'[d.date.weekday - 1],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SectionTitle(
            'Top services',
            trailing: widget.onOpenServices == null
                ? null
                : TextButton(
                    onPressed: widget.onOpenServices,
                    child: const Text('Manage'),
                  ),
          ),
          AppCard(
            onTap: widget.onOpenServices,
            child: top.isEmpty
                ? Text(
                    'No orders yet.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  )
                : Column(
                    children: [
                      for (final s in top)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 120,
                                child: Text(
                                  s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: s.percent / 100,
                                  minHeight: 10,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              SizedBox(
                                width: 44,
                                child: Text(
                                  '${s.percent}%',
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _HeroFigure extends StatelessWidget {
  const _HeroFigure({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: TextStyle(color: Colors.white.withAlpha(235))),
      ],
    );
  }
}
