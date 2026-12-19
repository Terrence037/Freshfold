part of '../app_state.dart';

mixin _AppStateOrders on _AppStateBase {
  List<Branch> get branches => List.unmodifiable(_branches);
  List<Service> get services => List.unmodifiable(_services);

  Branch? branchById(String id) {
    for (final b in _branches) {
      if (b.id == id) return b;
    }
    return null;
  }

  List<Branch> searchBranches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    return _branches
        .where(
          (b) =>
              b.active &&
              (b.shopName.toLowerCase().contains(q) ||
                  b.name.toLowerCase().contains(q)),
        )
        .toList();
  }

  /// Services a customer can book at [branchId]: the branch's own services
  /// plus the shared ones, and hand wash only where the branch offers it.
  List<Service> servicesForBranch(String branchId) {
    final br = branchById(branchId);
    return _services
        .where(
          (s) =>
              (s.branchId == 'all' || s.branchId == branchId) &&
              (!s.isHandwash || (br?.offersHandwash ?? false)),
        )
        .toList();
  }

  Branch? get cartBranch => _cartBranch;
  bool get cartEmpty => _cart.isEmpty;
  double qtyOf(String serviceId) => _cart[serviceId] ?? 0;

  void startCart(Branch branch) {
    if (_cartBranch?.id != branch.id) {
      _cart.clear();
      _cartDelivery = true;
    }
    _cartBranch = branch;
    notifyListeners();
  }

  /// True when the cart will be picked up and delivered by a rider. It is
  /// always false for a branch that does not offer delivery.
  bool get cartDelivery => (_cartBranch?.offersDelivery ?? false) && _cartDelivery;

  void setCartDelivery(bool value) {
    _cartDelivery = value;
    notifyListeners();
  }

  double get cartFee => cartDelivery ? AppState.deliveryFee : 0.0;

  void changeQty(Service s, double delta) {
    if (!s.available) return;
    final q = (_cart[s.id] ?? 0) + delta;
    if (q <= 0) {
      _cart.remove(s.id);
    } else {
      _cart[s.id] = q;
    }
    notifyListeners();
  }

  List<OrderLine> get cartLines => [
    for (final s in _services)
      if (_cart.containsKey(s.id)) _lineFor(s, _cart[s.id]!),
  ];

  double get cartSubtotal =>
      round2(cartLines.fold(0.0, (a, l) => a + l.amount));
  double get cartTotal => round2(cartSubtotal + cartFee);

  String _newOrderId() {
    if (_backend == null) {
      return 'FF-${(_orderSeq++).toString().padLeft(4, '0')}';
    }
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final code = List.generate(
      5,
      (_) => alphabet[_random.nextInt(alphabet.length)],
    ).join();
    return 'FF-$code';
  }

  Future<Order> placeOrder({
    required String address,
    required DateTime date,
    required String slot,
    required String payment,
    String note = '',
  }) async {
    final user = _current;
    final branch = _cartBranch;
    if (user == null || user.role != Role.customer) {
      throw StateError('Only customers can place orders.');
    }
    if (branch == null || _cart.isEmpty) {
      throw StateError('Your cart is empty.');
    }
    final byRider = cartDelivery;
    if (byRider && address.trim().isEmpty) {
      throw StateError('Enter a pickup address.');
    }

    final o = Order(
      id: _newOrderId(),
      customerId: user.id,
      customerName: user.name,
      customerPhone: user.phone,
      branchId: branch.id,
      lines: cartLines,
      deliveryFee: cartFee,
      address: byRider ? address.trim() : '${branch.name} (drop-off)',
      pickupDate: date,
      slot: slot,
      payment: payment,
      createdAt: now,
      note: note.trim(),
      paid: payment != 'Cash on delivery',
      delivery: byRider,
    );
    if (!await _remote((b) => b.createOrder(o))) {
      throw StateError(
        'The order could not be saved. Check your connection and try again.',
      );
    }
    if (!_orders.any((x) => x.id == o.id)) _orders.add(o);
    _cart.clear();
    await _notifyOwners('New order ${o.id}', '${o.customerName}: ${o.summary}');
    notifyListeners();
    return o;
  }

  Order? orderById(String id) {
    for (final o in _orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  List<Order> get myOrders {
    final id = _current?.id;
    return _orders.where((o) => o.customerId == id).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  List<Order> ordersForBranch(String? branchId) {
    return _orders
        .where((o) => branchId == null || o.branchId == branchId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  bool _canManageOrder(Order o) {
    if (isOwner) return true;
    if ((isEmployee || isManager) && _current?.branchId == o.branchId) {
      return true;
    }
    return false;
  }

  /// Whether the signed-in staff member may update this order.
  bool canManageOrder(Order o) => _canManageOrder(o);

  Future<bool> acceptOrder(Order o) async {
    if (!_canManageOrder(o) || o.accepted) return false;
    o.accepted = true;
    notifyListeners();
    if (!await _remote((b) => b.saveOrderStatus(o))) return false;
    await _notifyUser(
      o.customerId,
      'Booking confirmed',
      'Order ${o.id} was accepted by the shop.',
    );
    return true;
  }

  Future<bool> setStatus(Order o, OrderStatus target) async {
    if (!_canManageOrder(o) || !o.accepted) return false;
    if (o.status.nextFor(o.delivery) != target) return false;
    o.status = target;
    o.history.add(StatusEntry(target, now));
    notifyListeners();
    if (!await _remote((b) => b.saveOrderStatus(o))) return false;
    await _notifyUser(
      o.customerId,
      'Order ${o.id}',
      'Status: ${target.labelFor(o.delivery)}',
    );
    return true;
  }

  /// Shares the rider's current position on an order that is out for delivery.
  Future<bool> updateRiderLocation(Order o, double lat, double lng) async {
    if (!_canManageOrder(o) || !o.delivery) return false;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;
    o.riderLat = lat;
    o.riderLng = lng;
    o.riderUpdatedAt = now;
    notifyListeners();
    final b = _backend;
    if (b is RiderBackend) {
      return _remote((_) => (b as RiderBackend).saveRiderLocation(o));
    }
    return true;
  }

  Future<bool> updateWeight(Order o, double kg) async {
    if (!_canManageOrder(o) || kg <= 0) return false;
    for (final l in o.lines) {
      if (l.unit == PriceUnit.kg) {
        l.qty = kg;
        notifyListeners();
        if (!await _remote((b) => b.saveOrderLines(o))) return false;
        await _notifyUser(
          o.customerId,
          'Final price updated',
          'Order ${o.id} total is now ${money(o.total)}.',
        );
        return true;
      }
    }
    return false;
  }

  Future<bool> submitFeedback(Order o, int rating, String comment) async {
    final user = _current;
    if (user == null || o.customerId != user.id) return false;
    if (o.status != OrderStatus.completed || o.rating != null) return false;
    if (rating < 1 || rating > 5) return false;
    o.rating = rating;
    o.feedback = comment.trim();
    notifyListeners();
    return _remote((b) => b.saveFeedback(o));
  }

  List<AppNotification> get myNotifications {
    final id = _current?.id;
    final owner = isOwner;
    return _notifications
        .where((n) => n.userId == id || (owner && n.userId == AppState.ownersId))
        .toList()
      ..sort((a, b) => b.time.compareTo(a.time));
  }

  int get unreadCount => myNotifications.where((n) => !n.read).length;

  Future<void> markNotificationsRead() async {
    final unread = myNotifications.where((n) => !n.read).toList();
    if (unread.isEmpty) return;
    for (final n in unread) {
      n.read = true;
    }
    notifyListeners();
    await _remote((b) => b.markNotificationsRead(unread));
  }
}