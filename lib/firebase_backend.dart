import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import 'backend.dart';
import 'models.dart';

/// Firebase Authentication + Cloud Firestore implementation of [Backend].
class FirestoreBackend
    implements
        Backend,
        InventoryBackend,
        GoogleAuthBackend,
        ShopSettingsBackend,
        StaffBackend,
        RiderBackend {
  FirestoreBackend({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  bool _registering = false;

  CollectionReference<Map<String, dynamic>> _col(String name) =>
      _db.collection(name);

  // ------------------------------------------------------------ conversions

  static DateTime _date(dynamic v) =>
      v is Timestamp ? v.toDate() : DateTime.now();
  static DateTime? _dateOrNull(dynamic v) =>
      v is Timestamp ? v.toDate() : null;
  static double _num(dynamic v) => v is num ? v.toDouble() : 0;
  static String _str(dynamic v) => v is String ? v : '';

  static OrderStatus _status(dynamic v) => OrderStatus.values.firstWhere(
    (s) => s.name == v,
    orElse: () => OrderStatus.placed,
  );

  static Role _role(dynamic v) => switch (v) {
    'owner' => Role.owner,
    'manager' => Role.manager,
    'employee' => Role.employee,
    _ => Role.customer,
  };

  static String _roleName(Role r) => switch (r) {
    Role.owner => 'owner',
    Role.manager => 'manager',
    Role.employee => 'employee',
    Role.customer => 'customer',
  };

  static double? _numOrNull(dynamic v) => v is num ? v.toDouble() : null;

  static AppUser _user(String id, Map<String, dynamic> m) => AppUser(
    id: id,
    name: _str(m['name']),
    email: _str(m['email']),
    phone: _str(m['phone']),
    password: '',
    role: _role(m['role']),
    branchId: m['branchId'] is String ? m['branchId'] as String : null,
    active: m['active'] != false,
  );

  static Branch _branch(String id, Map<String, dynamic> m) => Branch(
    id: id,
    shopName: _str(m['shopName']),
    name: _str(m['name']),
    address: _str(m['address']),
    hours: _str(m['hours']),
    active: m['active'] != false,
    offersDelivery: m['offersDelivery'] != false,
    offersHandwash: m['offersHandwash'] == true,
    lat: _numOrNull(m['lat']),
    lng: _numOrNull(m['lng']),
  );

  static Map<String, dynamic> _branchMap(Branch b) => {
    'shopName': b.shopName,
    'name': b.name,
    'address': b.address,
    'hours': b.hours,
    'active': b.active,
    'offersDelivery': b.offersDelivery,
    'offersHandwash': b.offersHandwash,
    'lat': b.lat,
    'lng': b.lng,
  };

  static Service _service(String id, Map<String, dynamic> m) => Service(
    id: id,
    name: _str(m['name']),
    description: _str(m['description']),
    category: _str(m['category']),
    price: _num(m['price']),
    unit: m['unit'] == 'kg' ? PriceUnit.kg : PriceUnit.item,
    available: m['available'] != false,
    imageUrl: m['imageUrl'] is String ? m['imageUrl'] as String : null,
    branchId: _str(m['branchId']).isEmpty ? 'all' : _str(m['branchId']),
  );

  static Map<String, dynamic> _serviceMap(Service s) => {
    'name': s.name,
    'description': s.description,
    'category': s.category,
    'price': s.price,
    'unit': s.unit == PriceUnit.kg ? 'kg' : 'item',
    'available': s.available,
    'imageUrl': s.imageUrl,
    'branchId': s.branchId,
  };

  static DetergentItem _detergent(String id, Map<String, dynamic> m) =>
      DetergentItem(
        id: id,
        name: _str(m['name']),
        brand: _str(m['brand']),
        category: _str(m['category']).isEmpty
            ? 'Liquid Detergent'
            : _str(m['category']),
        stock: _num(m['stock']),
        minStock: m['minStock'] is num ? _num(m['minStock']) : 5,
        unit: _str(m['unit']).isEmpty ? 'L' : _str(m['unit']),
        branchId: _str(m['branchId']).isEmpty ? 'all' : _str(m['branchId']),
        note: _str(m['note']),
        updatedAt: _date(m['updatedAt']),
      );

  static Map<String, dynamic> _detergentMap(DetergentItem d) => {
    'name': d.name,
    'brand': d.brand,
    'category': d.category,
    'stock': d.stock,
    'minStock': d.minStock,
    'unit': d.unit,
    'branchId': d.branchId,
    'note': d.note,
    'updatedAt': Timestamp.fromDate(d.updatedAt),
  };

  static AttendanceRecord _attendance(String id, Map<String, dynamic> m) =>
      AttendanceRecord(
        id: id,
        employeeId: _str(m['employeeId']),
        employeeName: _str(m['employeeName']),
        branchId: _str(m['branchId']),
        clockIn: _date(m['clockIn']),
        clockOut: _dateOrNull(m['clockOut']),
        note: _str(m['note']),
      );

  static Map<String, dynamic> _attendanceMap(AttendanceRecord r) => {
    'employeeId': r.employeeId,
    'employeeName': r.employeeName,
    'branchId': r.branchId,
    'clockIn': Timestamp.fromDate(r.clockIn),
    'clockOut': r.clockOut == null ? null : Timestamp.fromDate(r.clockOut!),
    'note': r.note,
  };

  static List<Map<String, dynamic>> _linesMap(Order o) => [
    for (final l in o.lines)
      {
        'serviceId': l.serviceId,
        'name': l.name,
        'price': l.price,
        'unit': l.unit == PriceUnit.kg ? 'kg' : 'item',
        'qty': l.qty,
      },
  ];

  static List<Map<String, dynamic>> _historyMap(Order o) => [
    for (final h in o.history)
      {'status': h.status.name, 'time': Timestamp.fromDate(h.time)},
  ];

  static Map<String, dynamic> _orderMap(Order o) => {
    'customerId': o.customerId,
    'customerName': o.customerName,
    'customerPhone': o.customerPhone,
    'branchId': o.branchId,
    'lines': _linesMap(o),
    'deliveryFee': o.deliveryFee,
    'total': o.total,
    'address': o.address,
    'pickupDate': Timestamp.fromDate(o.pickupDate),
    'slot': o.slot,
    'payment': o.payment,
    'createdAt': Timestamp.fromDate(o.createdAt),
    'note': o.note,
    'paid': o.paid,
    'status': o.status.name,
    'accepted': o.accepted,
    'history': _historyMap(o),
    'delivery': o.delivery,
  };

  static Order _order(String id, Map<String, dynamic> m) {
    final lines = ((m['lines'] as List<dynamic>?) ?? []).map((e) {
      final l = e as Map<String, dynamic>;
      return OrderLine(
        serviceId: _str(l['serviceId']),
        name: _str(l['name']),
        price: _num(l['price']),
        unit: l['unit'] == 'kg' ? PriceUnit.kg : PriceUnit.item,
        qty: _num(l['qty']),
      );
    }).toList();
    final o = Order(
      id: id,
      customerId: _str(m['customerId']),
      customerName: _str(m['customerName']),
      customerPhone: _str(m['customerPhone']),
      branchId: _str(m['branchId']),
      lines: lines,
      deliveryFee: _num(m['deliveryFee']),
      address: _str(m['address']),
      pickupDate: _date(m['pickupDate']),
      slot: _str(m['slot']),
      payment: _str(m['payment']),
      createdAt: _date(m['createdAt']),
      note: _str(m['note']),
      paid: m['paid'] == true,
      delivery: m['delivery'] != false,
    );
    o.riderLat = _numOrNull(m['riderLat']);
    o.riderLng = _numOrNull(m['riderLng']);
    o.riderUpdatedAt = _dateOrNull(m['riderUpdatedAt']);
    o.status = _status(m['status']);
    o.accepted = m['accepted'] == true;
    o.rating = m['rating'] is num ? (m['rating'] as num).toInt() : null;
    o.feedback = m['feedback'] is String ? m['feedback'] as String : null;
    o.history
      ..clear()
      ..addAll(
        ((m['history'] as List<dynamic>?) ?? []).map((e) {
          final h = e as Map<String, dynamic>;
          return StatusEntry(_status(h['status']), _date(h['time']));
        }),
      );
    if (o.history.isEmpty) {
      o.history.add(StatusEntry(OrderStatus.placed, o.createdAt));
    }
    return o;
  }

  static AppNotification _notification(String id, Map<String, dynamic> m) =>
      AppNotification(
        id: id,
        userId: _str(m['userId']),
        title: _str(m['title']),
        time: _date(m['time']),
        read: m['read'] == true,
      );

  static ExpansionRequest _request(Map<String, dynamic> m) => ExpansionRequest(
    type: _str(m['type']),
    note: _str(m['note']),
    time: _date(m['time']),
  );

  static String _authMessage(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'email-already-in-use':
        return 'That email is already registered.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled in Firebase Authentication yet.';
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
        return 'Google sign-in was cancelled.';
      case 'popup-blocked':
        return 'Allow popups for this site and try Google sign-in again.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with this email using a different sign-in method.';
      default:
        return 'Something went wrong ($code).';
    }
  }

  // ---------------------------------------------------------------- session

  @override
  Stream<AppUser?> sessionChanges() {
    late StreamController<AppUser?> controller;
    StreamSubscription<User?>? authSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? profileSub;

    controller = StreamController<AppUser?>(
      onListen: () {
        authSub = _auth.authStateChanges().listen((user) {
          profileSub?.cancel();
          profileSub = null;
          if (user == null) {
            controller.add(null);
            return;
          }
          profileSub = _col('users')
              .doc(user.uid)
              .snapshots()
              .listen((snap) async {
                final data = snap.data();
                if (snap.exists && data != null) {
                  controller.add(_user(snap.id, data));
                } else if (!_registering) {
                  try {
                    await _createDefaultProfile(user);
                  } catch (e) {
                    controller.addError(e);
                  }
                }
              }, onError: controller.addError);
        }, onError: controller.addError);
      },
      onCancel: () {
        profileSub?.cancel();
        authSub?.cancel();
      },
    );
    return controller.stream;
  }

  Future<void> _createDefaultProfile(User user) {
    final email = (user.email ?? '').trim();
    return _col('users').doc(user.uid).set({
      'name':
          user.displayName ??
          (email.contains('@') ? email.split('@').first : 'Customer'),
      'email': email,
      'phone': user.phoneNumber ?? '',
      'role': 'customer',
      'active': true,
    });
  }

  @override
  Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e.code);
    } catch (_) {
      return 'Login failed. Check your connection and try again.';
    }
  }

  @override
  Future<String?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider()..addScope('email');
        await _auth.signInWithPopup(provider);
        return null;
      }
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        return 'Google sign-in was cancelled.';
      }
      final googleAuth = await googleUser.authentication;
      if (googleAuth.idToken == null) {
        return 'Google sign-in failed to get an ID token. Make sure your Android SHA-1 is added in Firebase Console.';
      }
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await _auth.signInWithCredential(credential);
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e.code);
    } catch (e) {
      return 'Google sign-in failed: $e';
    }
  }

  @override
  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _registering = true;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _col('users').doc(cred.user!.uid).set({
        'name': name,
        'email': email,
        'phone': phone,
        'role': 'customer',
        'active': true,
      });
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e.code);
    } catch (e) {
      return 'Could not create the account: $e';
    } finally {
      _registering = false;
    }
  }

  /// Creates an employee Auth account via a secondary FirebaseApp so the
  /// signed-in Owner stays logged in.
  @override
  Future<String?> registerEmployee({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String branchId,
    Role role = Role.employee,
  }) async {
    FirebaseApp? secondary;
    try {
      final primary = _auth.app;
      final appName = 'emp-reg-${DateTime.now().microsecondsSinceEpoch}';
      secondary = await Firebase.initializeApp(
        name: appName,
        options: primary.options,
      );
      final secAuth = FirebaseAuth.instanceFor(app: secondary);
      final cred = await secAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = cred.user!.uid;
      await _col('users').doc(uid).set({
        'name': name,
        'email': email,
        'phone': phone,
        'role': _roleName(role == Role.manager ? Role.manager : Role.employee),
        'branchId': branchId,
        'active': true,
      });
      await secAuth.signOut();
      return null;
    } on FirebaseAuthException catch (e) {
      return _authMessage(e.code);
    } catch (e) {
      return 'Could not register employee: $e';
    } finally {
      try {
        await secondary?.delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  // ---------------------------------------------------------------- streams

  @override
  Stream<String?> watchShopName() => _col('settings')
      .doc('shop')
      .snapshots()
      .map((s) {
        final name = s.data()?['shopName'];
        return name is String && name.trim().isNotEmpty ? name.trim() : null;
      });

  @override
  Future<void> saveShopName(String name) => _col('settings').doc('shop').set({
    'shopName': name,
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));

  @override
  Stream<List<Branch>> watchBranches() =>
      _col('branches')
          .snapshots()
          .map((s) => s.docs.map((d) => _branch(d.id, d.data())).toList());

  @override
  Stream<List<Service>> watchServices() =>
      _col('services')
          .snapshots()
          .map((s) => s.docs.map((d) => _service(d.id, d.data())).toList());

  @override
  Stream<List<Order>> watchOrders(AppUser user) {
    final Query<Map<String, dynamic>> q = switch (user.role) {
      Role.owner => _col('orders'),
      Role.employee || Role.manager => _col('orders').where(
        'branchId',
        isEqualTo: user.branchId ?? '',
      ),
      Role.customer => _col('orders').where('customerId', isEqualTo: user.id),
    };
    return q.snapshots().map(
      (s) => s.docs.map((d) => _order(d.id, d.data())).toList(),
    );
  }

  @override
  Stream<List<AppNotification>> watchNotifications(AppUser user) {
    List<AppNotification> parse(QuerySnapshot<Map<String, dynamic>> s) =>
        s.docs.map((d) => _notification(d.id, d.data())).toList();

    final mine = _col('notifications')
        .where('userId', isEqualTo: user.id)
        .snapshots();
    if (user.role != Role.owner) return mine.map(parse);

    final shared = _col('notifications')
        .where('userId', isEqualTo: 'owners')
        .snapshots();
    late StreamController<List<AppNotification>> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subA;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subB;
    var listA = <AppNotification>[];
    var listB = <AppNotification>[];
    controller = StreamController<List<AppNotification>>(
      onListen: () {
        subA = mine.listen((s) {
          listA = parse(s);
          controller.add([...listA, ...listB]);
        }, onError: controller.addError);
        subB = shared.listen((s) {
          listB = parse(s);
          controller.add([...listA, ...listB]);
        }, onError: controller.addError);
      },
      onCancel: () {
        subA?.cancel();
        subB?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Stream<List<ExpansionRequest>> watchExpansionRequests() =>
      _col('expansionRequests')
          .snapshots()
          .map((s) => s.docs.map((d) => _request(d.data())).toList());

  @override
  Stream<List<DetergentItem>> watchDetergents() =>
      _col('inventory')
          .snapshots()
          .map((s) => s.docs.map((d) => _detergent(d.id, d.data())).toList());

  @override
  Stream<List<AppUser>> watchEmployees() => _col('users')
      .where('role', whereIn: ['employee', 'manager'])
      .snapshots()
      .map((s) => s.docs.map((d) => _user(d.id, d.data())).toList());

  @override
  Stream<List<AttendanceRecord>> watchAttendance(AppUser user) {
    final Query<Map<String, dynamic>> q = switch (user.role) {
      Role.owner => _col('attendance'),
      Role.manager => _col(
        'attendance',
      ).where('branchId', isEqualTo: user.branchId ?? ''),
      _ => _col('attendance').where('employeeId', isEqualTo: user.id),
    };
    return q.snapshots().map(
      (s) => s.docs.map((d) => _attendance(d.id, d.data())).toList(),
    );
  }

  // ----------------------------------------------------------------- writes

  @override
  Future<void> seedIfEmpty(
    List<Branch> branches,
    List<Service> services,
  ) async {
    final existingServices = await _col('services').limit(1).get();
    if (existingServices.docs.isNotEmpty) return;
    final batch = _db.batch();
    for (final s in services) {
      batch.set(_col('services').doc(s.id), _serviceMap(s));
    }
    await batch.commit();
  }

  @override
  Future<void> seedDetergentsIfEmpty(List<DetergentItem> items) async {}

  @override
  Future<void> createOrder(Order order) =>
      _col('orders').doc(order.id).set(_orderMap(order));

  @override
  Future<void> saveOrderStatus(Order order) => _col('orders')
      .doc(order.id)
      .update({
        'status': order.status.name,
        'accepted': order.accepted,
        'history': _historyMap(order),
      });

  @override
  Future<void> saveRiderLocation(Order order) => _col('orders').doc(order.id).update({
    'riderLat': order.riderLat,
    'riderLng': order.riderLng,
    'riderUpdatedAt': order.riderUpdatedAt == null
        ? null
        : Timestamp.fromDate(order.riderUpdatedAt!),
  });

  @override
  Future<void> saveOrderLines(Order order) =>
      _col('orders')
          .doc(order.id)
          .update({'lines': _linesMap(order), 'total': order.total});

  @override
  Future<void> saveFeedback(Order order) =>
      _col('orders')
          .doc(order.id)
          .update({'rating': order.rating, 'feedback': order.feedback});

  @override
  Future<void> saveService(Service service) =>
      _col('services')
          .doc(service.id)
          .set(_serviceMap(service), SetOptions(merge: true));

  @override
  Future<void> saveBranch(Branch branch) =>
      _col('branches')
          .doc(branch.id)
          .set(_branchMap(branch), SetOptions(merge: true));

  @override
  Future<void> saveDetergent(DetergentItem item) =>
      _col('inventory')
          .doc(item.id)
          .set(_detergentMap(item), SetOptions(merge: true));

  @override
  Future<void> deleteDetergent(String id) => _col('inventory').doc(id).delete();

  @override
  Future<void> saveEmployee(AppUser employee) =>
      _col('users').doc(employee.id).update({
        'branchId': employee.branchId,
        'active': employee.active,
      });

  @override
  Future<void> saveAttendance(AttendanceRecord record) =>
      _col('attendance')
          .doc(record.id)
          .set(_attendanceMap(record), SetOptions(merge: true));

  @override
  Future<void> addNotification(AppNotification n) => _col('notifications').add({
    'userId': n.userId,
    'title': n.title,
    'time': Timestamp.fromDate(n.time),
    'read': false,
  });

  @override
  Future<void> markNotificationsRead(List<AppNotification> items) async {
    final batch = _db.batch();
    var count = 0;
    for (final n in items) {
      final id = n.id;
      if (id == null) continue;
      batch.update(_col('notifications').doc(id), {'read': true});
      count++;
    }
    if (count > 0) await batch.commit();
  }

  @override
  Future<void> addExpansionRequest(ExpansionRequest r) =>
      _col('expansionRequests').add({
        'type': r.type,
        'note': r.note,
        'time': Timestamp.fromDate(r.time),
        'status': r.status,
      });
}