part of '../app_state.dart';

mixin _AppStateOwner on _AppStateBase {
  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  OwnerStats stats({String? branchId, int days = 1}) {
    final start = _day(now).subtract(Duration(days: days - 1));
    final list = ordersForBranch(branchId)
        .where((o) => !o.createdAt.isBefore(start))
        .toList();
    final all = ordersForBranch(branchId);
    return OwnerStats(
      newOrders: all.where((o) => !o.accepted).length,
      inProgress: all
          .where(
            (o) =>
                o.accepted &&
                (o.status == OrderStatus.placed ||
                    o.status == OrderStatus.pickedUp ||
                    o.status == OrderStatus.washing),
          )
          .length,
      ready: all
          .where(
            (o) =>
                o.status == OrderStatus.ready ||
                o.status == OrderStatus.outForDelivery,
          )
          .length,
      income: round2(list.fold(0.0, (s, o) => s + o.total)),
      orderCount: list.length,
    );
  }

  List<DaySales> weeklySales({String? branchId}) {
    final today = _day(now);
    return [
      for (var i = 6; i >= 0; i--)
        _salesOn(today.subtract(Duration(days: i)), branchId),
    ];
  }

  DaySales _salesOn(DateTime day, String? branchId) {
    final list = ordersForBranch(branchId)
        .where((o) => _day(o.createdAt) == day)
        .toList();
    return DaySales(
      day,
      list.length,
      round2(list.fold(0.0, (s, o) => s + o.total)),
    );
  }

  List<ServiceShare> topServices({String? branchId, int days = 7}) {
    final start = _day(now).subtract(Duration(days: days - 1));
    final counts = <String, int>{};
    var total = 0;
    for (final o in ordersForBranch(
      branchId,
    ).where((o) => !o.createdAt.isBefore(start))) {
      for (final l in o.lines) {
        counts[l.name] = (counts[l.name] ?? 0) + 1;
        total++;
      }
    }
    if (total == 0) return [];
    final shares =
        counts.entries
            .map((e) => ServiceShare(e.key, (e.value * 100 / total).round()))
            .toList()
          ..sort((a, b) => b.percent.compareTo(a.percent));
    return shares.take(3).toList();
  }

  List<DaySales> salesReport(DateTime from, DateTime to, {String? branchId}) {
    final end = _day(to);
    final rows = <DaySales>[];
    for (
      var d = _day(from);
      !d.isAfter(end);
      d = d.add(const Duration(days: 1))
    ) {
      rows.add(_salesOn(d, branchId));
    }
    return rows;
  }

  String reportCsv(List<DaySales> rows) {
    final b = StringBuffer('Date,Orders,Sales\n');
    for (final r in rows) {
      b.writeln(
        '${r.date.year}-${r.date.month.toString().padLeft(2, '0')}-${r.date.day.toString().padLeft(2, '0')},${r.orders},${r.sales.toStringAsFixed(2)}',
      );
    }
    return b.toString();
  }

  /// Owners edit every service; a manager edits only their own branch's.
  bool canEditService(Service s) =>
      isOwner || (isManager && s.branchId == _current?.branchId);

  Future<bool> toggleService(Service s) async {
    if (!canEditService(s)) return false;
    s.available = !s.available;
    notifyListeners();
    return _remote((b) => b.saveService(s));
  }

  Future<bool> setServicePrice(Service s, double price) async {
    if (!canEditService(s) || price <= 0) return false;
    s.price = price;
    notifyListeners();
    return _remote((b) => b.saveService(s));
  }

  Future<bool> setServiceImage(Service s, String url) async {
    if (!canEditService(s)) return false;
    s.imageUrl = url;
    notifyListeners();
    return _remote((b) => b.saveService(s));
  }

  Future<String?> addService({
    required String name,
    required String category,
    required double price,
    required PriceUnit unit,
    String branchId = 'all',
  }) async {
    if (!isOwner && !isManager) {
      return 'Only the owner or a branch manager can add services.';
    }
    if (name.trim().isEmpty) return 'Enter a service name.';
    if (price <= 0) return 'Enter a price greater than zero.';
    // A manager can only add services for their own branch.
    final scope = isManager ? (_current?.branchId ?? '') : branchId;
    if (scope.isEmpty) return 'No branch is assigned to your account.';
    if (category == AppState.handWashCategory && scope != 'all') {
      Branch? br;
      for (final x in _branches) {
        if (x.id == scope) br = x;
      }
      if (br != null && !br.offersHandwash) {
        return 'Turn on hand wash for ${br.name} before adding hand wash services.';
      }
    }
    final s = Service(
      id: _newId('s'),
      name: name.trim(),
      description: isManager ? 'Added by the branch manager' : 'Added by the owner',
      category: category,
      price: price,
      unit: unit,
      branchId: scope,
    );
    if (!await _remote((b) => b.saveService(s))) {
      return 'The service could not be saved.';
    }
    if (!_services.any((x) => x.id == s.id)) _services.add(s);
    notifyListeners();
    return null;
  }

  Future<bool> setShopName(String name) async {
    final clean = name.trim();
    if (!isOwner || clean.isEmpty) return false;
    _shopName = clean;
    for (final br in _branches) {
      br.shopName = clean;
    }
    notifyListeners();
    final b = _backend;
    if (b is ShopSettingsBackend) {
      final ok = await _remote((_) => (b as ShopSettingsBackend).saveShopName(clean));
      if (!ok) return false;
    }
    for (final br in _branches) {
      await _remote((be) => be.saveBranch(br));
    }
    return true;
  }

  Future<String?> addBranch({
    required String name,
    required String address,
    required String hours,
  }) async {
    if (!isOwner) return 'Only the owner can add branches.';
    if (name.trim().isEmpty) return 'Enter a branch name.';
    if (address.trim().isEmpty) return 'Enter the branch address.';
    final br = Branch(
      id: _newId('b'),
      shopName: shopName,
      name: name.trim(),
      address: address.trim(),
      hours: hours.trim().isEmpty ? '8 AM to 8 PM' : hours.trim(),
    );
    if (!await _remote((b) => b.saveBranch(br))) {
      return 'The branch could not be saved.';
    }
    if (!_branches.any((x) => x.id == br.id)) _branches.add(br);
    notifyListeners();
    return null;
  }

  Future<bool> setBranchHours(Branch b, String hours) async {
    if (!canManageBranch(b.id) || hours.trim().isEmpty) return false;
    b.hours = hours.trim();
    notifyListeners();
    return _remote((be) => be.saveBranch(b));
  }

  /// Turns delivery and hand wash on or off for one branch.
  Future<bool> setBranchOptions(
    Branch b, {
    bool? delivery,
    bool? handwash,
  }) async {
    if (!canManageBranch(b.id)) return false;
    if (delivery != null) b.offersDelivery = delivery;
    if (handwash != null) b.offersHandwash = handwash;
    notifyListeners();
    return _remote((be) => be.saveBranch(b));
  }

  /// Sets the shop's position on the map.
  Future<bool> setBranchLocation(Branch b, double lat, double lng) async {
    if (!canManageBranch(b.id)) return false;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;
    b.lat = lat;
    b.lng = lng;
    notifyListeners();
    return _remote((be) => be.saveBranch(b));
  }

  List<ExpansionRequest> get expansionRequests => List.unmodifiable(_requests);

  Future<void> requestExpansion(String type, String note) async {
    if (!isOwner) return;
    final r = ExpansionRequest(type: type, note: note.trim(), time: now);
    if (_backend == null) {
      _requests.add(r);
      notifyListeners();
      return;
    }
    await _remote((b) => b.addExpansionRequest(r));
  }
}