import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:freshfold/app_state.dart';
import 'package:freshfold/screens/detergent_inventory_screen.dart';
import 'package:freshfold/theme.dart';
import 'package:freshfold/widgets/clickable_kpi_card.dart';
import 'package:provider/provider.dart';

void main() {
  group('Detergent inventory in AppState', () {
    test('owner can add, adjust, trigger low-stock alert, and remove item', () async {
      final state = AppState(clock: () => DateTime(2026, 5, 1, 10));
      final loginErr = await state.login('owner@sparkle.com', 'owner123');
      expect(loginErr, isNull);
      expect(state.detergents.length, 4);
      expect(state.lowStockDetergents().length, 2);

      final addErr = await state.addDetergent(
        name: 'Pine Sanitizer',
        brand: 'Sparkle',
        category: 'Sanitizer',
        stock: 10,
        minStock: 3,
        unit: 'L',
        branchId: 'b1',
      );
      expect(addErr, isNull);

      var item = state.detergents.firstWhere((d) => d.name == 'Pine Sanitizer');
      expect(item.isLowStock, isFalse);

      // Crossing below minStock notifies the owner.
      final adjusted = await state.adjustDetergentStock(item, -8);
      expect(adjusted, isTrue);
      item = state.detergents.firstWhere((d) => d.id == item.id);
      expect(item.stock, 2);
      expect(item.isLowStock, isTrue);
      expect(
        state.myNotifications.any((n) => n.title.contains('Low stock: Pine Sanitizer')),
        isTrue,
      );

      // Stock clamps at 0 when reduced further.
      await state.adjustDetergentStock(item, -10);
      item = state.detergents.firstWhere((d) => d.id == item.id);
      expect(item.stock, 0);
      expect(item.isOutOfStock, isTrue);

      final deleted = await state.deleteDetergent(item.id);
      expect(deleted, isTrue);
      expect(state.detergents.any((d) => d.id == item.id), isFalse);
    });
  });

  group('ClickableKpiCard widget', () {
    testWidgets('fires onTap when pressed', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: ClickableKpiCard(
              title: 'New orders',
              value: '5',
              subtitle: 'Review & accept',
              icon: Icons.fiber_new_outlined,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('New orders'));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });

  group('DetergentInventoryScreen widget', () {
    testWidgets('filters low stock and increments stock on tap', (tester) async {
      final state = AppState(clock: () => DateTime(2026, 5, 1, 10));
      await state.login('owner@sparkle.com', 'owner123');

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: buildTheme(),
            home: const DetergentInventoryScreen(),
          ),
        ),
      );

      expect(find.text('FreshFold Ultra Liquid'), findsOneWidget);
      expect(find.text('Hypoallergenic Baby Wash'), findsOneWidget);

      await tester.tap(find.text('Low / Out (2)'));
      await tester.pumpAndSettle();

      expect(find.text('FreshFold Ultra Liquid'), findsNothing);
      expect(find.text('OxiWhite Stain Remover'), findsOneWidget);
      expect(find.text('Spring Breeze Softener'), findsOneWidget);

      await tester.tap(find.text('All (4)'));
      await tester.pumpAndSettle();

      // FreshFold Ultra Liquid is alphabetically first (18.0 L -> 19.0 L).
      await tester.tap(find.byTooltip('Restock 1 L').first);
      await tester.pumpAndSettle();
      expect(find.text('19.0 L'), findsOneWidget);
    });
  });
}