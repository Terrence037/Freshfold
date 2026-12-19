import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'backend.dart';
import 'models.dart';

part 'state/app_state_auth.dart';
part 'state/app_state_inventory.dart';
part 'state/app_state_orders.dart';
part 'state/app_state_owner.dart';
part 'state/app_state_seed.dart';
part 'state/app_state_staff.dart';

abstract class _AppStateBase extends ChangeNotifier {
  _AppStateBase({DateTime Function()? clock, Backend? backend})
    : _clock = clock ?? DateTime.now,
      // ignore: prefer_initializing_formals
      _backend = backend;

  final DateTime Function() _clock;
  final Backend? _backend;
  DateTime get now => _clock();

  final List<AppUser> _users = [];
  final List<Branch> _branches = [];
  final List<Service> _services = [];
  final List<Order> _orders = [];
  final List<AppNotification> _notifications = [];
  final List<ExpansionRequest> _requests = [];
  final List<DetergentItem> _detergents = [];
  final List<AppUser> _employees = [];
  final List<AttendanceRecord> _attendance = [];

  StreamSubscription<AppUser?>? _sessionSub;
  StreamSubscription<String?>? _shopSub;
  final List<StreamSubscription<dynamic>> _dataSubs = [];

  bool _ready = false;
  int _orderSeq = 100;
  int _idSeq = 100;
  AppUser? _current;
  String? _shopName;

  Branch? _cartBranch;
  bool _cartDelivery = true;
  final Map<String, double> _cart = {};
  final Random _random = Random();

  bool get ready => _ready;
  bool get online => _backend != null;
  bool get ownerSelfRegistration => _backend == null;
  bool get isOwner => _current?.role == Role.owner;
  bool get isManager => _current?.role == Role.manager;
  bool get isEmployee => _current?.role == Role.employee;
  bool get isStaff => isOwner || isManager || isEmployee;

  /// The branch a manager or employee works at (null for the owner).
  String? get myBranchId => _current?.branchId;

  /// Owners manage every branch; a manager only manages their own.
  bool canManageBranch(String branchId) =>
      isOwner || (isManager && _current?.branchId == branchId);

  String get shopName {
    final remote = _shopName?.trim();
    if (remote != null && remote.isNotEmpty) return remote;
    if (_branches.isNotEmpty && _branches.first.shopName.trim().isNotEmpty) {
      return _branches.first.shopName;
    }
    return 'FreshFold';
  }

  String? get configuredShopName {
    final remote = _shopName?.trim();
    if (remote != null && remote.isNotEmpty) return remote;
    if (_branches.isNotEmpty && _branches.first.shopName.trim().isNotEmpty) {
      return _branches.first.shopName;
    }
    return null;
  }

  void _seed();
  void _cancelData();
  List<DetergentItem> defaultDetergents();
  List<Order> ordersForBranch(String? branchId);

  OrderLine _lineFor(Service s, double qty) => OrderLine(
    serviceId: s.id,
    name: s.name,
    price: s.price,
    unit: s.unit,
    qty: qty,
  );

  String _newId(String prefix) =>
      '$prefix${now.microsecondsSinceEpoch}${_idSeq++}';

  Future<bool> _remote(Future<void> Function(Backend b) action) async {
    final b = _backend;
    if (b == null) return true;
    try {
      await action(b).timeout(const Duration(seconds: 8));
    } on TimeoutException {
      debugPrint('FreshFold: write is queued (slow or no connection)');
    } catch (e) {
      debugPrint('FreshFold write error: $e');
      return false;
    }
    return true;
  }

  Future<void> _notifyUser(String userId, String title, String body) async {
    final n = AppNotification(
      userId: userId,
      title: '$title\n$body',
      time: now,
    );
    if (_backend == null) {
      _notifications.add(n);
      return;
    }
    await _remote((b) => b.addNotification(n));
  }

  Future<void> _notifyOwners(String title, String body) =>
      _notifyUser(AppState.ownersId, title, body);

  @override
  void dispose() {
    _sessionSub?.cancel();
    _shopSub?.cancel();
    _cancelData();
    super.dispose();
  }
}

/// Single source of truth for the app.
class AppState extends _AppStateBase
    with
        _AppStateSeed,
        _AppStateAuth,
        _AppStateOrders,
        _AppStateOwner,
        _AppStateInventory,
        _AppStateStaff {
  AppState({super.clock, super.backend}) {
    _initState();
  }

  static const String ownerAccessCode = 'SPARKLE2026';
  static const double deliveryFee = 2.0;
  static const String ownersId = 'owners';
  static const String handWashCategory = 'Hand wash';

  static const List<String> timeSlots = [
    '9\u201311 AM',
    '1\u20133 PM',
    '4\u20136 PM',
  ];
  static const List<String> paymentMethods = [
    'E-wallet',
    'Credit / debit card',
    'Cash on delivery',
  ];
  static const List<String> detergentCategories = [
    'Liquid Detergent',
    'Fabric Softener',
    'Bleach & Stain',
    'Pods & Powder',
    'Sanitizer',
  ];
  static const List<String> detergentUnits = [
    'L',
    'kg',
    'bottles',
    'packs',
  ];

  static List<Branch> defaultBranches() => [
    Branch(
      id: 'b1',
      shopName: 'Sparkle Laundry',
      name: 'Main Street Branch',
      address: '12 Main Street',
      hours: '8 AM to 8 PM',
      offersDelivery: true,
      offersHandwash: true,
      lat: 7.0731,
      lng: 125.6128,
    ),
    Branch(
      id: 'b2',
      shopName: 'Sparkle Laundry',
      name: 'Park Avenue Branch',
      address: '45 Park Avenue',
      hours: '8 AM to 7 PM',
      offersDelivery: true,
      offersHandwash: false,
      lat: 7.0907,
      lng: 125.6087,
    ),
  ];

  static List<Service> defaultServices() => [
    Service(
      id: 's1',
      name: 'Wash and fold',
      description: 'Washed, dried, folded',
      category: 'Wash',
      price: 1.50,
      unit: PriceUnit.kg,
    ),
    Service(
      id: 's2',
      name: 'Wash, dry, and iron',
      description: 'Pressed and ready to wear',
      category: 'Wash',
      price: 2.40,
      unit: PriceUnit.kg,
    ),
    Service(
      id: 's3',
      name: 'Dry cleaning',
      description: 'Suits, dresses, delicates',
      category: 'Dry clean',
      price: 6.00,
      unit: PriceUnit.item,
    ),
    Service(
      id: 's4',
      name: 'Bedding and comforters',
      description: 'Sheets, covers, comforters',
      category: 'Bedding',
      price: 9.00,
      unit: PriceUnit.item,
    ),
    Service(
      id: 's5',
      name: 'Hand wash (delicates)',
      description: 'Washed by hand with gentle soap',
      category: handWashCategory,
      price: 3.50,
      unit: PriceUnit.kg,
    ),
  ];
}