part of '../app_state.dart';

mixin _AppStateStaff on _AppStateBase {
  List<AppUser> get employees =>
      List.unmodifiable(_employees.toList()..sort((a, b) => a.name.compareTo(b.name)));

  List<AppUser> employeesForBranch(String? branchId) => employees
      .where((e) => branchId == null || e.branchId == branchId)
      .toList();

  List<AttendanceRecord> get attendanceRecords => List.unmodifiable(
    _attendance.toList()..sort((a, b) => b.clockIn.compareTo(a.clockIn)),
  );

  List<AttendanceRecord> attendanceForBranch(String? branchId) => attendanceRecords
      .where((r) => branchId == null || r.branchId == branchId)
      .toList();

  List<AttendanceRecord> get myAttendance {
    final uid = _current?.id;
    return attendanceRecords.where((r) => r.employeeId == uid).toList();
  }

  AttendanceRecord? get activeShift {
    final uid = _current?.id;
    for (final r in attendanceRecords) {
      if (r.employeeId == uid && r.isClockedIn) return r;
    }
    return null;
  }

  int clockedInTodayCount({String? branchId}) {
    final today = DateTime(now.year, now.month, now.day);
    return attendanceForBranch(branchId)
        .where((r) => !r.clockIn.isBefore(today) && r.isClockedIn)
        .map((r) => r.employeeId)
        .toSet()
        .length;
  }

  AttendanceRecord? latestShiftToday(String employeeId) {
    final today = DateTime(now.year, now.month, now.day);
    for (final r in attendanceRecords) {
      if (r.employeeId == employeeId && !r.clockIn.isBefore(today)) {
        return r;
      }
    }
    return null;
  }

  Future<String?> registerEmployee({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String branchId,
    Role role = Role.employee,
  }) async {
    if (!isOwner && !isManager) {
      return 'Only the owner or a branch manager can register staff.';
    }
    if (role != Role.employee && role != Role.manager) {
      return 'Staff accounts can only be employees or managers.';
    }
    if (isManager) {
      if (role != Role.employee) {
        return 'Only the owner can create manager accounts.';
      }
      if (branchId != _current?.branchId) {
        return 'You can only add staff to your own branch.';
      }
    }
    final cleanName = name.trim();
    final e = email.trim().toLowerCase();
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanName.isEmpty) return 'Enter the employee full name.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      return 'Enter a valid email address.';
    }
    if (digits.length < 10) return 'Enter a valid mobile number.';
    if (password.length < 6) return 'Password must be at least 6 characters.';
    if (branchId.trim().isEmpty) return 'Select a branch.';

    final b = _backend;
    if (b is StaffBackend) {
      return (b as StaffBackend).registerEmployee(
        name: cleanName,
        email: e,
        phone: phone.trim(),
        password: password,
        branchId: branchId,
        role: role,
      );
    }

    if (_users.any((u) => u.email.toLowerCase() == e)) {
      return 'That email is already registered.';
    }
    final emp = AppUser(
      id: _newId('emp_'),
      name: cleanName,
      email: e,
      phone: phone.trim(),
      password: password,
      role: role,
      branchId: branchId,
      active: true,
    );
    _users.add(emp);
    _employees.add(emp);
    notifyListeners();
    return null;
  }

  bool _canManageStaff(AppUser emp) {
    if (isOwner) return emp.role == Role.employee || emp.role == Role.manager;
    if (isManager) {
      return emp.role == Role.employee && emp.branchId == _current?.branchId;
    }
    return false;
  }

  Future<bool> toggleEmployeeActive(AppUser emp) async {
    if (!_canManageStaff(emp)) return false;
    final updated = emp.copyWith(active: !emp.active);
    final idx = _employees.indexWhere((e) => e.id == emp.id);
    if (idx >= 0) _employees[idx] = updated;
    final uIdx = _users.indexWhere((u) => u.id == emp.id);
    if (uIdx >= 0) _users[uIdx] = updated;
    notifyListeners();
    final b = _backend;
    if (b is StaffBackend) {
      return _remote((_) => (b as StaffBackend).saveEmployee(updated));
    }
    return true;
  }

  Future<bool> assignEmployeeBranch(AppUser emp, String branchId) async {
    if (!isOwner || !_canManageStaff(emp) || branchId.trim().isEmpty) {
      return false;
    }
    final updated = emp.copyWith(branchId: branchId);
    final idx = _employees.indexWhere((e) => e.id == emp.id);
    if (idx >= 0) _employees[idx] = updated;
    final uIdx = _users.indexWhere((u) => u.id == emp.id);
    if (uIdx >= 0) _users[uIdx] = updated;
    notifyListeners();
    final b = _backend;
    if (b is StaffBackend) {
      return _remote((_) => (b as StaffBackend).saveEmployee(updated));
    }
    return true;
  }

  Future<String?> clockIn({String note = ''}) async {
    final user = _current;
    if (user == null ||
        (user.role != Role.employee && user.role != Role.manager)) {
      return 'Only branch employees can clock in.';
    }
    if (!user.active) return 'Your staff account is deactivated.';
    final branchId = user.branchId ?? '';
    if (branchId.isEmpty) return 'No branch assigned to your account.';
    if (activeShift != null) return 'You are already clocked in.';

    final rec = AttendanceRecord(
      id: _newId('att_'),
      employeeId: user.id,
      employeeName: user.name,
      branchId: branchId,
      clockIn: now,
      note: note.trim(),
    );

    final b = _backend;
    if (b is StaffBackend) {
      final ok = await _remote((_) => (b as StaffBackend).saveAttendance(rec));
      if (!ok) return 'Could not save clock-in. Try again.';
    }
    if (!_attendance.any((x) => x.id == rec.id)) _attendance.add(rec);
    await _notifyOwners(
      'Staff clocked in',
      '${user.name} started shift at ${timeLabel(now)}.',
    );
    notifyListeners();
    return null;
  }

  Future<String?> clockOut({String note = ''}) async {
    final shift = activeShift;
    final user = _current;
    if (user == null ||
        (user.role != Role.employee && user.role != Role.manager)) {
      return 'Only branch employees can clock out.';
    }
    if (shift == null) return 'You are not clocked in.';

    shift.clockOut = now;
    if (note.trim().isNotEmpty) {
      shift.note = shift.note.isEmpty ? note.trim() : '${shift.note} · ${note.trim()}';
    }
    notifyListeners();

    final b = _backend;
    if (b is StaffBackend) {
      final ok = await _remote((_) => (b as StaffBackend).saveAttendance(shift));
      if (!ok) return 'Could not save clock-out. Try again.';
    }
    await _notifyOwners(
      'Staff clocked out',
      '${user.name} ended shift (${durationLabel(shift.shiftDuration(now))}).',
    );
    return null;
  }
}