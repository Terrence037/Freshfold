import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../widgets.dart';
import '../owner/owner_orders_screen.dart';
import 'employee_attendance_screen.dart';

class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key});

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().currentUser;
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          const EmployeeAttendanceScreen(),
          OwnerOrdersScreen(branchId: user?.branchId),
          const _EmployeeProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.access_time),
            selectedIcon: Icon(Icons.access_time_filled),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Branch orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _EmployeeProfileScreen extends StatelessWidget {
  const _EmployeeProfileScreen();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    final branch = user?.branchId == null
        ? null
        : state.branchById(user!.branchId!);

    return Scaffold(
      appBar: AppBar(title: const Text('Staff profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              children: [
                InfoRow('Name', user?.name ?? ''),
                InfoRow('Email', user?.email ?? ''),
                InfoRow('Mobile', user?.phone ?? ''),
                InfoRow('Assigned branch', branch?.name ?? 'Unassigned'),
                InfoRow('Role', roleLabel(user?.role ?? Role.employee)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          BigButton(
            label: 'Log out',
            outlined: true,
            icon: Icons.logout,
            onPressed: () async {
              final ok = await confirmAction(
                context,
                title: 'Log out?',
                message: 'You will need to log in again to see your orders.',
                confirmLabel: 'Log out',
              );
              if (!ok || !context.mounted) return;
              Navigator.of(context).popUntil((r) => r.isFirst);
              state.logout();
            },
          ),
        ],
      ),
    );
  }
}