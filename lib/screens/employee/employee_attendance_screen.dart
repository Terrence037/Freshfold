import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../../theme.dart';
import '../../widgets.dart';

class EmployeeAttendanceScreen extends StatefulWidget {
  const EmployeeAttendanceScreen({super.key});

  @override
  State<EmployeeAttendanceScreen> createState() =>
      _EmployeeAttendanceScreenState();
}

class _EmployeeAttendanceScreenState extends State<EmployeeAttendanceScreen> {
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _clockIn() async {
    setState(() => _busy = true);
    final err = await context.read<AppState>().clockIn(note: _note.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) {
      _note.clear();
      showMsg(context, 'Clocked in! Have a great shift.');
    } else {
      showMsg(context, err);
    }
  }

  Future<void> _clockOut(AttendanceRecord shift) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clock out now?'),
        content: Text(
          'End your shift started at ${timeLabel(shift.clockIn)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clock out'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _busy = true);
    final err = await context.read<AppState>().clockOut(note: _note.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err == null) {
      _note.clear();
      showMsg(context, 'Clocked out. Shift saved.');
    } else {
      showMsg(context, err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final colors = context.appColors;
    final user = state.currentUser;
    final branch = user?.branchId == null
        ? null
        : state.branchById(user!.branchId!);
    final active = state.activeShift;
    final history = state.myAttendance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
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
          Text(
            'Hello, ${(user?.name ?? '').split(' ').first}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            '${state.shopName} · ${branch?.name ?? 'Assigned branch'}',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          AppCard(
            color: colors.mintSurface,
            selected: active != null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (active != null ? colors.success : scheme.primary)
                            .withAlpha(28),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        active != null
                            ? Icons.access_time_filled
                            : Icons.access_time,
                        color: active != null ? colors.success : scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            active != null
                                ? 'Currently clocked in'
                                : 'Not clocked in',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            active != null
                                ? 'Started at ${timeLabel(active.clockIn)} · ${durationLabel(active.shiftDuration(state.now))}'
                                : 'Tap Clock in when your shift starts.',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _note,
                  decoration: const InputDecoration(
                    labelText: 'Shift note (optional)',
                    hintText: 'e.g. Morning shift',
                  ),
                ),
                const SizedBox(height: 12),
                BigButton(
                  label: _busy
                      ? 'Saving...'
                      : (active != null ? 'Clock out' : 'Clock in'),
                  icon: active != null ? Icons.logout : Icons.login,
                  onPressed: _busy
                      ? null
                      : () => active != null ? _clockOut(active) : _clockIn(),
                ),
              ],
            ),
          ),
          const SectionTitle('My shift history'),
          if (history.isEmpty)
            AppCard(
              child: Text(
                'No shift records yet.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            )
          else
            for (final r in history)
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shortDate(r.clockIn),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${timeLabel(r.clockIn)} – ${r.clockOut == null ? 'On shift' : timeLabel(r.clockOut!)}',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (r.note.isNotEmpty)
                            Text(
                              r.note,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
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
                        color: (r.isClockedIn ? colors.success : scheme.primary)
                            .withAlpha(28),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        r.isClockedIn
                            ? 'Active'
                            : durationLabel(r.shiftDuration(state.now)),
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
    );
  }
}