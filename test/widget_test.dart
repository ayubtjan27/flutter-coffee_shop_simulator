import 'package:coffee_shop_simulator/main.dart';
import 'package:coffee_shop_simulator/models/biodata_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

BiodataModel _sampleBiodata({bool isOpen = true}) {
  return BiodataModel(
    id: 1,
    playerCode: 'P001',
    displayName: 'Ayu',
    businessName: 'Kopi Pagi',
    categoryCode: 'coffee_shop',
    categoryName: 'Coffee Shop Simulator',
    level: 2,
    exp: 10,
    cash: 150000,
    reputation: 75,
    isOpen: isOpen,
    businessLevel: 1,
    playerLevel: 2,
    balance: 150000,
    cupsSold: 3,
    dayCount: 1,
    stamina: 90,
    maxStamina: 100,
  );
}

void main() {
  testWidgets('Coffee shop game presents the order bubble and utility HUD', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: CoffeeShopGameScreen(initialBiodata: _sampleBiodata())),
    );
    await tester.pump();

    expect(find.text('Kopi Pagi'), findsOneWidget);
    expect(find.text('Terima pesanan'), findsOneWidget);
    expect(find.text('09:45'), findsOneWidget);
    expect(find.text('Mart'), findsOneWidget);
    expect(find.text('Stok'), findsOneWidget);
    expect(find.text('Skills'), findsOneWidget);
    expect(find.byTooltip('Menu dan pengaturan'), findsOneWidget);

    await tester.tap(find.text('Terima pesanan'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('ESPRESSO & SIGNATURE'), findsOneWidget);
    expect(find.text('NON-COFFEE & FAVORIT'), findsOneWidget);

    await tester.tap(find.text('Caramel Caffè'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Detail Kopi'), findsOneWidget);
    expect(find.textContaining('CATATAN'), findsNothing);
  });
}
