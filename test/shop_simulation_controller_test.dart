import 'dart:math';

import 'package:coffee_shop_simulator/game/shop_simulation_controller.dart';
import 'package:coffee_shop_simulator/models/biodata_model.dart';
import 'package:coffee_shop_simulator/models/menu_item_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

BiodataModel _profile() => BiodataModel(
  id: 1,
  playerCode: 'P001',
  displayName: 'Ayu',
  businessName: 'Kopi Pagi',
  categoryCode: 'coffee_shop',
  categoryName: 'Coffee Shop Simulator',
  level: 1,
  exp: 0,
  cash: 100000,
  reputation: 60,
  isOpen: true,
  businessLevel: 1,
  playerLevel: 1,
  balance: 100000,
  cupsSold: 0,
  dayCount: 1,
  stamina: 100,
  maxStamina: 100,
);

void _confirmExpectedMenu(
  ShopSimulationController controller, {
  bool startPreparing = true,
}) {
  final order = controller.order!;
  controller.acceptCustomer();
  controller.selectMenuItem(order.drink);
  controller.setCustomization(order.customization);
  controller.setAddOn(order.requestedProduct);
  expect(controller.printInvoice(), isTrue);
  controller.selectPayment(order.paymentMethod);
  expect(controller.confirmPayment(), isTrue);
  expect(controller.phase, ShopPhase.paid);
  if (startPreparing) expect(controller.startPreparing(), isTrue);
}

void _completeRecipe(ShopSimulationController controller) {
  final order = controller.order!;
  while (controller.currentStep != null) {
    final step = controller.currentStep!;
    controller.selectStation(controller.stationForStep(step));
    final customization = order.customization;
    final succeeded = switch (step) {
      RecipeStep.espresso => controller.performStep(
        step,
        shots: customization.shots,
      ),
      RecipeStep.beans => controller.performStep(
        step,
        beans: customization.beans,
      ),
      RecipeStep.syrup => controller.performStep(
        step,
        syrup: customization.syrup,
        syrupPumps: customization.syrupPumps,
      ),
      RecipeStep.ice => controller.performStep(step, ice: customization.ice),
      RecipeStep.steam => controller.performStep(
        step,
        milk: customization.milk,
        milkTemperatureC: customization.milkTemperatureC,
      ),
      RecipeStep.sugar => controller.performStep(
        step,
        sugarPumps: customization.sugarPumps,
      ),
      RecipeStep.mixing => controller.performStep(step),
    };
    expect(succeeded, isTrue);
  }
}

void main() {
  test('game clock advances one hour per real-time minute', () {
    final controller = ShopSimulationController(
      biodata: _profile(),
      random: Random(9),
    );
    addTearDown(controller.dispose);
    final startMinute = controller.gameMinutes;

    for (var second = 0; second < 60; second++) {
      controller.advanceTime();
    }

    expect(controller.gameMinutes, startMinute + 60);
    expect(controller.formattedTime, '10:45');
    expect(controller.serviceMinutes, 1);
  });

  test('map navigation switches between the coffee shop and street', () {
    final controller = ShopSimulationController(
      biodata: _profile(),
      random: Random(9),
    );
    addTearDown(controller.dispose);

    expect(controller.location, ShopLocation.coffeeShop);
    controller.moveToLocation(ShopLocation.street);
    expect(controller.location, ShopLocation.street);
    expect(controller.feedback, contains('jalan depan'));

    controller.moveToLocation(ShopLocation.coffeeShop);
    expect(controller.location, ShopLocation.coffeeShop);
    expect(controller.feedback, contains('Kembali'));
  });

  test('side job rewards can be eaten or sold only after going outside', () {
    final controller = ShopSimulationController(
      biodata: _profile(),
      random: Random(9),
    );
    addTearDown(controller.dispose);

    expect(
      controller.claimSideJobReward(
        item: 'Buah',
        quantity: 2,
        experience: 4,
        staminaCost: 5,
      ),
      isFalse,
    );
    controller.moveToLocation(ShopLocation.street);
    expect(
      controller.claimSideJobReward(
        item: 'Buah',
        quantity: 2,
        experience: 4,
        staminaCost: 5,
      ),
      isTrue,
    );
    expect(controller.sideJobInventory['Buah'], 2);
    expect(controller.biodata.exp, 4);
    expect(controller.biodata.stamina, 95);

    expect(controller.consumeSideJobFruit(), isTrue);
    expect(controller.sideJobInventory['Buah'], 1);
    expect(controller.biodata.stamina, 100);
    expect(
      controller.sellSideJobItem(item: 'Buah', quantity: 1, unitPrice: 2000),
      isTrue,
    );
    expect(controller.sideJobInventory.containsKey('Buah'), isFalse);
    expect(controller.biodata.cash, 102000);
    expect(controller.biodata.balance, 102000);
  });

  test('invoice and payment require explicit menu and payment choices', () {
    final controller = ShopSimulationController(biodata: _profile());
    addTearDown(controller.dispose);
    final order = controller.order!;

    expect(controller.selectedDrink, isNull);
    expect(controller.selectedCustomization.shots, isNull);
    controller.acceptCustomer();
    controller.selectMenuItem(order.drink);
    expect(controller.printInvoice(), isFalse);

    controller.setCustomization(order.customization);
    controller.setAddOn(order.requestedProduct);
    expect(controller.estimatedTotal, greaterThan(0));
    expect(controller.printInvoice(), isTrue);
    expect(controller.selectedPayment, isNull);
    expect(controller.confirmPayment(), isFalse);
    expect(controller.biodata.balance, 100000);

    controller.selectPayment(order.paymentMethod);
    expect(controller.confirmPayment(), isTrue);
    expect(controller.invoicePrinted, isTrue);
    expect(controller.phase, ShopPhase.paid);
    expect(controller.startPreparing(), isTrue);
    expect(controller.phase, ShopPhase.preparing);
  });

  test('drink detail draft survives returning to the coffee menu', () {
    final controller = ShopSimulationController(
      biodata: _profile(),
      random: Random(9),
    );
    addTearDown(controller.dispose);
    final drink = controller.order!.drink;
    const draft = DrinkCustomization(
      shots: 2,
      beans: CoffeeBean.arabicaGayo,
      syrup: SyrupType.caramel,
      syrupPumps: 2,
      milk: MilkType.oat,
      milkTemperatureC: 65,
      ice: IceLevel.light,
      sugarPumps: 3,
    );

    controller.acceptCustomer();
    controller.selectMenuItem(drink);
    controller.setCustomization(draft);
    controller.backToMenu();
    expect(controller.selectedDrink, same(drink));

    controller.selectMenuItem(drink);
    expect(controller.selectedCustomization.sugarPumps, 3);
    expect(controller.selectedCustomization.syrupPumps, 2);
    expect(controller.selectedCustomization.milkTemperatureC, 65);

    controller.backToMenu();
    final otherDrink = Stage1Catalog.drinks.firstWhere(
      (item) => item.id != drink.id,
    );
    controller.selectMenuItem(otherDrink);
    expect(controller.selectedCustomization.sugarPumps, isNull);
    expect(controller.selectedCustomization.shots, isNull);
  });

  test('coffee order note lists sugar before ice', () {
    final drink = Stage1Catalog.drinks.firstWhere(
      (item) => item.usesIce && item.usesEspresso,
    );
    const customization = DrinkCustomization(
      shots: 1,
      beans: CoffeeBean.arabicaGayo,
      syrup: SyrupType.none,
      syrupPumps: 0,
      milk: MilkType.none,
      ice: IceLevel.light,
      sugarPumps: 1,
    );
    final description = customization.describeFor(drink);

    expect(description.indexOf('gula'), lessThan(description.indexOf('Es')));
  });

  test('paid tickets can be deferred and resumed without losing the order', () {
    final controller = ShopSimulationController(biodata: _profile());
    addTearDown(controller.dispose);
    final order = controller.order!;

    _confirmExpectedMenu(controller, startPreparing: false);
    final ticket = controller.paidTickets.single;
    expect(ticket.order, order);
    expect(controller.acceptNextCustomer(), isTrue);
    expect(controller.phase, ShopPhase.waiting);
    expect(controller.order, isNull);
    expect(controller.paidTickets, contains(ticket));

    expect(controller.startPaidTicket(ticket), isTrue);
    expect(controller.phase, ShopPhase.preparing);
    expect(controller.order, order);
    expect(controller.currentStep, order.recipeSteps.first);
  });

  test('recipe actions require moving the barista to the current station', () {
    ShopSimulationController? candidate;
    for (var seed = 0; seed < 100; seed++) {
      final next = ShopSimulationController(
        biodata: _profile(),
        random: Random(seed),
      );
      if (next.order!.drink.usesEspresso) {
        candidate = next;
        break;
      }
      next.dispose();
    }
    final controller = candidate!;
    addTearDown(controller.dispose);
    _confirmExpectedMenu(controller);

    final order = controller.order!;
    expect(controller.currentStep, RecipeStep.beans);
    controller.selectStation(CoffeeStation.espresso);
    expect(
      controller.performStep(
        RecipeStep.beans,
        beans: order.customization.beans,
      ),
      isFalse,
    );
    expect(controller.currentStep, RecipeStep.beans);
    expect(controller.mistakes, 0);

    controller.selectStation(CoffeeStation.beans);
    expect(
      controller.performStep(
        RecipeStep.beans,
        beans: order.customization.beans,
      ),
      isTrue,
    );
    expect(controller.activeStation, CoffeeStation.beans);
    expect(controller.currentStep, RecipeStep.espresso);
    controller.moveToAdjacentStation(1);
    expect(controller.activeStation, CoffeeStation.espresso);
  });

  test('correct order, recipe, and serving complete a three-star sale', () {
    BiodataModel? savedProfile;
    final controller = ShopSimulationController(
      biodata: _profile(),
      random: Random(4),
      onProgressChanged: (updated) => savedProfile = updated,
    );
    addTearDown(controller.dispose);

    _confirmExpectedMenu(controller);
    _completeRecipe(controller);

    controller.selectStation(CoffeeStation.finishing);
    expect(controller.selectServing(controller.order!.servingStyle), isTrue);
    expect(controller.phase, ShopPhase.ready);
    controller.callCustomer();
    controller.advancePickup();
    expect(controller.phase, ShopPhase.ready);
    controller.advancePickup();
    expect(controller.phase, ShopPhase.review);
    expect(controller.lastReview!.stars, 3);
    expect(controller.biodata.cupsSold, 1);
    expect(controller.biodata.balance, greaterThan(100000));
    expect(savedProfile?.cupsSold, 1);
  });

  test(
    'wrong espresso shot and serving are reported and require correction',
    () {
      ShopSimulationController? espressoController;
      for (var seed = 0; seed < 100; seed++) {
        final candidate = ShopSimulationController(
          biodata: _profile(),
          random: Random(seed),
        );
        if (candidate.order!.drink.usesEspresso) {
          espressoController = candidate;
          break;
        }
        candidate.dispose();
      }
      final controller = espressoController!;
      addTearDown(controller.dispose);

      _confirmExpectedMenu(controller);
      final order = controller.order!;
      expect(
        controller.performStep(
          RecipeStep.beans,
          beans: order.customization.beans,
        ),
        isTrue,
      );
      controller.selectStation(CoffeeStation.espresso);
      expect(controller.performStep(RecipeStep.espresso, shots: 3), isFalse);
      expect(controller.currentStep, RecipeStep.espresso);

      _completeRecipe(controller);
      controller.selectStation(CoffeeStation.finishing);
      final wrongStyle = order.servingStyle == ServingStyle.dineIn
          ? ServingStyle.takeAway
          : ServingStyle.dineIn;
      expect(controller.selectServing(wrongStyle), isFalse);
      expect(controller.phase, ShopPhase.preparing);
      expect(controller.selectServing(order.servingStyle), isTrue);
      expect(controller.customerPickup(), isTrue);
      expect(controller.lastReview!.mistakes, 2);
      expect(controller.lastReview!.stars, inInclusiveRange(1, 2));
    },
  );

  test('wrong menu variant and skipped recipe step prompt correction', () {
    final controller = ShopSimulationController(biodata: _profile());
    addTearDown(controller.dispose);
    final order = controller.order!;
    final requested = order.customization;

    controller.acceptCustomer();
    controller.selectMenuItem(order.drink);
    controller.setCustomization(
      DrinkCustomization(
        shots: requested.shots,
        beans: requested.beans,
        syrup: requested.syrup,
        syrupPumps: (requested.syrupPumps ?? 0) + 1,
        milk: requested.milk,
        milkTemperatureC: requested.milkTemperatureC,
        ice: requested.ice,
        sugarPumps: ((requested.sugarPumps ?? 0) + 1) % 4,
      ),
    );
    controller.setAddOn(order.requestedProduct);
    expect(controller.printInvoice(), isTrue);
    controller.selectPayment(order.paymentMethod);
    expect(controller.confirmPayment(), isTrue);
    expect(controller.startPreparing(), isTrue);

    expect(controller.mistakes, 1);
    final firstStep = controller.currentStep;
    expect(controller.selectServing(order.servingStyle), isFalse);
    expect(controller.currentStep, firstStep);
    expect(controller.mistakes, 2);
    expect(controller.feedback, contains('Periksa urutan pada tiket'));
  });

  test(
    'non-espresso drink skips espresso and milk steps when not requested',
    () {
      final matcha = Stage1Catalog.drinks.singleWhere(
        (drink) => drink.id == 'matcha_latte',
      );
      final order = CoffeeOrder(
        customerName: 'Nadia',
        drink: matcha,
        customization: const DrinkCustomization(
          syrup: SyrupType.none,
          syrupPumps: 0,
          milk: MilkType.none,
          ice: IceLevel.none,
          sugarPumps: 0,
        ),
        servingStyle: ServingStyle.takeAway,
        paymentMethod: PaymentMethod.cash,
        detailLevel: CustomerDetailLevel.attentive,
        gender: CustomerGender.woman,
        ageGroup: CustomerAgeGroup.adult,
        skinColor: Color(0xFFD8A47E),
        hairColor: Color(0xFF33271F),
        shirtColor: Color(0xFF668775),
        arrivalMinute: 0,
      );

      expect(order.recipeSteps, [RecipeStep.mixing]);
    },
  );
}
