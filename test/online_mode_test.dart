import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../lib/app_state.dart';
import '../lib/backend.dart';
import '../lib/models.dart';

/// In-memory stand-in for Firebase. It follows the same contract as
/// FirestoreBackend, so these tests check how AppState behaves online.
class FakeBackend implements Backend {
  final _session = StreamController<AppUser?>.broadcast();
  final _changed = StreamController<void>.broadcast();
  final users = <String, AppUser>{};
  final branches = <Branch>[];
  final services = <Service>[];
  final orders = <Order>[];
  final notes = <AppNotification>[];
  final requests = <ExpansionRequest>[];
  int seedCalls = 0;

  void addUser(AppUser u) => users[u.email] = u;

  Stream<List<T>> _live<T>(List<T> Function() read) async* {
    yield read();
    await for (final _ in _changed.stream) {
      yield read();
    }
  }

  @override
  Stream<AppUser?> sessionChanges() async* {
    yield null;
    yield* _session.stream;
  }

  @override
  Future<String?> signIn(String email, String password) async {
    final u = users[email];
    if (u == null || u.password != password)
      return 'Incorrect email or password.';
    _session.add(u);
    return null;
  }

  @override
  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (users.containsKey(email)) return 'That email is already registered.';
    final u = AppUser(
      id: 'uid_${users.length}',
      name: name,
      email: email,
      phone: phone,
      password: password,
      role: Role.customer,
    );
    users[email] = u;
    _session.add(u);
    return null;
  }

  @override
  Future<void> signOut() async => _session.add(null);

  @override
  Stream<List<Branch>> watchBranches() => _live(() => List.of(branches));
  @override
  Stream<List<Service>> watchServices() => _live(() => List.of(services));
  @override
  Stream<List<Order>> watchOrders(AppUser user) => _live(
    () => orders
        .where((o) => user.role == Role.owner || o.customerId == user.id)
        .toList(),
  );
  @override
  Stream<List<AppNotification>> watchNotifications(AppUser user) => _live(
    () => notes
        .where(
          (n) =>
              n.userId == user.id ||
              (user.role == Role.owner && n.userId == 'owners'),
        )
        .toList(),
  );
  @override
  Stream<List<ExpansionRequest>> watchExpansionRequests() =>
      _live(() => List.of(requests));

  @override
  Future<void> seedIfEmpty(List<Branch> b, List<Service> s) async {
    seedCalls++;
    if (branches.isNotEmpty) return;
    branches.addAll(b);
    services.addAll(s);
    _changed.add(null);
  }

  @override
  Future<void> createOrder(Order o) async {
    orders.add(o);
    _changed.add(null);
  }

  @override
  Future<void> saveOrderStatus(Order o) async => _changed.add(null);
  @override
  Future<void> saveOrderLines(Order o) async => _changed.add(null);
  @override
  Future<void> saveFeedback(Order o) async => _changed.add(null);
  @override
  Future<void> saveService(Service s) async {
    if (!services.any((x) => x.id == s.id)) services.add(s);
    _changed.add(null);
  }

  @override
  Future<void> saveBranch(Branch b) async {
    if (!branches.any((x) => x.id == b.id)) branches.add(b);
    _changed.add(null);
  }

  @override
  Future<void> addNotification(AppNotification n) async {
    notes.add(
      AppNotification(
        id: 'n${notes.length}',
        userId: n.userId,
        title: n.title,
        time: n.time,
      ),
    );
    _changed.add(null);
  }

  @override
  Future<void> markNotificationsRead(List<AppNotification> items) async {
    for (final n in notes.where((n) => items.any((i) => i.id == n.id))) {
      n.read = true;
    }
    _changed.add(null);
  }

  @override
  Future<void> addExpansionRequest(ExpansionRequest r) async {
    requests.add(r);
    _changed.add(null);
  }
}

Future<void> pump() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

AppUser person(String id, String email, Role role) => AppUser(
  id: id,
  name: 'Name $id',
  email: email,
  phone: '09171112222',
  password: 'secret1',
  role: role,
);

void main() {
  group('Online mode (fake backend)', () {
    test('ready after the first session event, signed out', () async {
      final fake = FakeBackend();
      final s = AppState(clock: () => DateTime(2026, 12, 1, 12), backend: fake);
      expect(s.ready, isFalse);
      await pump();
      expect(s.ready, isTrue);
      expect(s.isLoggedIn, isFalse);
      expect(s.online, isTrue);
    });

    test(
      'owner login seeds the shop; customer then sees and books it',
      () async {
        final fake = FakeBackend()
          ..addUser(person('own1', 'owner@x.com', Role.owner))
          ..addUser(person('cus1', 'cus@x.com', Role.customer));
        final s = AppState(
          clock: () => DateTime(2026, 12, 1, 12),
          backend: fake,
        );
        await pump();

        expect(
          await s.login('owner@x.com', 'wrong'),
          equals('Incorrect email or password.'),
        );
        expect(await s.login('owner@x.com', 'secret1'), isNull);
        await pump();
        expect(s.isOwner, isTrue);
        expect(fake.seedCalls, equals(1));
        expect(s.branches.length, equals(2));
        expect(s.services.length, equals(5));
        await s.logout();
        await pump();
        expect(s.isLoggedIn, isFalse);
        expect(s.branches.length, equals(0));

        expect(await s.login('cus@x.com', 'secret1'), isNull);
        await pump();
        expect(s.isOwner, isFalse);
        expect(s.searchBranches('sparkle').length, equals(2));
        s.startCart(s.branches.first);
        s.changeQty(s.services[0], 1);
        s.changeQty(s.services[0], 1);
        s.changeQty(s.services[0], 1);
        final o = await s.placeOrder(
          address: '12 Maple',
          date: DateTime(2026, 12, 2),
          slot: AppState.timeSlots.first,
          payment: 'E-wallet',
        );
        await pump();
        expect(o.id.startsWith('FF-'), isTrue);
        expect(fake.orders.length, equals(1));
        expect(s.myOrders.length, equals(1));
        expect(s.orderById(o.id), isNotNull);
        expect(fake.notes.where((n) => n.userId == 'owners').length, equals(1));
        await s.logout();
        await pump();

        await s.login('owner@x.com', 'secret1');
        await pump();
        expect(s.unreadCount, equals(1));
        final order = s.orderById(o.id)!;
        expect(await s.acceptOrder(order), isTrue);
        expect(await s.setStatus(order, OrderStatus.pickedUp), isTrue);
        expect(await s.setStatus(order, OrderStatus.ready), isFalse);
        expect(await s.updateWeight(order, 3.2), isTrue);
        await s.markNotificationsRead();
        await pump();
        expect(s.unreadCount, equals(0));
        expect(fake.notes.where((n) => n.userId == 'cus1').length, equals(3));
      },
    );

    test('owner role cannot be self-registered online', () async {
      final fake = FakeBackend();
      final s = AppState(clock: () => DateTime(2026, 12, 1, 12), backend: fake);
      await pump();
      final err = await s.register(
        name: 'X',
        email: 'x@y.com',
        phone: '09171112222',
        password: 'secret1',
        confirm: 'secret1',
        role: Role.owner,
        ownerCode: AppState.ownerAccessCode,
      );
      expect(err != null, isTrue);
      expect(
        await s.register(
          name: 'Cust',
          email: 'c@y.com',
          phone: '09171112222',
          password: 'secret1',
          confirm: 'secret1',
          role: Role.customer,
        ),
        isNull,
      );
      await pump();
      expect(s.isLoggedIn, isTrue);
      expect(s.isOwner, isFalse);
    });
  });
}
