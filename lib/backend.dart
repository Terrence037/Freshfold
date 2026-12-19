import 'models.dart';

/// Everything the app needs from a server. [AppState] talks only to this
/// interface, so the same logic runs against Firebase, a test fake, or
/// (when no backend is given) the built-in offline test data.
abstract class Backend {
  Stream<AppUser?> sessionChanges();

  Future<String?> signIn(String email, String password);
  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  });
  Future<void> signOut();

  Stream<List<Branch>> watchBranches();
  Stream<List<Service>> watchServices();

  Stream<List<Order>> watchOrders(AppUser user);
  Stream<List<AppNotification>> watchNotifications(AppUser user);
  Stream<List<ExpansionRequest>> watchExpansionRequests();

  Future<void> seedIfEmpty(List<Branch> branches, List<Service> services);

  Future<void> createOrder(Order order);
  Future<void> saveOrderStatus(Order order);
  Future<void> saveOrderLines(Order order);
  Future<void> saveFeedback(Order order);
  Future<void> saveService(Service service);
  Future<void> saveBranch(Branch branch);
  Future<void> addNotification(AppNotification notification);
  Future<void> markNotificationsRead(List<AppNotification> items);
  Future<void> addExpansionRequest(ExpansionRequest request);
}

/// Optional server interface for owner detergent inventory sync.
abstract class InventoryBackend {
  Stream<List<DetergentItem>> watchDetergents();
  Future<void> seedDetergentsIfEmpty(List<DetergentItem> items);
  Future<void> saveDetergent(DetergentItem item);
  Future<void> deleteDetergent(String id);
}

/// Optional server interface for Google Sign-In.
abstract class GoogleAuthBackend {
  Future<String?> signInWithGoogle();
}

/// Optional server interface for dynamic shop settings stored in Firestore.
abstract class ShopSettingsBackend {
  Stream<String?> watchShopName();
  Future<void> saveShopName(String name);
}

/// Optional server interface for branch employees & attendance tracking.
abstract class StaffBackend {
  Stream<List<AppUser>> watchEmployees();
  Stream<List<AttendanceRecord>> watchAttendance(AppUser user);
  Future<String?> registerEmployee({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String branchId,
    Role role = Role.employee,
  });
  Future<void> saveEmployee(AppUser employee);
  Future<void> saveAttendance(AttendanceRecord record);
}

/// Optional server interface for the rider's shared position on an order.
abstract class RiderBackend {
  Future<void> saveRiderLocation(Order order);
}