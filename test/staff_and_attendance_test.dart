import 'package:flutter_test/flutter_test.dart';
import 'package:freshfold/app_state.dart';
import 'package:freshfold/models.dart';
import 'package:freshfold/screens/employee/employee_attendance_screen.dart';
import 'package:freshfold/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  group('Employee registration & attendance tracking', () {
    test('owner registers employee, employee clocks in/out, and manages branch orders', () async {
      var time = DateTime(2026, 5, 1, 8, 0);
      final state = AppState(clock: () => time);

      expect(await state.login('owner@sparkle.com', 'owner123'), isNull);
      final regErr = await state.registerEmployee(
        name: 'Liza Gomez',
        email: 'liza@sparkle.com',
        phone: '09175551234',
        password: 'password123',
        branchId: 'b2',
      );
      expect(regErr, isNull);
      expect(state.employees.any((e) => e.email == 'liza@sparkle.com'), isTrue);

      await state.logout();
      expect(await state.login('liza@sparkle.com', 'password123'), isNull);
      expect(state.isEmployee, isTrue);
      expect(state.currentUser?.branchId, 'b2');

      // Clock in
      expect(await state.clockIn(note: 'Opening shift'), isNull);
      expect(state.activeShift, isNotNull);
      // Duplicate clock-in is blocked
      expect(await state.clockIn(), isNotNull);

      // Employee can accept orders in their own branch (b2), not in b1
      final b1Order = state.ordersForBranch('b1').firstWhere((o) => !o.accepted);
      final b2Order = state.ordersForBranch('b2').firstWhere((o) => !o.accepted);
      expect(await state.acceptOrder(b1Order), isFalse);
      expect(await state.acceptOrder(b2Order), isTrue);

      // Advance 4 hours and clock out
      time = time.add(const Duration(hours: 4));
      expect(await state.clockOut(), isNull);
      expect(state.activeShift, isNull);
      expect(state.myAttendance.first.shiftDuration(time), const Duration(hours: 4));
    });

    testWidgets('EmployeeAttendanceScreen clocks in and clocks out with confirmation', (tester) async {
      final state = AppState(clock: () => DateTime(2026, 5, 1, 9, 0));
      await state.login('owner@sparkle.com', 'owner123');
      await state.registerEmployee(
        name: 'Sam Reyes',
        email: 'sam@sparkle.com',
        phone: '09179998888',
        password: 'password123',
        branchId: 'b1',
      );
      await state.logout();
      await state.login('sam@sparkle.com', 'password123');

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildTheme(),
            home: const EmployeeAttendanceScreen(),
          ),
        ),
      );

      expect(find.text('Not clocked in'), findsOneWidget);
      await tester.tap(find.text('Clock in'));
      await tester.pumpAndSettle();

      expect(find.text('Currently clocked in'), findsOneWidget);
      await tester.tap(find.text('Clock out'));
      await tester.pumpAndSettle();

      expect(find.text('Clock out now?'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Clock out')));
      await tester.pumpAndSettle();

      expect(find.text('Not clocked in'), findsOneWidget);
    });
  });
}