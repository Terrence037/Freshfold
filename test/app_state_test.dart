import 'package:flutter_test/flutter_test.dart';

import '../lib/app_state.dart';
import '../lib/models.dart';

/// Offline demo mode with a fixed clock, so the seeded data is the same on
/// every run.
AppState fresh() => AppState(clock: () => DateTime(2026, 12, 1, 12));

Future<AppState> bookThreeKg(AppState s) async {
  await s.login('maria@email.com', 'demo123');
  s.startCart(s.branches.first);
  for (var i = 0; i < 3; i++) {
    s.changeQty(s.services[0], 1);
  }
  return s;
}

void main() {
  group('Customer white-box tests', () {
    test(
      'WB-CUST001 login accepts valid and rejects invalid credentials',
      () async {
        final s = fresh();
        expect(
          await s.login('maria@email.com', 'wrong'),
          equals('Incorrect email or password.'),
        );
        expect(s.isLoggedIn, isFalse);
        expect(await s.login('maria@email.com', 'demo123'), isNull);
        expect(s.isLoggedIn, isTrue);
        expect(s.currentUser!.role, equals(Role.customer));
        expect(await s.login('', ''), equals('Enter your email and password.'));
      },
    );

    test('WB-CUST002 subtotal is recomputed after every change', () async {
      final s = fresh();
      await s.login('maria@email.com', 'demo123');
      s.startCart(s.branches.first);
      final fold = s.services[0];
      final dry = s.services[2];
      for (var i = 0; i < 3; i++) {
        s.changeQty(fold, 1);
      }
      expect(s.cartSubtotal, equals(4.5));
      s.changeQty(dry, 1);
      s.changeQty(dry, 1);
      expect(s.cartSubtotal, equals(16.5));
      s.changeQty(fold, -1);
      expect(s.cartSubtotal, equals(15.0));
      s.changeQty(dry, -1);
      s.changeQty(dry, -1);
      expect(s.cartSubtotal, equals(3.0));
      s.changeQty(fold, -5);
      expect(s.cartSubtotal, equals(0.0));
      expect(s.cartEmpty, isTrue);
    });

    test('WB-CUST003 order placement stores the correct data', () async {
      final s = await bookThreeKg(fresh());
      final o = await s.placeOrder(
        address: '12 Maple Street, Unit 4B',
        date: DateTime(2026, 12, 2),
        slot: AppState.timeSlots.first,
        payment: 'E-wallet',
      );
      expect(o.customerId, equals('u_maria'));
      expect(o.branchId, equals('b1'));
      expect(o.lines.length, equals(1));
      expect(o.subtotal, equals(4.5));
      expect(o.total, equals(6.5));
      expect(o.status, equals(OrderStatus.placed));
      expect(o.paid, isTrue);
      expect(s.orderById(o.id), isNotNull);
      expect(s.cartEmpty, isTrue);
    });

    test(
      'WB-CUST004 feedback only for the customer\'s own completed orders',
      () async {
        final s = fresh();
        await s.login('maria@email.com', 'demo123');
        final done = s.myOrders
            .where((o) => o.status == OrderStatus.completed && o.rating == null)
            .toList();
        expect(done.length, greaterThan(1));
        final active = s.myOrders.firstWhere((o) => o.isActive);
        expect(await s.submitFeedback(active, 5, 'too early'), isFalse);
        expect(await s.submitFeedback(done[0], 4, 'Great service'), isTrue);
        expect(done[0].rating, equals(4));
        expect(await s.submitFeedback(done[0], 5, 'again'), isFalse);
        expect(await s.submitFeedback(done[1], 9, 'bad rating'), isFalse);
        await s.logout();
        await s.login('juan@email.com', 'demo123');
        expect(await s.submitFeedback(done[1], 5, 'not my order'), isFalse);
      },
    );
  });

  group('Owner white-box tests', () {
    test('WB-OWN001 role-based access', () async {
      final s = fresh();
      await s.login('maria@email.com', 'demo123');
      final target = s.ordersForBranch(null).firstWhere((o) => !o.accepted);
      expect(await s.acceptOrder(target), isFalse);
      expect(await s.updateWeight(target, 3), isFalse);
      expect(await s.addBranch(name: 'X', address: 'Y', hours: ''), isNotNull);
      await s.logout();
      expect(
        await s.register(
          name: 'Sneaky',
          email: 's@x.com',
          phone: '09171112222',
          password: 'secret1',
          confirm: 'secret1',
          role: Role.owner,
          ownerCode: 'nope',
        ),
        equals('Incorrect shop access code.'),
      );
      expect(
        await s.register(
          name: 'Real Owner',
          email: 'o2@x.com',
          phone: '09171112222',
          password: 'secret1',
          confirm: 'secret1',
          role: Role.owner,
          ownerCode: AppState.ownerAccessCode,
        ),
        isNull,
      );
      expect(s.isOwner, isTrue);
    });

    test('WB-OWN002 status moves forward one stage at a time', () async {
      final s = fresh();
      await s.login('owner@sparkle.com', 'owner123');
      final o = s.ordersForBranch(null).firstWhere((o) => !o.accepted);
      expect(await s.setStatus(o, OrderStatus.pickedUp), isFalse);
      expect(await s.acceptOrder(o), isTrue);
      expect(await s.setStatus(o, OrderStatus.washing), isFalse);
      expect(await s.setStatus(o, OrderStatus.pickedUp), isTrue);
      expect(await s.setStatus(o, OrderStatus.placed), isFalse);
      for (final next in [
        OrderStatus.washing,
        OrderStatus.ready,
        OrderStatus.outForDelivery,
        OrderStatus.completed,
      ]) {
        expect(await s.setStatus(o, next), isTrue);
      }
      expect(o.history.length, equals(6));
      expect(await s.setStatus(o, OrderStatus.completed), isFalse);
      await s.logout();
      await s.login('${o.customerId.substring(2)}@email.com', 'demo123');
      expect(s.unreadCount, greaterThan(0));
    });

    test(
      'WB-OWN003 final price is recomputed from the actual weight',
      () async {
        final s = await bookThreeKg(fresh());
        final o = await s.placeOrder(
          address: '12 Maple',
          date: DateTime(2026, 12, 2),
          slot: AppState.timeSlots.first,
          payment: 'E-wallet',
        );
        await s.logout();
        await s.login('owner@sparkle.com', 'owner123');
        expect(await s.updateWeight(o, 0), isFalse);
        expect(await s.updateWeight(o, 3.2), isTrue);
        expect(o.lines.first.amount, equals(4.8));
        expect(o.total, equals(6.8));
      },
    );

    test('WB-OWN004 a new branch appears in customer search', () async {
      final s = fresh();
      await s.login('owner@sparkle.com', 'owner123');
      expect(s.searchBranches('harbor').length, equals(0));
      expect(
        await s.addBranch(
          name: 'Harbor Branch',
          address: '9 Harbor Road',
          hours: '',
        ),
        isNull,
      );
      expect(s.searchBranches('harbor').length, equals(1));
      expect(s.searchBranches('sparkle').length, equals(3));
    });
  });

  group('Other checks', () {
    test('manual shop search', () {
      final s = fresh();
      expect(s.searchBranches('Sparkle').length, equals(2));
      expect(s.searchBranches('avenue').length, equals(1));
      expect(s.searchBranches('zzz').length, equals(0));
      expect(s.searchBranches('   ').length, equals(0));
    });

    test('registration validation', () async {
      final s = fresh();
      Future<String?> reg(String email, String pw, String confirm) =>
          s.register(
            name: 'Test User',
            email: email,
            phone: '09171112222',
            password: pw,
            confirm: confirm,
            role: Role.customer,
          );
      expect(
        await reg('bad', 'secret1', 'secret1'),
        equals('Enter a valid email address.'),
      );
      expect(
        await reg('t@x.com', '123', '123'),
        equals('Password must be at least 6 characters.'),
      );
      expect(
        await reg('t@x.com', 'secret1', 'other'),
        equals('Passwords do not match.'),
      );
      expect(
        await reg('maria@email.com', 'secret1', 'secret1'),
        equals('That email is already registered.'),
      );
      expect(await reg('t@x.com', 'secret1', 'secret1'), isNull);
    });

    test('owner dashboard figures', () async {
      final s = fresh();
      await s.login('owner@sparkle.com', 'owner123');
      final today = s.stats(days: 1);
      expect(today.orderCount, equals(6));
      expect(today.newOrders, equals(3));
      expect(today.inProgress, equals(1));
      expect(today.ready, equals(2));
      expect(today.income, equals(58.5));
      final week = s.weeklySales();
      expect(week.length, equals(7));
      expect(week.first.orders, equals(8));
      expect(week.last.sales, equals(58.5));
      expect(s.topServices().isNotEmpty, isTrue);
      expect(s.stats(branchId: 'b2', days: 1).orderCount, equals(2));
    });

    test('sales report and CSV', () {
      final s = fresh();
      final rows = s.salesReport(DateTime(2026, 11, 25), DateTime(2026, 12, 1));
      expect(rows.length, equals(7));
      final csv = s.reportCsv(rows);
      expect(csv.startsWith('Date,Orders,Sales'), isTrue);
      expect(csv.trim().split('\n').length, equals(8));
    });
  });
}
