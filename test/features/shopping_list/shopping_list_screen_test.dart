import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_planner/features/shopping_list/domain/shopping_item.dart';
import 'package:meal_planner/features/shopping_list/presentation/shopping_list_providers.dart';
import 'package:meal_planner/features/shopping_list/presentation/shopping_list_screen.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

void main() {
  late InMemoryShoppingListRepository repository;

  setUp(() {
    repository = InMemoryShoppingListRepository();
  });

  Future<void> pumpList(WidgetTester tester, {Size size = phoneSize}) async {
    await pumpScreen(
      tester,
      const ShoppingListScreen(),
      size: size,
      overrides: [shoppingListRepositoryProvider.overrideWithValue(repository)],
    );
    await tester.pump();
  }

  Future<void> submitNewItem(
    WidgetTester tester, {
    required String name,
    String amount = '',
    String unit = '',
  }) async {
    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), name);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      amount,
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Unit'), unit);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
  }

  CheckboxListTile tileOf(WidgetTester tester, String name) {
    return tester.widget<CheckboxListTile>(
      find.widgetWithText(CheckboxListTile, name),
    );
  }

  testWidgets('explains how to fill an empty list', (tester) async {
    await pumpList(tester);

    expect(find.textContaining('Your shopping list is empty'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNothing);
  });

  testWidgets('shows the stored items with their quantities', (tester) async {
    await repository.addItems(const [
      ShoppingItemDraft(name: 'Rice', amount: 480, unit: 'g'),
      ShoppingItemDraft(name: 'Bananas', amount: 3),
      ShoppingItemDraft(name: 'Salt'),
    ]);

    await pumpList(tester);

    expect(find.text('Rice'), findsOneWidget);
    expect(find.text('480 g'), findsOneWidget);
    expect(find.text('Bananas'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(tileOf(tester, 'Salt').subtitle, isNull);
  });

  testWidgets('an item can be added with a quantity', (tester) async {
    await pumpList(tester);

    await submitNewItem(tester, name: ' Milk ', amount: '1,5', unit: 'l');

    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('1.5 l'), findsOneWidget);
    expect(find.textContaining('Your shopping list is empty'), findsNothing);
    expect(repository.items.single.name, 'Milk');
    expect(repository.items.single.amount, 1.5);
  });

  testWidgets('an item needs a name, and an amount must be a number', (
    tester,
  ) async {
    await pumpList(tester);

    await submitNewItem(tester, name: '', amount: 'a few');

    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.text('Not a number'), findsOneWidget);
    expect(repository.items, isEmpty);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a name'), findsNothing);
    expect(repository.items, isEmpty);
  });

  testWidgets('an item can be checked off and unchecked', (tester) async {
    await repository.addItems(const [
      ShoppingItemDraft(name: 'Rice'),
      ShoppingItemDraft(name: 'Milk'),
    ]);
    await pumpList(tester);

    await tester.tap(find.text('Milk'));
    await tester.pump();
    await tester.pump();

    expect(tileOf(tester, 'Milk').value, isTrue);
    expect(tileOf(tester, 'Rice').value, isFalse);
    expect(repository.items.map((item) => item.isPurchased), [false, true]);

    await tester.tap(find.text('Milk'));
    await tester.pump();
    await tester.pump();

    expect(tileOf(tester, 'Milk').value, isFalse);
    expect(repository.items.map((item) => item.isPurchased), [false, false]);
  });

  testWidgets('an item can be removed', (tester) async {
    await repository.addItems(const [
      ShoppingItemDraft(name: 'Rice'),
      ShoppingItemDraft(name: 'Milk'),
    ]);
    await pumpList(tester);

    await tester.tap(find.byTooltip('Remove Rice'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Rice'), findsNothing);
    expect(find.text('Milk'), findsOneWidget);
    expect(repository.items.map((item) => item.name), ['Milk']);
  });

  testWidgets('fits a small phone without overflowing', (tester) async {
    await repository.addItems(const [
      ShoppingItemDraft(
        name: 'Extra virgin olive oil from the farmers market',
        amount: 250,
        unit: 'ml',
      ),
    ]);

    await pumpList(tester, size: smallPhoneSize);
    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
