import 'package:material_ui/material_ui.dart';

enum MilkType { dairy, oat, none }

enum IceLevel { none, light, regular }

enum ServingStyle { dineIn, takeAway }

enum RecipeStep { beans, espresso, syrup, steam, sugar, ice, mixing }

enum CustomerDetailLevel { relaxed, attentive, meticulous }

enum PaymentMethod { cash, qris, debit }

enum CustomerGender { woman, man }

enum CustomerAgeGroup { child, teen, youngAdult, adult, elder }

enum CoffeeBean(
  this.label,
  this.origin,
  this.species,
  this.priceExtra,
) {
  arabicaGayo('Arabika Gayo', 'Aceh', 'Arabika', 8000),
  arabicaToraja('Arabika Toraja', 'Toraja', 'Arabika', 9000),
  arabicaKintamani('Arabika Kintamani', 'Bali', 'Arabika', 8500),
  robustaTemanggung('Robusta Temanggung', 'Jawa Tengah', 'Robusta', 5000),
  robustaLampung('Robusta Lampung', 'Lampung', 'Robusta', 6000);

  final String label;
  final String origin;
  final String species;
  final int priceExtra;
}

enum SyrupType {
  none('Tanpa sirup', 0),
  palmSugar('Gula aren', 3500),
  caramel('Karamel', 4000),
  vanilla('Vanila', 4000),
  hazelnut('Hazelnut', 5000);

  const SyrupType(this.label, this.basePrice);

  final String label;
  final int basePrice;
}

extension CustomerDetailLevelLabel on CustomerDetailLevel {
  String get label => switch (this) {
    CustomerDetailLevel.relaxed => 'Santai',
    CustomerDetailLevel.attentive => 'Teliti',
    CustomerDetailLevel.meticulous => 'Sangat teliti',
  };

  int get strictness => index + 1;
}

extension RecipeStepLabel on RecipeStep {
  String get label => switch (this) {
    RecipeStep.beans => 'Pilih biji kopi',
    RecipeStep.espresso => 'Ekstraksi espresso',
    RecipeStep.syrup => 'Tuang sirup',
    RecipeStep.steam => 'Steam susu',
    RecipeStep.sugar => 'Takaran gula',
    RecipeStep.ice => 'Takaran es',
    RecipeStep.mixing => 'Aduk & finishing',
  };

  String get stationLabel => switch (this) {
    RecipeStep.beans => 'Biji kopi',
    RecipeStep.espresso => 'Coffee maker',
    RecipeStep.syrup => 'Sirup',
    RecipeStep.steam => 'Steamer',
    RecipeStep.sugar => 'Gula',
    RecipeStep.ice || RecipeStep.mixing => 'Mixing',
  };
}

extension MilkTypeLabel on MilkType {
  String get label => switch (this) {
    MilkType.dairy => 'Susu dairy',
    MilkType.oat => 'Susu oat',
    MilkType.none => 'Tanpa susu',
  };
}

extension IceLevelLabel on IceLevel {
  String get label => switch (this) {
    IceLevel.none => 'Tanpa es',
    IceLevel.light => 'Es sedikit',
    IceLevel.regular => 'Es normal',
  };
}

extension ServingStyleLabel on ServingStyle {
  String get label => switch (this) {
    ServingStyle.dineIn => 'Cangkir dine-in',
    ServingStyle.takeAway => 'Gelas take-away',
  };
}

extension PaymentMethodLabel on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.cash => 'Tunai',
    PaymentMethod.qris => 'QRIS',
    PaymentMethod.debit => 'Kartu debit',
  };
}

class DrinkCustomization {
  final int? shots;
  final CoffeeBean? beans;
  final SyrupType? syrup;
  final int? syrupPumps;
  final MilkType? milk;
  final int? milkTemperatureC;
  final IceLevel? ice;
  final int? sugarPumps;

  const DrinkCustomization({
    this.shots,
    this.beans,
    this.syrup,
    this.syrupPumps,
    this.milk,
    this.milkTemperatureC,
    this.ice,
    this.sugarPumps,
  });

  bool isCompleteFor(DrinkMenuItem drink) {
    if (drink.usesEspresso && (shots == null || beans == null)) return false;
    if (drink.usesSyrup &&
        (syrup == null || (syrup != SyrupType.none && syrupPumps == null))) {
      return false;
    }
    if (drink.usesMilk &&
        (milk == null ||
            (milk != MilkType.none && milkTemperatureC == null))) {
      return false;
    }
    if (drink.usesIce && ice == null) return false;
    return sugarPumps != null;
  }

  int priceFor(DrinkMenuItem drink) {
    var total = drink.price;
    if (shots == 2) total += 8000;
    total += beans?.priceExtra ?? 0;
    if (syrup != null && syrup != SyrupType.none) {
      total +=
          syrup!.basePrice +
          ((syrupPumps ?? 1) - 1).clamp(0, 4).toInt() * 1000;
    }
    if (milk == MilkType.oat) total += 6000;
    if (ice == IceLevel.regular) total += 1000;
    total += (sugarPumps ?? 0) * 500;
    return total;
  }

  bool matches(DrinkCustomization other, DrinkMenuItem drink) {
    return (!drink.usesEspresso ||
            (shots == other.shots && beans == other.beans)) &&
        (!drink.usesSyrup ||
            (syrup == other.syrup &&
                (syrup == SyrupType.none || syrupPumps == other.syrupPumps))) &&
        (!drink.usesMilk ||
            (milk == other.milk &&
                (milk == MilkType.none ||
                    milkTemperatureC == other.milkTemperatureC))) &&
        (!drink.usesIce || ice == other.ice) &&
        sugarPumps == other.sugarPumps;
  }

  String describeFor(DrinkMenuItem drink) {
    final parts = <String>[
      if (drink.usesEspresso) '${shots ?? '?'} shot ${beans?.label ?? ''}',
      if (drink.usesSyrup)
        '${syrup?.label ?? 'sirup?'} ${syrup == SyrupType.none ? '' : '${syrupPumps ?? '?'} pump'}',
      if (drink.usesMilk)
        '${milk?.label ?? 'susu?'}${milk == MilkType.none ? '' : ' ${milkTemperatureC ?? '?'}°C'}',
      if (drink.usesIce) ice?.label ?? 'es?',
      'gula ${sugarPumps ?? '?'} pump',
    ];
    return parts.where((part) => part.trim().isNotEmpty).join(' • ');
  }
}

class DrinkMenuItem {
  final String id;
  final String name;
  final int price;
  final IconData icon;
  final Color badgeColor;
  final bool usesEspresso;
  final bool usesSyrup;
  final bool usesMilk;
  final bool usesIce;

  const DrinkMenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.icon,
    required this.badgeColor,
    this.usesEspresso = true,
    this.usesSyrup = false,
    this.usesMilk = false,
    this.usesIce = false,
  });
}

class ShopProduct {
  final String id;
  final String name;
  final String category;
  final int price;
  final int cost;
  final int requiredLevel;
  final int requiredSkill;
  final IconData icon;

  const ShopProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.cost,
    required this.requiredLevel,
    required this.requiredSkill,
    required this.icon,
  });
}

class CoffeeOrder {
  final String customerName;
  final DrinkMenuItem drink;
  final DrinkCustomization customization;
  final ServingStyle servingStyle;
  final PaymentMethod paymentMethod;
  final CustomerDetailLevel detailLevel;
  final CustomerGender gender;
  final CustomerAgeGroup ageGroup;
  final Color skinColor;
  final Color hairColor;
  final Color shirtColor;
  final int arrivalMinute;
  final ShopProduct? requestedProduct;

  const CoffeeOrder({
    required this.customerName,
    required this.drink,
    required this.customization,
    required this.servingStyle,
    required this.paymentMethod,
    required this.detailLevel,
    required this.gender,
    required this.ageGroup,
    required this.skinColor,
    required this.hairColor,
    required this.shirtColor,
    required this.arrivalMinute,
    this.requestedProduct,
  });

  List<RecipeStep> get recipeSteps => [
    if (drink.usesEspresso) RecipeStep.beans,
    if (drink.usesEspresso) RecipeStep.espresso,
    if (drink.usesSyrup && customization.syrup != SyrupType.none)
      RecipeStep.syrup,
    if (drink.usesMilk && customization.milk != MilkType.none)
      RecipeStep.steam,
    if ((customization.sugarPumps ?? 0) > 0) RecipeStep.sugar,
    if (drink.usesIce && customization.ice != IceLevel.none) RecipeStep.ice,
    RecipeStep.mixing,
  ];

  String get orderNote =>
      '${drink.name}: ${customization.describeFor(drink)} • '
      '${servingStyle.label} • Bayar ${paymentMethod.label}'
      '${requestedProduct == null ? '' : ' • ${requestedProduct!.name}'}';
}

class Stage1Catalog {
  Stage1Catalog._();

  static const List<DrinkMenuItem> drinks = [
    DrinkMenuItem(
      id: 'caramel_caffe',
      name: 'Caramel Caffè',
      price: 20000,
      icon: Icons.local_cafe_rounded,
      badgeColor: Color(0xFFB8783E),
      usesEspresso: true,
      usesSyrup: true,
      usesMilk: true,
      usesIce: true,
    ),
    DrinkMenuItem(
      id: 'aren_latte',
      name: 'Kopi Gula Aren',
      price: 22000,
      icon: Icons.coffee_rounded,
      badgeColor: Color(0xFF8A5A36),
      usesEspresso: true,
      usesSyrup: true,
      usesMilk: true,
      usesIce: true,
    ),
    DrinkMenuItem(
      id: 'caffe_latte',
      name: 'Caffè Latte',
      price: 20000,
      icon: Icons.emoji_food_beverage_rounded,
      badgeColor: Color(0xFFB88A5A),
      usesEspresso: true,
      usesMilk: true,
    ),
    DrinkMenuItem(
      id: 'americano',
      name: 'Americano',
      price: 18000,
      icon: Icons.coffee_maker_rounded,
      badgeColor: Color(0xFF5C3828),
      usesEspresso: true,
      usesIce: true,
    ),
    DrinkMenuItem(
      id: 'matcha_latte',
      name: 'Matcha Latte',
      price: 22000,
      icon: Icons.eco_rounded,
      badgeColor: Color(0xFF557B4E),
      usesEspresso: false,
      usesSyrup: true,
      usesMilk: true,
      usesIce: true,
    ),
    DrinkMenuItem(
      id: 'espresso_tonic',
      name: 'Espresso Tonic',
      price: 22000,
      icon: Icons.local_drink_rounded,
      badgeColor: Color(0xFF46736B),
      usesEspresso: true,
      usesIce: true,
    ),
  ];
}
