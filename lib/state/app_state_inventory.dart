part of '../app_state.dart';

mixin _AppStateInventory on _AppStateBase {
  List<DetergentItem> get detergents =>
      List.unmodifiable(_detergents.toList()..sort((a, b) => a.name.compareTo(b.name)));

  List<DetergentItem> detergentsForBranch(String? branchId) {
    final list = _detergents.where(
      (d) => branchId == null || d.branchId == 'all' || d.branchId == branchId,
    ).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  List<DetergentItem> lowStockDetergents({String? branchId}) =>
      detergentsForBranch(branchId).where((d) => d.needsAttention).toList();

  Future<String?> addDetergent({
    required String name,
    required String brand,
    required String category,
    required double stock,
    required double minStock,
    required String unit,
    required String branchId,
    String note = '',
  }) async {
    if (!isOwner) return 'Only the owner can manage inventory.';
    if (name.trim().isEmpty) return 'Enter a detergent name.';
    if (stock < 0) return 'Stock cannot be negative.';
    if (minStock < 0) return 'Alert threshold cannot be negative.';
    final item = DetergentItem(
      id: _newId('d'),
      name: name.trim(),
      brand: brand.trim(),
      category: category,
      stock: round2(stock),
      minStock: round2(minStock),
      unit: unit.trim().isEmpty ? 'L' : unit.trim(),
      branchId: branchId,
      note: note.trim(),
      updatedAt: now,
    );
    if (_backend is InventoryBackend) {
      final inv = _backend as InventoryBackend;
      if (!await _remote((_) => inv.saveDetergent(item))) {
        return 'The detergent item could not be saved.';
      }
    }
    if (!_detergents.any((x) => x.id == item.id)) _detergents.add(item);
    notifyListeners();
    return null;
  }

  Future<String?> updateDetergent(DetergentItem updated) async {
    if (!isOwner) return 'Only the owner can manage inventory.';
    if (updated.name.trim().isEmpty) return 'Enter a detergent name.';
    if (updated.stock < 0 || updated.minStock < 0) {
      return 'Stock values cannot be negative.';
    }
    final clean = updated.copyWith(
      name: updated.name.trim(),
      brand: updated.brand.trim(),
      note: updated.note.trim(),
      stock: round2(updated.stock),
      minStock: round2(updated.minStock),
      updatedAt: now,
    );
    final idx = _detergents.indexWhere((x) => x.id == clean.id);
    final wasHealthy = idx >= 0 && !_detergents[idx].needsAttention;
    if (idx >= 0) _detergents[idx] = clean;
    notifyListeners();

    if (_backend is InventoryBackend) {
      final inv = _backend as InventoryBackend;
      if (!await _remote((_) => inv.saveDetergent(clean))) {
        return 'The detergent item could not be updated.';
      }
    }
    if (wasHealthy && clean.needsAttention) {
      await _notifyOwners(
        clean.isOutOfStock ? 'Out of stock: ${clean.name}' : 'Low stock: ${clean.name}',
        'Remaining: ${clean.stock.toStringAsFixed(1)} ${clean.unit}',
      );
    }
    return null;
  }

  Future<bool> adjustDetergentStock(DetergentItem item, double delta) async {
    if (!isOwner) return false;
    final nextStock = round2((item.stock + delta).clamp(0.0, 99999.0));
    final err = await updateDetergent(item.copyWith(stock: nextStock));
    return err == null;
  }

  Future<bool> deleteDetergent(String id) async {
    if (!isOwner) return false;
    _detergents.removeWhere((x) => x.id == id);
    notifyListeners();
    if (_backend is InventoryBackend) {
      final inv = _backend as InventoryBackend;
      return _remote((_) => inv.deleteDetergent(id));
    }
    return true;
  }
}