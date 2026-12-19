part of '../app_state.dart';

mixin _AppStateSeed on _AppStateBase {
  @override
  List<DetergentItem> defaultDetergents() => [
    DetergentItem(
      id: 'd1',
      name: 'FreshFold Ultra Liquid',
      brand: 'Sparkle Supply',
      category: 'Liquid Detergent',
      stock: 18,
      minStock: 8,
      unit: 'L',
      branchId: 'b1',
      note: 'Primary everyday wash',
      updatedAt: now,
    ),
    DetergentItem(
      id: 'd2',
      name: 'Spring Breeze Softener',
      brand: 'Downy Pro',
      category: 'Fabric Softener',
      stock: 4,
      minStock: 6,
      unit: 'L',
      branchId: 'b1',
      note: 'Reorder when below 6 L',
      updatedAt: now,
    ),
    DetergentItem(
      id: 'd3',
      name: 'OxiWhite Stain Remover',
      brand: 'Vanish',
      category: 'Bleach & Stain',
      stock: 0,
      minStock: 4,
      unit: 'bottles',
      branchId: 'b2',
      note: 'For whites & collar spots',
      updatedAt: now,
    ),
    DetergentItem(
      id: 'd4',
      name: 'Hypoallergenic Baby Wash',
      brand: 'GentleCare',
      category: 'Liquid Detergent',
      stock: 11,
      minStock: 5,
      unit: 'L',
      branchId: 'all',
      note: 'Sensitive skin orders',
      updatedAt: now,
    ),
  ];

  @override
  void _seed() {
    AppUser u(
      String id,
      String name,
      String email,
      String phone,
      String pw,
      Role r, {
      String? branchId,
    }) => AppUser(
      id: id,
      name: name,
      email: email,
      phone: phone,
      password: pw,
      role: r,
      branchId: branchId,
    );
    final staff1 = u(
      'u_emp1',
      'Marco Cruz',
      'marco@sparkle.com',
      '09170000010',
      'staff123',
      Role.employee,
      branchId: 'b1',
    );
    final manager1 = u(
      'u_mgr1',
      'Lena Torres',
      'lena@sparkle.com',
      '09170000020',
      'manager123',
      Role.manager,
      branchId: 'b1',
    );
    _users.addAll([
      u('u_owner', 'Sparkle Owner', 'owner@sparkle.com', '09170000001', 'owner123', Role.owner),
      manager1,
      staff1,
      u('u_maria', 'Maria Santos', 'maria@email.com', '09171234567', 'demo123', Role.customer),
      u('u_juan', 'Juan Dela Cruz', 'juan@email.com', '09171234568', 'demo123', Role.customer),
      u('u_ana', 'Ana Reyes', 'ana@email.com', '09171234569', 'demo123', Role.customer),
      u('u_carlo', 'Carlo Lim', 'carlo@email.com', '09171234570', 'demo123', Role.customer),
    ]);
    _employees.addAll([manager1, staff1]);
    _attendance.add(
      AttendanceRecord(
        id: 'att_seed_1',
        employeeId: staff1.id,
        employeeName: staff1.name,
        branchId: 'b1',
        clockIn: now.subtract(const Duration(hours: 2, minutes: 15)),
      ),
    );
    _branches.addAll(AppState.defaultBranches());
    _services.addAll(AppState.defaultServices());
    _detergents.addAll(defaultDetergents());

    final today = DateTime(now.year, now.month, now.day);
    const perDay = [8, 11, 9, 13, 12, 15];
    final pool = ['u_maria', 'u_juan', 'u_ana', 'u_carlo'];
    for (var d = 6; d >= 1; d--) {
      final count = perDay[6 - d];
      for (var i = 0; i < count; i++) {
        final svc =
            _services[i % 10 < 6
                ? 0
                : (i % 10 < 8 ? 1 : (i % 10 == 8 ? 2 : 3))];
        final qty = svc.unit == PriceUnit.kg ? 2.0 + (i % 4) : 1.0 + (i % 2);
        final created = today
            .subtract(Duration(days: d))
            .add(Duration(hours: 9 + (i % 9)));
        final o = _makeOrder(
          customer: _userById(pool[i % pool.length])!,
          branchId: i % 3 == 0 ? 'b2' : 'b1',
          lines: [_lineFor(svc, qty)],
          created: created,
          payment: i % 5 == 0 ? 'Cash on delivery' : 'E-wallet',
        );
        _forceStatus(o, OrderStatus.completed);
        if (i % 8 == 0) {
          o.rating = 5;
          o.feedback = 'Clean and on time.';
        }
      }
    }

    final maria = _userById('u_maria')!;
    final juan = _userById('u_juan')!;
    final ana = _userById('u_ana')!;
    final carlo = _userById('u_carlo')!;
    final t = now;

    final washing = _makeOrder(
      customer: maria,
      branchId: 'b1',
      lines: [_lineFor(_services[0], 3)],
      created: t.subtract(const Duration(hours: 3)),
      payment: 'E-wallet',
    );
    _forceStatus(washing, OrderStatus.washing);

    final ready = _makeOrder(
      customer: ana,
      branchId: 'b1',
      lines: [_lineFor(_services[2], 2)],
      created: t.subtract(const Duration(hours: 5)),
      payment: 'Cash on delivery',
    );
    _forceStatus(ready, OrderStatus.ready);

    final delivering = _makeOrder(
      customer: carlo,
      branchId: 'b2',
      lines: [_lineFor(_services[0], 4)],
      created: t.subtract(const Duration(hours: 6)),
      payment: 'E-wallet',
    );
    _forceStatus(delivering, OrderStatus.outForDelivery);

    _makeOrder(
      customer: juan,
      branchId: 'b1',
      lines: [_lineFor(_services[1], 5)],
      created: t.subtract(const Duration(minutes: 40)),
      payment: 'E-wallet',
    );
    _makeOrder(
      customer: ana,
      branchId: 'b2',
      lines: [_lineFor(_services[0], 2)],
      created: t.subtract(const Duration(minutes: 25)),
      payment: 'Cash on delivery',
    );
    _makeOrder(
      customer: carlo,
      branchId: 'b1',
      lines: [_lineFor(_services[3], 1)],
      created: t.subtract(const Duration(minutes: 10)),
      payment: 'E-wallet',
    );
  }

  Order _makeOrder({
    required AppUser customer,
    required String branchId,
    required List<OrderLine> lines,
    required DateTime created,
    required String payment,
    String address = '12 Maple Street, Unit 4B',
  }) {
    final o = Order(
      id: 'FF-${(_orderSeq++).toString().padLeft(4, '0')}',
      customerId: customer.id,
      customerName: customer.name,
      customerPhone: customer.phone,
      branchId: branchId,
      lines: lines,
      deliveryFee: AppState.deliveryFee,
      address: address,
      pickupDate: created,
      slot: AppState.timeSlots.first,
      payment: payment,
      createdAt: created,
      paid: payment != 'Cash on delivery',
    );
    _orders.add(o);
    return o;
  }

  void _forceStatus(Order o, OrderStatus target) {
    o.accepted = true;
    for (final s in OrderStatus.values) {
      if (s.index == 0) continue;
      if (s.index > target.index) break;
      o.status = s;
      o.history.add(
        StatusEntry(s, o.createdAt.add(Duration(minutes: 45 * s.index))),
      );
    }
  }

  AppUser? _userById(String id) {
    for (final u in _users) {
      if (u.id == id) return u;
    }
    return null;
  }
}