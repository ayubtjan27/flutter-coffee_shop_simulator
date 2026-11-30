import 'package:coffee_shop_simulator/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoffeeShopApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CoffeeShopApp());
    expect(find.text('Coffee Shop Simulator'), findsOneWidget);
  });
}
