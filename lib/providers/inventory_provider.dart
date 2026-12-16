import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../config.dart';
import '../models/detergent_item.dart';

class InventoryProvider extends ChangeNotifier {
  final FirebaseFirestore? _db;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  List<DetergentItem> _items = [];
  bool _loading = false;
  String? _error;

  InventoryProvider({FirebaseFirestore? firestore})
      : _db = useFirebase ? (firestore ?? FirebaseFirestore.instance) : null {
    if (!useFirebase) {
      _items = [
        DetergentItem(
          id: 'det-1',
          name: 'FreshFold Ultra Liquid',
          category: 'Liquid Detergent',
          stock: 24,
          minThreshold: 8,
          unit: 'L',
          branchName: 'Main Branch',
          updatedAt: DateTime.now(),
        ),
        DetergentItem(
          id: 'det-2',
          name: 'Spring Breeze Softener',
          category: 'Fabric Softener',
          stock: 4,
          minThreshold: 6,
          unit: 'L',
          branchName: 'Main Branch',
          updatedAt: DateTime.now(),
        ),
      ];
    }
  }

  List<DetergentItem> get items => List.unmodifiable(_items);
  bool get isLoading => _loading;
  String? get error => _error;
  int get lowStockCount => _items.where((e) => e.isLowStock || e.isOutOfStock).length;

  void startListening() {
    if (!useFirebase || _db == null || _sub != null) return;
    _loading = true;
    notifyListeners();

    _sub = _db
        .collection('inventory')
        .orderBy('name')
        .snapshots()
        .listen((snap) {
      _items = snap.docs
          .map((d) => DetergentItem.fromMap(d.id, d.data()))
          .toList();
      _loading = false;
      _error = null;
      notifyListeners();
    }, onError: (e) {
      debugPrint('FreshFold write error / inventory listen: $e');
      _loading = false;
      _error = 'Unable to load detergent inventory.';
      notifyListeners();
    });
  }

  Future<void> addItem(DetergentItem item) async {
    if (!useFirebase || _db == null) {
      _items = [..._items, item.copyWith(id: 'det-${DateTime.now().millisecondsSinceEpoch}')];
      notifyListeners();
      return;
    }
    await _db.collection('inventory').add(item.toMap());
  }

  Future<void> updateItem(DetergentItem item) async {
    if (!useFirebase || _db == null) {
      _items = _items.map((e) => e.id == item.id ? item : e).toList();
      notifyListeners();
      return;
    }
    await _db.collection('inventory').doc(item.id).update(item.toMap());
  }

  Future<void> adjustStock(DetergentItem item, double delta) async {
    final nextStock = (item.stock + delta).clamp(0.0, 99999.0);
    await updateItem(item.copyWith(stock: nextStock, updatedAt: DateTime.now()));
  }

  Future<void> deleteItem(String id) async {
    if (!useFirebase || _db == null) {
      _items = _items.where((e) => e.id != id).toList();
      notifyListeners();
      return;
    }
    await _db.collection('inventory').doc(id).delete();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}