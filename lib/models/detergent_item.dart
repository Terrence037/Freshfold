import 'package:cloud_firestore/cloud_firestore.dart';

class DetergentItem {
  final String id;
  final String name;
  final String category; // e.g., Liquid Detergent, Fabric Softener, Bleach, Pods
  final double stock;
  final double minThreshold;
  final String unit; // e.g., L, kg, packs
  final String branchName;
  final DateTime updatedAt;

  const DetergentItem({
    required this.id,
    required this.name,
    required this.category,
    required this.stock,
    required this.minThreshold,
    required this.unit,
    required this.branchName,
    required this.updatedAt,
  });

  bool get isOutOfStock => stock <= 0;
  bool get isLowStock => stock > 0 && stock <= minThreshold;

  DetergentItem copyWith({
    String? id,
    String? name,
    String? category,
    double? stock,
    double? minThreshold,
    String? unit,
    String? branchName,
    DateTime? updatedAt,
  }) {
    return DetergentItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      stock: stock ?? this.stock,
      minThreshold: minThreshold ?? this.minThreshold,
      unit: unit ?? this.unit,
      branchName: branchName ?? this.branchName,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'stock': stock,
        'minThreshold': minThreshold,
        'unit': unit,
        'branchName': branchName,
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory DetergentItem.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['updatedAt'];
    return DetergentItem(
      id: id,
      name: (map['name'] ?? '') as String,
      category: (map['category'] ?? 'Liquid Detergent') as String,
      stock: ((map['stock'] ?? 0) as num).toDouble(),
      minThreshold: ((map['minThreshold'] ?? 5) as num).toDouble(),
      unit: (map['unit'] ?? 'L') as String,
      branchName: (map['branchName'] ?? 'Main Branch') as String,
      updatedAt: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
    );
  }
}