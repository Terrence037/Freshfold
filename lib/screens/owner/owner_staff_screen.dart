import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets.dart';
import 'owner_branch_selector.dart';

class OwnerStaffScreen extends StatefulWidget {
  const OwnerStaffScreen({super.key, this.initialBranchId, this.fixedBranchId});

  final String? initialBranchId;

  /// Set for a branch manager: staff are limited to that branch.
  final String? fixedBranchId;

  @override
  State<OwnerStaffScreen> createState() => _OwnerStaffScreenState();
}

class _OwnerStaffScreenState extends State<OwnerStaffScreen> {
  late String? _branchId = widget.fixedBranchId ?? widget.initialBranchId;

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

  /// Disabling an account stops that person logging in, so ask first.
  Future<void> _toggleActive(
    BuildContext context,
    AppState state,
    AppUser emp,
  ) async {
    if (emp.active) {
      final ok = await confirmAction(
        context,
        title: 'Disable ${emp.name}?',
        message:
            '${emp.name} will not be able to log in until you turn the account back on.',
        confirmLabel: 'Disable',
      );
      if (!ok || !context.mounted) return;
    }
    await state.toggleEmployeeActive(emp);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;

    final isOwner = state.isOwner;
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
          label: Text(isOwner ? 'Register staff' : 'Register employee'),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: widget.fixedBranchId != null
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: InfoBadge(
                        _branchName(state, widget.fixedBranchId),
                        icon: Icons.store_outlined,
                      ),
                    )
                  : BranchSelector(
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
                        const EmptyState(
                          icon: Icons.badge_outlined,
                          title: 'No staff registered yet',
                          message:
                              'Tap the register button to add branch staff.',
                          compact: true,
                        )
                      else
                        for (final emp in employees)
                          _EmployeeTodayTile(
                            emp: emp,
                            branchName:
                                '${emp.role == Role.manager ? 'Manager \u00b7 ' : ''}${_branchName(state, emp.branchId)}',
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
                        const EmptyState(
                          icon: Icons.badge_outlined,
                          title: 'No staff in this branch yet',
                          compact: true,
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
                                        '${roleLabel(emp.role)} \u00b7 ${_branchName(state, emp.branchId)}',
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
                                      if (isOwner)
                                        TextButton(
                                          onPressed: () => _reassignBranch(
                                            context,
                                            state,
                                            emp,
                                          ),
                                          style: TextButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            minimumSize: const Size(48, 48),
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
                                      onChanged: (isOwner ||
                                              (state.isManager &&
                                                  emp.role == Role.employee))
                                          ? (_) => _toggleActive(
                                              context,
                                              state,
                                              emp,
                                            )
                                          : null,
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
  Role _role = Role.employee;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final branches = state.branches;
    _branchId = state.isManager
        ? (state.myBranchId ?? '')
        : (widget.initialBranchId ??
              (branches.isNotEmpty ? branches.first.id : ''));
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
      role: _role,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
      showMsg(
        context,
        _role == Role.manager
            ? 'Manager account registered.'
            : 'Employee account registered.',
      );
    } else {
      setState(() {
        _busy = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final branches = state.isManager
        ? state.branches.where((b) => b.id == state.myBranchId).toList()
        : state.branches;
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
                'Register staff account',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'They can log in immediately using this email and password.',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              if (state.isOwner) ...[
                SegmentedButton<Role>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment<Role>(
                      value: Role.employee,
                      icon: Icon(Icons.person_outline),
                      label: Text('Employee'),
                    ),
                    ButtonSegment<Role>(
                      value: Role.manager,
                      icon: Icon(Icons.manage_accounts_outlined),
                      label: Text('Manager'),
                    ),
                  ],
                  selected: {_role},
                  onSelectionChanged: (v) => setState(() => _role = v.first),
                ),
                const SizedBox(height: 4),
                Text(
                  _role == Role.manager
                      ? 'Managers run one branch: services, prices, staff, orders and reports.'
                      : 'Employees handle orders and track their attendance.',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
              ],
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
                  child: ErrorBanner(_error!),
                ),
              const SizedBox(height: 16),
              BigButton(
                label: _busy ? 'Registering...' : 'Create account',
                busy: _busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}