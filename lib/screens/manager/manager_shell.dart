import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../owner/owner_branches_screen.dart';
import '../owner/owner_dashboard_screen.dart';
import '../owner/owner_orders_screen.dart';
import '../owner/owner_report_screen.dart';
import '../owner/owner_services_screen.dart';

/// Home for a branch manager. It reuses the owner screens, locked to the
/// manager's own branch.
class ManagerShell extends StatefulWidget {
  const ManagerShell({super.key});

  @override
  State<ManagerShell> createState() => _ManagerShellState();
}

class _ManagerShellState extends State<ManagerShell> {
  int _tab = 0;
  String _orderFilter = 'New';

  void _openOrdersWithFilter(String filter) {
    setState(() {
      _orderFilter = filter;
      _tab = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final branchId = context.watch<AppState>().myBranchId;
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          OwnerDashboard(
            fixedBranchId: branchId,
            onOpenOrders: _openOrdersWithFilter,
            onOpenServices: () => setState(() => _tab = 2),
            onOpenReports: () => setState(() => _tab = 4),
          ),
          OwnerOrdersScreen(
            branchId: branchId,
            filter: _orderFilter,
            onFilterChanged: (f) => setState(() => _orderFilter = f),
          ),
          const OwnerServicesScreen(),
          const OwnerBranchesScreen(),
          OwnerReportScreen(fixedBranchId: branchId),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_laundry_service_outlined),
            selectedIcon: Icon(Icons.local_laundry_service),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.store_outlined),
            selectedIcon: Icon(Icons.store),
            label: 'My branch',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}
