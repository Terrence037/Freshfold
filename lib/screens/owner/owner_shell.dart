import 'package:material_ui/material_ui.dart';

import 'owner_branches_screen.dart';
import 'owner_dashboard_screen.dart';
import 'owner_orders_screen.dart';
import 'owner_report_screen.dart';
import 'owner_services_screen.dart';

class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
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
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          OwnerDashboard(
            onOpenOrders: _openOrdersWithFilter,
            onOpenServices: () => setState(() => _tab = 2),
            onOpenReports: () => setState(() => _tab = 4),
          ),
          OwnerOrdersScreen(
            filter: _orderFilter,
            onFilterChanged: (f) => setState(() => _orderFilter = f),
          ),
          const OwnerServicesScreen(),
          const OwnerBranchesScreen(),
          const OwnerReportScreen(),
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
            label: 'Branches',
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