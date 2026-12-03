import 'package:coffee_shop_simulator/main.dart';
import 'package:coffee_shop_simulator/game/shop_simulation_controller.dart';
import 'package:coffee_shop_simulator/models/biodata_model.dart';
import 'package:coffee_shop_simulator/widgets/hud/game_hud_overlay.dart';
import 'package:coffee_shop_simulator/widgets/side_jobs/side_jobs_dialog.dart';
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

  testWidgets('mobile payment and floating utility controls stay accessible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(804, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profile = _sampleBiodata();
    final controller = ShopSimulationController(biodata: profile);
    addTearDown(controller.dispose);
    final order = controller.order!;
    controller.acceptCustomer();
    controller.selectMenuItem(order.drink);
    controller.setCustomization(order.customization);
    controller.setAddOn(order.requestedProduct);
    expect(controller.printInvoice(), isTrue);
    controller.selectPayment(order.paymentMethod);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameHudOverlay(
            controller: controller,
            biodata: profile,
            syncStatus: '',
            onToggleOpen: () {},
            onBackPressed: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Konfirmasi'), findsOneWidget);
    final layoutError = tester.takeException();
    expect(layoutError, isNull);
    await tester.tap(find.byTooltip('Sembunyikan menu'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.text('Mart'), findsNothing);
    expect(find.byTooltip('Tampilkan menu'), findsOneWidget);
    await tester.tap(find.byTooltip('Tampilkan menu'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.text('Mart'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi'));
    await tester.pump();
    expect(controller.phase, ShopPhase.paid);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone map switches between interior and the ruko street', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(915, 412);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: CoffeeShopGameScreen(initialBiodata: _sampleBiodata())),
    );

    await tester.tap(find.text('HP'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Peta'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Peta lingkungan'), findsOneWidget);
    expect(find.text('Jalan ke luar ruko'), findsOneWidget);

    await tester.tap(find.text('Jalan ke luar ruko'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Masuk coffee shop'), findsOneWidget);
    expect(find.textContaining('Ruko lain akan dibuka'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final size in [const Size(804, 360), const Size(640, 360)]) {
      tester.view.physicalSize = size;
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
      expect(find.text('Masuk coffee shop'), findsOneWidget);
    }

    await tester.tap(find.text('Masuk coffee shop'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Jalan ke luar ruko'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('movement joystick and camera gesture respond while preparing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(804, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ShopSimulationController(biodata: _sampleBiodata());
    addTearDown(controller.dispose);
    final order = controller.order!;
    controller.acceptCustomer();
    controller.selectMenuItem(order.drink);
    controller.setCustomization(order.customization);
    controller.setAddOn(order.requestedProduct);
    expect(controller.printInvoice(), isTrue);
    controller.selectPayment(order.paymentMethod);
    expect(controller.confirmPayment(), isTrue);
    expect(controller.startPreparing(), isTrue);

    var moved = false;
    var cameraMoved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameHudOverlay(
            controller: controller,
            biodata: controller.biodata,
            syncStatus: '',
            onToggleOpen: () {},
            onBackPressed: () {},
            onMovementChanged: (input) => moved |= input.dx > 0,
            onCameraLook: (delta) => cameraMoved |= delta.distance > 0,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.drag(
      find.byKey(const ValueKey('movement-joystick')),
      const Offset(20, 0),
    );
    await tester.pump();
    expect(moved, isTrue);

    await tester.drag(
      find.text('GESER UNTUK MENGATUR SUDUT KAMERA'),
      const Offset(18, 8),
    );
    await tester.pump();
    expect(cameraMoved, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tree side job grants fruit after holding the chop control', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ShopSimulationController(biodata: _sampleBiodata());
    addTearDown(controller.dispose);
    controller.moveToLocation(ShopLocation.street);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SideJobsDialog(controller: controller)),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Panen buah'));
    await tester.pump();

    final chopControl = find.text('TAHAN UNTUK MENEBANG');
    await tester.ensureVisible(chopControl);
    await tester.pump();
    final gesture = await tester.startGesture(tester.getCenter(chopControl));
    await tester.pump(const Duration(seconds: 4));
    await gesture.up();
    await tester.pump();

    expect(controller.sideJobInventory['Buah'], greaterThan(0));
    expect(find.textContaining('buah jatuh'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
