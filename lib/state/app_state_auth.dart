part of '../app_state.dart';

mixin _AppStateAuth on _AppStateBase {
  AppUser? get currentUser => _current;
  bool get isLoggedIn => _current != null;

  void _initState() {
    final b = _backend;
    if (b == null) {
      _seed();
      _ready = true;
    } else {
      if (b is ShopSettingsBackend) {
        _shopSub = (b as ShopSettingsBackend).watchShopName().listen(
          (name) {
            _shopName = name;
            notifyListeners();
          },
          onError: (Object e) => debugPrint('FreshFold shop settings error: $e'),
        );
      }
      _sessionSub = b.sessionChanges().listen(
        _onSession,
        onError: (Object e) {
          debugPrint('FreshFold session error: $e');
          _ready = true;
          notifyListeners();
        },
      );
    }
  }

  Future<void> _onSession(AppUser? user) async {
    if (user == null) {
      _endSession();
    } else {
      final changed =
          _current?.id != user.id ||
          _current?.role != user.role ||
          _current?.branchId != user.branchId;
      _current = user;
      if (changed) _startSession(user);
    }
    _ready = true;
    notifyListeners();
  }

  void _startSession(AppUser user) {
    final b = _backend;
    if (b == null) return;
    _cancelData();
    _clearData();
    void onErr(Object e) => debugPrint('FreshFold sync error: $e');
    _dataSubs.addAll([
      b.watchBranches().listen((v) => _replace(_branches, v), onError: onErr),
      b.watchServices().listen((v) => _replace(_services, v), onError: onErr),
      b.watchOrders(user).listen((v) => _replace(_orders, v), onError: onErr),
      b
          .watchNotifications(user)
          .listen((v) => _replace(_notifications, v), onError: onErr),
      if (user.role == Role.owner)
        b.watchExpansionRequests().listen(
          (v) => _replace(_requests, v),
          onError: onErr,
        ),
    ]);
    if (b is StaffBackend &&
        (user.role == Role.owner ||
            user.role == Role.manager ||
            user.role == Role.employee)) {
      final staff = b as StaffBackend;
      _dataSubs.add(
        staff.watchAttendance(user).listen(
          (v) => _replace(_attendance, v),
          onError: onErr,
        ),
      );
      if (user.role == Role.owner || user.role == Role.manager) {
        _dataSubs.add(
          staff.watchEmployees().listen(
            (v) => _replace(_employees, v),
            onError: onErr,
          ),
        );
      }
    }
    if (user.role == Role.owner) {
      b
          .seedIfEmpty(AppState.defaultBranches(), AppState.defaultServices())
          .catchError(onErr);
      if (b is InventoryBackend) {
        final inv = b as InventoryBackend;
        _dataSubs.add(
          inv.watchDetergents().listen(
            (v) => _replace(_detergents, v),
            onError: onErr,
          ),
        );
        inv.seedDetergentsIfEmpty(defaultDetergents()).catchError(onErr);
      } else {
        _detergents.addAll(defaultDetergents());
      }
    }
  }

  void _endSession() {
    _cancelData();
    _clearData();
    _current = null;
    _cart.clear();
    _cartBranch = null;
    _cartDelivery = true;
  }

  @override
  void _cancelData() {
    for (final s in _dataSubs) {
      s.cancel();
    }
    _dataSubs.clear();
  }

  void _clearData() {
    _branches.clear();
    _services.clear();
    _orders.clear();
    _notifications.clear();
    _requests.clear();
    _detergents.clear();
    _employees.clear();
    _attendance.clear();
  }

  void _replace<T>(List<T> target, List<T> items) {
    target
      ..clear()
      ..addAll(items);
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    final e = email.trim();
    if (e.isEmpty || password.isEmpty) return 'Enter your email and password.';
    final b = _backend;
    if (b != null) return b.signIn(e, password);
    for (final u in _users) {
      if (u.email.toLowerCase() == e.toLowerCase() && u.password == password) {
        if (!u.active) return 'This staff account is currently deactivated.';
        _current = u;
        notifyListeners();
        return null;
      }
    }
    return 'Incorrect email or password.';
  }

  Future<String?> signInWithGoogle() async {
    final b = _backend;
    if (b is GoogleAuthBackend) {
      return (b as GoogleAuthBackend).signInWithGoogle();
    }
    return 'Connect Firebase Authentication (run on Android with useFirebase = true) to sign in with Google.';
  }

  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirm,
    required Role role,
    String ownerCode = '',
  }) async {
    final e = email.trim().toLowerCase();
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (name.trim().isEmpty) return 'Enter your full name.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      return 'Enter a valid email address.';
    }
    if (digits.length < 10) return 'Enter a valid mobile number.';
    if (password.length < 6) return 'Password must be at least 6 characters.';
    if (password != confirm) return 'Passwords do not match.';

    final b = _backend;
    if (b != null) {
      if (role != Role.customer) {
        return 'Only the company owner account can manage staff and the shop.';
      }
      return b.register(
        name: name.trim(),
        email: e,
        phone: phone.trim(),
        password: password,
      );
    }

    if (_users.any((u) => u.email.toLowerCase() == e)) {
      return 'That email is already registered.';
    }
    if (role == Role.owner && ownerCode.trim() != AppState.ownerAccessCode) {
      return 'Incorrect shop access code.';
    }
    final user = AppUser(
      id: 'u_${_idSeq++}',
      name: name.trim(),
      email: e,
      phone: phone.trim(),
      password: password,
      role: role,
    );
    _users.add(user);
    _current = user;
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    final b = _backend;
    if (b != null) {
      await b.signOut();
      return;
    }
    _current = null;
    _cart.clear();
    _cartBranch = null;
    notifyListeners();
  }
}