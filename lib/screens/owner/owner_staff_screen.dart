import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets.dart';
import 'owner_branch_selector.dart';

class OwnerStaffScreen extends StatefulWidget {
  const OwnerStaffScreen({super.key, this.initialBranchId});

  final String? initialBranchId;

  @override
  State<OwnerStaffScreen> createState() => _OwnerStaffScreenState();
}

class _OwnerStaffScreenState extends State<OwnerStaffScreen> {
  late String? _branchId = widget.initialBranchId;

  String _branchName(AppState state, String? branchId) {
    if (branchId == null || branchId.isEmpty) return 'Unassigned';
    return state.branchById(branchId)?.name ?? 'Branch';
  }

  Future<void> _openRegisterSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _RegisterEmployeeSheet(initialBranchId: _branchId),
    );
  }

  Future<void> _reassignBranch(
    BuildContext context,
    AppState state,
    AppUser emp,
  ) async {
    if (state.branches.isEmpty) return;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Assign ${emp.name} to branch'),
        children: [
          for (final b in state.branches)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, b.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      emp.branchId == b.id
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(b.name)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (picked == null || picked == emp.branchId || !context.mounted) return;
    final ok = await state.assignEmployeeBranch(emp, picked);
    if (!context.mounted) return;
    showMsg(
      context,
      ok
          ? '${emp.name} assigned to ${_branchName(state, picked)}.'
          : 'Could not update branch.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;

    final employees = state.employeesForBranch(_branchId);
    final records = state.attendanceForBranch(_branchId);
    final activeEmployees = employees.where((e) => e.active).length;
    final clockedInCount = state.clockedInTodayCount(branchId: _branchId);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Staff & attendance'),
          bottom: const TabBar(
            tabs: [
              Tab(text: "Today's attendance"),
              Tab(text: 'Employees'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: state.branches.isEmpty
              ? () => showMsg(context, 'Create a branch first.')
              : () => _openRegisterSheet(context),
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('Register employee'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: BranchSelector(
                value: _branchId,
                onChanged: (v) => setState(() => _branchId = v),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // ---------------------------------- Tab 1: Today & History
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    children: [
                      AppCard(
                        color: colors.mintSurface,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.badge_outlined,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$clockedInCount of $activeEmployees active staff on shift',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Today · ${shortDate(state.now)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SectionTitle('Staff status today'),
                      if (employees.isEmpty)
                        AppCard(
                          child: Text(
                            'No employees registered yet. Tap "Register employee" to add branch staff.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        )
                      else
                        for (final emp in employees)
                          _EmployeeTodayTile(
                            emp: emp,
                            branchName: _branchName(state, emp.branchId),
                            todayShift: state.latestShiftToday(emp.id),
                            now: state.now,
                          ),
                      const SectionTitle('Attendance log'),
                      if (records.isEmpty)
                        Text(
                          'No attendance logs yet.',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        )
                      else
                        for (final r in records.take(20))
                          AppCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.employeeName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${_branchName(state, r.branchId)} · ${shortDate(r.clockIn)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      Text(
                                        '${timeLabel(r.clockIn)} – ${r.clockOut == null ? 'On shift' : timeLabel(r.clockOut!)}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        (r.isClockedIn
                                                ? colors.success
                                                : scheme.primary)
                                            .withAlpha(28),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    r.isClockedIn
                                        ? 'Active (${durationLabel(r.shiftDuration(state.now))})'
                                        : durationLabel(
                                            r.shiftDuration(state.now),
                                          ),
                                    style: TextStyle(
                                      color: r.isClockedIn
                                          ? colors.success
                                          : scheme.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                  // ---------------------------------- Tab 2: Employees
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    children: [
                      if (employees.isEmpty)
                        AppCard(
                          child: Text(
                            'No employees in this branch yet.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        )
                      else
                        for (final emp in employees)
                          AppCard(
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: scheme.primaryContainer,
                                  foregroundColor: scheme.primary,
                                  child: Text(
                                    emp.name.isEmpty
                                        ? '?'
                                        : emp.name[0].toUpperCase(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        emp.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        _branchName(state, emp.branchId),
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: scheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        '${emp.email} · ${emp.phone}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () => _reassignBranch(
                                          context,
                                          state,
                                          emp,
                                        ),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(44, 36),
                                        ),
                                        child: const Text('Change branch'),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    Switch(
                                      value: emp.active,
                                      onChanged: (_) =>
                                          state.toggleEmployeeActive(emp),
                                    ),
                                    Text(
                                      emp.active ? 'Active' : 'Disabled',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmployeeTodayTile extends StatelessWidget {
  const _EmployeeTodayTile({
    required this.emp,
    required this.branchName,
    required this.todayShift,
    required this.now,
  });

  final AppUser emp;
  final String branchName;
  final AttendanceRecord? todayShift;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;

    final String statusLabel;
    final Color statusColor;
    final String detail;

    if (!emp.active) {
      statusLabel = 'Disabled';
      statusColor = scheme.error;
      detail = branchName;
    } else if (todayShift == null) {
      statusLabel = 'Not clocked in';
      statusColor = scheme.onSurfaceVariant;
      detail = branchName;
    } else if (todayShift!.isClockedIn) {
      statusLabel = 'On shift';
      statusColor = colors.success;
      detail =
          '$branchName · In at ${timeLabel(todayShift!.clockIn)} (${durationLabel(todayShift!.shiftDuration(now))})';
    } else {
      statusLabel = 'Completed';
      statusColor = scheme.primary;
      detail =
          '$branchName · ${timeLabel(todayShift!.clockIn)} – ${timeLabel(todayShift!.clockOut!)}';
    }

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  emp.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withAlpha(28),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                color: statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegisterEmployeeSheet extends StatefulWidget {
  const _RegisterEmployeeSheet({this.initialBranchId});
  final String? initialBranchId;

  @override
  State<_RegisterEmployeeSheet> createState() => _RegisterEmployeeSheetState();
}

class _RegisterEmployeeSheetState extends State<_RegisterEmployeeSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;
  late String _branchId;

  @override
  void initState() {
    super.initState();
    final branches = context.read<AppState>().branches;
    _branchId =
        widget.initialBranchId ??
        (branches.isNotEmpty ? branches.first.id : '');
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context.read<AppState>().registerEmployee(
      name: _name.text,
      email: _email.text,
      phone: _phone.text,
      password: _password.text,
      branchId: _branchId,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
      showMsg(context, 'Employee account registered.');
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final branches = context.watch<AppState>().branches;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Register employee account',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'The employee can log in immediately using this email and password.',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) {
                  final e = (v ?? '').trim();
                  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)
                      ? null
                      : 'Enter a valid email';
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Mobile number'),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                  return digits.length < 10 ? 'Enter a valid number' : null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: branches.any((b) => b.id == _branchId)
                    ? _branchId
                    : (branches.isNotEmpty ? branches.first.id : null),
                decoration: const InputDecoration(labelText: 'Assigned branch'),
                items: [
                  for (final b in branches)
                    DropdownMenuItem(value: b.id, child: Text(b.name)),
                ],
                onChanged: (v) => setState(() => _branchId = v ?? _branchId),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: _hide,
                decoration: InputDecoration(
                  labelText: 'Temporary password',
                  suffixIcon: IconButton(
                    tooltip: _hide ? 'Show password' : 'Hide password',
                    icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) => (v ?? '').length < 6
                    ? 'At least 6 characters'
                    : null,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, style: TextStyle(color: scheme.error)),
                ),
              const SizedBox(height: 16),
              BigButton(
                label: _busy ? 'Registering...' : 'Create employee account',
                onPressed: _busy ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}