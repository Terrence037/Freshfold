// Data models and small formatting helpers for FreshFold.

enum Role { customer, owner }

enum PriceUnit { kg, item }

/// The six stages of a laundry order, in the only order they can happen.
enum OrderStatus {
  placed('Order placed'),
  pickedUp('Picked up'),
  washing('Washing'),
  ready('Ready'),
  outForDelivery('Out for delivery'),
  completed('Completed');

  const OrderStatus(this.label);
  final String label;

  OrderStatus? get next => index + 1 < OrderStatus.values.length
      ? OrderStatus.values[index + 1]
      : null;
}

double round2(double v) => (v * 100).roundToDouble() / 100;

String money(double v) => '\$${v.toStringAsFixed(2)}';

String unitText(PriceUnit u) => u == PriceUnit.kg ? 'kg' : 'item';

String qtyLabel(double q, PriceUnit u) {
  final n = q == q.roundToDouble()
      ? q.toStringAsFixed(0)
      : q.toStringAsFixed(1);
  if (u == PriceUnit.kg) return '$n kg';
  return q == 1 ? '$n item' : '$n items';
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

String timeLabel(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

class AppUser {
  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String password;
  final Role role;
}

class Branch {
  Branch({
    required this.id,
    required this.shopName,
    required this.name,
    required this.address,
    required this.hours,
    this.active = true,
  });

  final String id;
  String shopName;
  final String name;
  final String address;
  String hours;
  bool active;
}

class Service {
  Service({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.unit,
    this.available = true,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  double price;
  final PriceUnit unit;
  bool available;
  String? imageUrl;
}

class DetergentItem {
  DetergentItem({
    required this.id,
    required this.name,
    required this.category,
    required this.stock,
    required this.minStock,
    required this.unit,
    required this.branchId,
    required this.updatedAt,
    this.brand = '',
    this.note = '',
  });

  final String id;
  String name;
  String brand;
  String category;
  double stock;
  double minStock;
  String unit;
  String branchId; // 'all' or a Branch.id
  String note;
  DateTime updatedAt;

  bool get isOutOfStock => stock <= 0;
  bool get isLowStock => stock > 0 && stock <= minStock;
  bool get needsAttention => isOutOfStock || isLowStock;

  double get fillRatio {
    final cap = minStock <= 0 ? 10.0 : minStock * 2;
    return (stock / cap).clamp(0.0, 1.0);
  }

  DetergentItem copyWith({
    String? id,
    String? name,
    String? brand,
    String? category,
    double? stock,
    double? minStock,
    String? unit,
    String? branchId,
    String? note,
    DateTime? updatedAt,
  }) {
    return DetergentItem(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      unit: unit ?? this.unit,
      branchId: branchId ?? this.branchId,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class OrderLine {
  OrderLine({
    required this.serviceId,
    required this.name,
    required this.price,
    required this.unit,
    required this.qty,
  });

  final String serviceId;
  final String name;
  final double price;
  final PriceUnit unit;
  double qty;

  double get amount => round2(price * qty);
}

class StatusEntry {
  StatusEntry(this.status, this.time);
  final OrderStatus status;
  final DateTime time;
}

class Order {
  Order({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.branchId,
    required this.lines,
    required this.deliveryFee,
    required this.address,
    required this.pickupDate,
    required this.slot,
    required this.payment,
    required this.createdAt,
    this.note = '',
    this.paid = false,
  }) : history = [StatusEntry(OrderStatus.placed, createdAt)];

  final String id;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String branchId;
  final List<OrderLine> lines;
  final double deliveryFee;
  final String address;
  final DateTime pickupDate;
  final String slot;
  final String payment;
  final DateTime createdAt;
  final String note;
  final bool paid;
  final List<StatusEntry> history;

  OrderStatus status = OrderStatus.placed;
  bool accepted = false;
  int? rating;
  String? feedback;

  double get subtotal => round2(lines.fold(0.0, (s, l) => s + l.amount));
  double get total => round2(subtotal + deliveryFee);
  bool get isActive => status != OrderStatus.completed;
  String get summary =>
      lines.map((l) => '${l.name} (${qtyLabel(l.qty, l.unit)})').join(', ');
}

/// Pickup details collected on step 1 of the booking.
class PickupDraft {
  PickupDraft({
    required this.address,
    required this.date,
    required this.slot,
    required this.note,
  });

  final String address;
  final DateTime date;
  final String slot;
  final String note;
}

class AppNotification {
  AppNotification({
    this.id,
    required this.userId,
    required this.title,
    required this.time,
    this.read = false,
  });

  final String? id;
  final String userId;
  final String title;
  final DateTime time;
  bool read;
}

class ExpansionRequest {
  ExpansionRequest({
    required this.type,
    required this.note,
    required this.time,
  });
  final String type;
  final String note;
  final DateTime time;
  final String status = 'Pending developer activation';
}

class OwnerStats {
  OwnerStats({
    required this.newOrders,
    required this.inProgress,
    required this.ready,
    required this.income,
    required this.orderCount,
  });

  final int newOrders;
  final int inProgress;
  final int ready;
  final double income;
  final int orderCount;
}

class DaySales {
  DaySales(this.date, this.orders, this.sales);
  final DateTime date;
  final int orders;
  final double sales;
}

class ServiceShare {
  ServiceShare(this.name, this.percent);
  final String name;
  final int percent;
}