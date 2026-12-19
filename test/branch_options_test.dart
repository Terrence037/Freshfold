import 'package:flutter_test/flutter_test.dart';
import 'package:freshfold/app_state.dart';
import 'package:freshfold/models.dart';

AppState fresh() => AppState(clock: () => DateTime(2026, 12, 1, 12));

void main() {
  group('Branch options', () {
    test('hand wash only shows at branches that offer it', () async {
      final s = fresh();
      await s.login('owner@sparkle.com', 'owner123');
      expect(
        s.servicesForBranch('b1').any((x) => x.isHandwash),
        isTrue,
      );
      expect(
        s.servicesForBranch('b2').any((x) => x.isHandwash),
        isFalse,
      );
      final b2 = s.branchById('b2')!;
      expect(await s.setBranchOptions(b2, handwash: true), isTrue);
      expect(s.servicesForBranch('b2').any((x) => x.isHandwash), isTrue);
    });

    test('a branch without delivery takes drop-off orders only', () async {
      final s = fresh();
      await s.login('owner@sparkle.com', 'owner123');
      final b2 = s.branchById('b2')!;
      expect(await s.setBranchOptions(b2, delivery: false), isTrue);
      await s.logout();

      await s.login('maria@email.com', 'demo123');
      s.startCart(s.branchById('b2')!);
      for (var i = 0; i < 3; i++) {
        s.changeQty(s.services[0], 1);
      }
      expect(s.cartDelivery, isFalse);
      expect(s.cartFee, equals(0));
      final o = await s.placeOrder(
        address: '',
        date: DateTime(2026, 12, 2),
        slot: AppState.timeSlots.first,
        payment: 'E-wallet',
      );
      expect(o.delivery, isFalse);
      expect(o.total, equals(4.5));
      expect(o.stages.contains(OrderStatus.outForDelivery), isFalse);
      await s.logout();

      await s.login('owner@sparkle.com', 'owner123');
      expect(await s.acceptOrder(o), isTrue);
      expect(await s.setStatus(o, OrderStatus.pickedUp), isTrue);
      expect(await s.setStatus(o, OrderStatus.washing), isTrue);
      expect(await s.setStatus(o, OrderStatus.ready), isTrue);
      expect(await s.setStatus(o, OrderStatus.outForDelivery), isFalse);
      expect(await s.setStatus(o, OrderStatus.completed), isTrue);
      expect(o.history.length, equals(5));
    });

    test('a customer can choose drop-off at a branch that delivers', () async {
      final s = fresh();
      await s.login('maria@email.com', 'demo123');
      s.startCart(s.branchById('b1')!);
      s.changeQty(s.services[0], 1);
      expect(s.cartDelivery, isTrue);
      expect(s.cartFee, equals(2));
      s.setCartDelivery(false);
      expect(s.cartFee, equals(0));
      expect(s.cartTotal, equals(1.5));
    });
  });

  group('Branch manager', () {
    test('manages only their own branch', () async {
      final s = fresh();
      expect(await s.login('lena@sparkle.com', 'manager123'), isNull);
      expect(s.isManager, isTrue);
      expect(s.currentUser!.branchId, equals('b1'));

      final b1Order = s.ordersForBranch('b1').firstWhere((o) => !o.accepted);
      final b2Order = s.ordersForBranch('b2').firstWhere((o) => !o.accepted);
      expect(await s.acceptOrder(b2Order), isFalse);
      expect(await s.acceptOrder(b1Order), isTrue);

      expect(
        await s.addBranch(name: 'X', address: 'Y', hours: ''),
        isNotNull,
      );
      expect(await s.setBranchOptions(s.branchById('b2')!, delivery: false),
          isFalse);
      expect(await s.setBranchOptions(s.branchById('b1')!, delivery: true),
          isTrue);
    });

    test('adds services for their own branch and cannot edit shared ones',
        () async {
      final s = fresh();
      await s.login('lena@sparkle.com', 'manager123');
      final shared = s.services.first;
      expect(shared.branchId, equals('all'));
      expect(s.canEditService(shared), isFalse);
      expect(await s.toggleService(shared), isFalse);

      expect(
        await s.addService(
          name: 'Express wash',
          category: 'Wash',
          price: 3,
          unit: PriceUnit.kg,
          branchId: 'b2', // ignored: a manager is always scoped to b1
        ),
        isNull,
      );
      final added = s.services.last;
      expect(added.branchId, equals('b1'));
      expect(s.canEditService(added), isTrue);
      expect(s.servicesForBranch('b1').contains(added), isTrue);
      expect(s.servicesForBranch('b2').contains(added), isFalse);
    });

    test('registers employees only for their own branch', () async {
      final s = fresh();
      await s.login('lena@sparkle.com', 'manager123');
      Future<String?> reg(String email, String branch, {Role role = Role.employee}) =>
          s.registerEmployee(
            name: 'New Hire',
            email: email,
            phone: '09175550000',
            password: 'password123',
            branchId: branch,
            role: role,
          );
      expect(await reg('hire1@sparkle.com', 'b1'), isNull);
      expect(await reg('hire2@sparkle.com', 'b2'), isNotNull);
      expect(await reg('boss@sparkle.com', 'b1', role: Role.manager), isNotNull);
    });

    test('the owner can create a manager', () async {
      final s = fresh();
      await s.login('owner@sparkle.com', 'owner123');
      expect(
        await s.registerEmployee(
          name: 'Nina Park',
          email: 'nina@sparkle.com',
          phone: '09175551111',
          password: 'password123',
          branchId: 'b2',
          role: Role.manager,
        ),
        isNull,
      );
      await s.logout();
      expect(await s.login('nina@sparkle.com', 'password123'), isNull);
      expect(s.isManager, isTrue);
      expect(s.currentUser!.branchId, equals('b2'));
    });
  });

  group('Map features', () {
    test('rider location is only shared by staff on a delivery order', () async {
      final s = fresh();
      await s.login('owner@sparkle.com', 'owner123');
      final o = s
          .ordersForBranch('b2')
          .firstWhere((o) => o.status == OrderStatus.outForDelivery);
      expect(o.hasRiderLocation, isFalse);
      expect(await s.updateRiderLocation(o, 95, 0), isFalse);
      expect(await s.updateRiderLocation(o, 7.1, 125.6), isTrue);
      expect(o.hasRiderLocation, isTrue);
      expect(o.riderUpdatedAt, isNotNull);
      await s.logout();

      await s.login('maria@email.com', 'demo123');
      expect(await s.updateRiderLocation(o, 7.2, 125.7), isFalse);
    });

    test('branches can be placed on the map', () async {
      final s = fresh();
      await s.login('owner@sparkle.com', 'owner123');
      final b = s.branchById('b2')!;
      expect(await s.setBranchLocation(b, 200, 0), isFalse);
      expect(await s.setBranchLocation(b, 7.09, 125.61), isTrue);
      expect(b.hasLocation, isTrue);
    });
  });
}
