import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/biodata_model.dart';
import '../models/menu_item_model.dart';

enum CoffeeStation {
  cashier,
  beans,
  espresso,
  syrup,
  steamer,
  sugar,
  ice,
  mixing,
  finishing,
  pickup,
}

enum ShopPhase {
  closed,
  waiting,
  takingOrder,
  details,
  payment,
  paid,
  preparing,
  ready,
  review,
}

enum ShopLocation { coffeeShop, street }

enum StockItem { coffeeBeans, milk, syrup, sugar, ice, cups, takeawayCups }

extension CoffeeStationLabel on CoffeeStation {
  String get label => switch (this) {
    CoffeeStation.cashier => 'Kasir',
    CoffeeStation.beans => 'Biji kopi',
    CoffeeStation.espresso => 'Coffee maker',
    CoffeeStation.syrup => 'Sirup',
    CoffeeStation.steamer => 'Steamer',
    CoffeeStation.sugar => 'Gula',
    CoffeeStation.ice => 'Es batu',
    CoffeeStation.mixing => 'Mixing',
    CoffeeStation.finishing => 'Finishing',
    CoffeeStation.pickup => 'Pickup',
  };
}

extension StockItemLabel on StockItem {
  String get label => switch (this) {
    StockItem.coffeeBeans => 'Biji kopi',
    StockItem.milk => 'Susu',
    StockItem.syrup => 'Sirup',
    StockItem.sugar => 'Gula',
    StockItem.ice => 'Es batu',
    StockItem.cups => 'Cangkir',
    StockItem.takeawayCups => 'Gelas take-away',
  };

  int get purchasePrice => switch (this) {
    StockItem.coffeeBeans => 1800,
    StockItem.milk => 2500,
    StockItem.syrup => 1200,
    StockItem.sugar => 500,
    StockItem.ice => 300,
    StockItem.cups => 1200,
    StockItem.takeawayCups => 800,
  };
}

class CustomerReview {
  final int stars;
  final int mistakes;
  final int serviceMinutes;
  final String response;

  const CustomerReview({
    required this.stars,
    required this.mistakes,
    required this.serviceMinutes,
    required this.response,
  });
}

class PaidCoffeeTicket {
  final int id;
  final CoffeeOrder order;
  final DrinkMenuItem drink;
  final DrinkCustomization customization;
  final ShopProduct? addOn;
  final PaymentMethod paymentMethod;
  final int total;
  int stepIndex = 0;
  int mistakes = 0;
  int serviceSeconds = 0;

  PaidCoffeeTicket({
    required this.id,
    required this.order,
    required this.drink,
    required this.customization,
    required this.addOn,
    required this.paymentMethod,
    required this.total,
  });
}

class ShopSimulationController extends ChangeNotifier {
  static const List<ShopProduct> shopProducts = [
    ShopProduct(
      id: 'house_tumbler',
      name: 'Tumbler stainless',
      category: 'Merchandise',
      price: 45000,
      cost: 26000,
      requiredLevel: 2,
      requiredSkill: 1,
      icon: Icons.water_drop_rounded,
    ),
    ShopProduct(
      id: 'butter_cake',
      name: 'Butter cake',
      category: 'Bakery',
      price: 22000,
      cost: 12000,
      requiredLevel: 3,
      requiredSkill: 1,
      icon: Icons.cake_rounded,
    ),
    ShopProduct(
      id: 'croissant',
      name: 'Croissant',
      category: 'Bakery',
      price: 18000,
      cost: 9000,
      requiredLevel: 3,
      requiredSkill: 1,
      icon: Icons.bakery_dining_rounded,
    ),
    ShopProduct(
      id: 'coffee_cookie',
      name: 'Coffee cookie',
      category: 'Snack',
      price: 12000,
      cost: 5000,
      requiredLevel: 2,
      requiredSkill: 2,
      icon: Icons.cookie_rounded,
    ),
  ];

  final void Function(BiodataModel updated)? onProgressChanged;
  final Random _random;
  final Map<StockItem, int> stock = {
    StockItem.coffeeBeans: 24,
    StockItem.milk: 18,
    StockItem.syrup: 18,
    StockItem.sugar: 30,
    StockItem.ice: 30,
    StockItem.cups: 24,
    StockItem.takeawayCups: 24,
  };
  final Map<String, int> productInventory = {};
  final Map<String, int> sideJobInventory = {};
  final List<CoffeeOrder> waitingCustomers = [];
  final List<PaidCoffeeTicket> paidTickets = [];

  BiodataModel biodata;
  ShopPhase phase;
  ShopLocation location = ShopLocation.coffeeShop;
  CoffeeStation activeStation = CoffeeStation.cashier;
  CoffeeOrder? order;
  PaidCoffeeTicket? activeTicket;
  DrinkMenuItem? selectedDrink;
  DrinkCustomization selectedCustomization = const DrinkCustomization();
  ShopProduct? selectedAddOn;
  PaymentMethod? selectedPayment;
  CustomerReview? lastReview;
  String feedback = 'Siapkan kedai, lalu sambut pelanggan pertama.';
  int gameMinutes = 9 * 60 + 45;
  int coffeeSkillLevel = 1;
  int _orderSequence = 0;
  int _ticketSequence = 0;
  int _stepIndex = 0;
  int _mistakes = 0;
  int _serviceSeconds = 0;
  int _pickupElapsedSeconds = 0;
  bool _pickupCalled = false;
  late int _arrivalCountdown;
  int _promotionMinutesRemaining = 48 * 60;
  int invoiceTotal = 0;
  bool invoicePrinted = false;

  ShopSimulationController({
    required this.biodata,
    this.onProgressChanged,
    Random? random,
  }) : _random = random ?? Random(),
       phase = biodata.isOpen ? ShopPhase.waiting : ShopPhase.closed {
    _arrivalCountdown = 8 + _random.nextInt(9);
    if (biodata.isOpen) order = _createOrder();
  }

  int get mistakes => _mistakes;
  int get queueCount => waitingCustomers.length;
  int get serviceMinutes => _serviceSeconds ~/ 60;
  bool get pickupCalled => _pickupCalled;
  double get pickupProgress {
    final duration = _pickupCalled ? 2 : 6;
    return (_pickupElapsedSeconds / duration).clamp(0.0, 1.0).toDouble();
  }

  String get invoiceId => _invoiceNumber();
  String get stepProgressLabel =>
      'LANGKAH ${_stepIndex + 1}/${order?.recipeSteps.length ?? 0}';
  List<ShopProduct> get availableProducts => shopProducts
      .where(
        (product) =>
            biodata.level >= product.requiredLevel &&
            coffeeSkillLevel >= product.requiredSkill,
      )
      .toList(growable: false);
  int get promotionDaysRemaining =>
      (_promotionMinutesRemaining / (24 * 60)).ceil().clamp(0, 2);
  String get formattedTime =>
      '${(gameMinutes ~/ 60 % 24).toString().padLeft(2, '0')}:'
      '${(gameMinutes % 60).toString().padLeft(2, '0')}';
  RecipeStep? get currentStep {
    final currentOrder = order;
    if (phase != ShopPhase.preparing ||
        currentOrder == null ||
        _stepIndex >= currentOrder.recipeSteps.length) {
      return null;
    }
    return currentOrder.recipeSteps[_stepIndex];
  }

  int get estimatedTotal {
    final drink = selectedDrink;
    if (drink == null) return 0;
    return selectedCustomization.priceFor(drink) + (selectedAddOn?.price ?? 0);
  }

  void toggleShopOpen() {
    final opening = !biodata.isOpen;
    biodata = biodata.copyWith(isOpen: opening);
    if (opening && phase == ShopPhase.closed) {
      phase = ShopPhase.waiting;
      if (order == null && waitingCustomers.isNotEmpty) {
        order = waitingCustomers.removeAt(0);
      }
      feedback = order == null
          ? 'Kedai buka. Pelanggan akan datang sebentar lagi.'
          : 'Kedai buka. Pelanggan menunggu di kasir.';
    } else if (!opening && phase == ShopPhase.waiting) {
      phase = ShopPhase.closed;
      feedback =
          'Kedai tutup. Pesanan yang sedang dibuat tetap bisa diselesaikan.';
    }
    _publish();
  }

  void advanceTime({int minutes = 1}) {
    if (!biodata.isOpen || minutes <= 0) return;
    final previousDay = gameMinutes ~/ (24 * 60);
    gameMinutes += minutes;
    if (order != null && phase != ShopPhase.review) _serviceSeconds++;
    _saveActiveTicket();
    if (phase != ShopPhase.review && phase != ShopPhase.closed) {
      _arrivalCountdown -= minutes;
    }
    _promotionMinutesRemaining -= minutes;
    if (_promotionMinutesRemaining <= 0) {
      _promotionMinutesRemaining = 48 * 60;
      feedback = 'Promo harian diperbarui. Promo kembali aktif selama 2 hari.';
    }
    if (gameMinutes ~/ (24 * 60) > previousDay) {
      biodata = biodata.copyWith(dayCount: biodata.dayCount + 1);
      _promotionMinutesRemaining = 24 * 60;
    }
    if (_arrivalCountdown <= 0) {
      _arriveCustomer();
      _arrivalCountdown = 6 + _random.nextInt(13);
    }
    notifyListeners();
  }

  void advancePickup() {
    if (phase != ShopPhase.ready) return;
    _pickupElapsedSeconds++;
    notifyListeners();
    if (_pickupElapsedSeconds >= (_pickupCalled ? 2 : 6)) {
      customerPickup();
    }
  }

  void callCustomer() {
    if (phase != ShopPhase.ready || _pickupCalled) return;
    _pickupCalled = true;
    feedback = 'Memanggil ${order!.customerName} untuk mengambil pesanannya.';
    notifyListeners();
  }

  void _arriveCustomer() {
    if (waitingCustomers.length >= 6) return;
    final newOrder = _createOrder();
    if (order == null && phase == ShopPhase.waiting) {
      order = newOrder;
      feedback = '${newOrder.customerName} baru datang ke kasir.';
      activeStation = CoffeeStation.cashier;
    } else {
      waitingCustomers.add(newOrder);
      feedback =
          '${newOrder.customerName} datang. Ada $queueCount pelanggan di antrean.';
    }
  }

  void acceptCustomer() {
    if (!biodata.isOpen || phase != ShopPhase.waiting || order == null) return;
    phase = ShopPhase.takingOrder;
    activeStation = CoffeeStation.cashier;
    feedback =
        '${order!.customerName} menyampaikan pesanan. Pilih kopi di menu.';
    notifyListeners();
  }

  void selectMenuItem(DrinkMenuItem drink) {
    if (phase != ShopPhase.takingOrder) return;
    if (selectedDrink?.id != drink.id) {
      selectedCustomization = const DrinkCustomization();
      selectedAddOn = null;
    }
    selectedDrink = drink;
    phase = ShopPhase.details;
    activeStation = CoffeeStation.cashier;
    feedback = 'Lengkapi Detail Kopi mengikuti catatan pelanggan.';
    notifyListeners();
  }

  void setCustomization(DrinkCustomization customization) {
    if (phase != ShopPhase.details) return;
    selectedCustomization = customization;
    notifyListeners();
  }

  void setAddOn(ShopProduct? product) {
    if (phase != ShopPhase.details) return;
    selectedAddOn = product;
    notifyListeners();
  }

  void backToMenu() {
    if (phase != ShopPhase.details) return;
    phase = ShopPhase.takingOrder;
    notifyListeners();
  }

  bool printInvoice() {
    final drink = selectedDrink;
    final currentOrder = order;
    if (phase != ShopPhase.details || drink == null || currentOrder == null) {
      return false;
    }
    if (!selectedCustomization.isCompleteFor(drink)) {
      feedback = 'Pilih semua detail kopi sebelum mencetak invoice.';
      notifyListeners();
      return false;
    }
    if (selectedAddOn != null &&
        (productInventory[selectedAddOn!.id] ?? 0) <= 0) {
      feedback = 'Stok ${selectedAddOn!.name} tidak tersedia di etalase.';
      notifyListeners();
      return false;
    }
    if (!selectedCustomization.matches(
          currentOrder.customization,
          currentOrder.drink,
        ) ||
        drink.id != currentOrder.drink.id ||
        selectedAddOn?.id != currentOrder.requestedProduct?.id) {
      _mistakes++;
      feedback =
          'Periksa catatan pelanggan sebelum invoice: ${currentOrder.orderNote}';
    } else {
      feedback = 'Detail cocok. Pilih metode pembayaran untuk cetak invoice.';
    }
    selectedPayment = null;
    invoiceTotal = estimatedTotal;
    phase = ShopPhase.payment;
    notifyListeners();
    return true;
  }

  void selectPayment(PaymentMethod method) {
    if (phase != ShopPhase.payment) return;
    selectedPayment = method;
    notifyListeners();
  }

  bool confirmPayment() {
    final currentOrder = order;
    final method = selectedPayment;
    if (phase != ShopPhase.payment || currentOrder == null) return false;
    if (method == null) {
      feedback = 'Pilih Tunai, QRIS, atau Kartu debit terlebih dahulu.';
      notifyListeners();
      return false;
    }
    if (method != currentOrder.paymentMethod) {
      _mistakes++;
      feedback =
          'Pesanan meminta pembayaran ${currentOrder.paymentMethod.label}. '
          'Pembayaran tetap diterima, tetapi detailnya tidak cocok.';
    } else {
      feedback =
          'Invoice ${_invoiceNumber()} tercetak. Terima kasih, mohon ditunggu.';
    }

    final updatedBalance = biodata.balance + invoiceTotal;
    biodata = switch (method) {
      PaymentMethod.cash => biodata.copyWith(
        cash: biodata.cash + invoiceTotal,
        balance: updatedBalance,
      ),
      PaymentMethod.qris => biodata.copyWith(
        qrisBalance: biodata.qrisBalance + invoiceTotal,
        balance: updatedBalance,
      ),
      PaymentMethod.debit => biodata.copyWith(
        debitBalance: biodata.debitBalance + invoiceTotal,
        balance: updatedBalance,
      ),
    };

    final addOn = selectedAddOn;
    if (addOn != null) {
      final inStock = productInventory[addOn.id] ?? 0;
      if (inStock <= 0) {
        _recordMistake('Stok ${addOn.name} habis sebelum pembayaran.');
      } else {
        productInventory[addOn.id] = inStock - 1;
      }
    }
    invoicePrinted = true;
    _stepIndex = 0;
    activeTicket = PaidCoffeeTicket(
      id: _ticketSequence++,
      order: currentOrder,
      drink: selectedDrink!,
      customization: selectedCustomization,
      addOn: selectedAddOn,
      paymentMethod: method,
      total: invoiceTotal,
    );
    activeTicket!.mistakes = _mistakes;
    activeTicket!.serviceSeconds = _serviceSeconds;
    paidTickets.add(activeTicket!);
    phase = ShopPhase.paid;
    activeStation = CoffeeStation.cashier;
    onProgressChanged?.call(biodata);
    notifyListeners();
    return true;
  }

  bool startPreparing() {
    if (phase != ShopPhase.paid || activeTicket == null) return false;
    phase = ShopPhase.preparing;
    activeStation = activeTicket!.order.recipeSteps.isEmpty
        ? CoffeeStation.finishing
        : stationForStep(activeTicket!.order.recipeSteps.first);
    feedback = 'Mulai meracik ${activeTicket!.drink.name}.';
    notifyListeners();
    return true;
  }

  bool acceptNextCustomer() {
    if (phase != ShopPhase.paid || activeTicket == null) return false;
    _saveActiveTicket();
    activeTicket = null;
    order = null;
    selectedDrink = null;
    selectedCustomization = const DrinkCustomization();
    selectedAddOn = null;
    selectedPayment = null;
    invoicePrinted = false;
    invoiceTotal = 0;
    _stepIndex = 0;
    _mistakes = 0;
    _serviceSeconds = 0;
    phase = ShopPhase.waiting;
    activeStation = CoffeeStation.cashier;
    if (waitingCustomers.isNotEmpty) {
      order = waitingCustomers.removeAt(0);
      feedback = '${order!.customerName} menunggu di kasir.';
    } else {
      feedback =
          'Invoice tersimpan di daftar pesanan. Menunggu pelanggan berikutnya.';
    }
    notifyListeners();
    return true;
  }

  bool startPaidTicket(PaidCoffeeTicket ticket) {
    if (!paidTickets.contains(ticket) ||
        phase == ShopPhase.closed ||
        phase == ShopPhase.takingOrder ||
        phase == ShopPhase.details ||
        phase == ShopPhase.payment ||
        phase == ShopPhase.ready ||
        phase == ShopPhase.review) {
      return false;
    }
    if (phase == ShopPhase.waiting && order != null) {
      waitingCustomers.insert(0, order!);
    }
    _saveActiveTicket();
    activeTicket = ticket;
    order = ticket.order;
    selectedDrink = ticket.drink;
    selectedCustomization = ticket.customization;
    selectedAddOn = ticket.addOn;
    selectedPayment = ticket.paymentMethod;
    invoiceTotal = ticket.total;
    invoicePrinted = true;
    _stepIndex = ticket.stepIndex;
    _mistakes = ticket.mistakes;
    _serviceSeconds = ticket.serviceSeconds;
    phase = ShopPhase.preparing;
    final nextStep = currentStep;
    activeStation = nextStep == null
        ? CoffeeStation.finishing
        : stationForStep(nextStep);
    feedback =
        'Melanjutkan ${ticket.drink.name} untuk ${ticket.order.customerName}.';
    notifyListeners();
    return true;
  }

  void _saveActiveTicket() {
    final ticket = activeTicket;
    if (ticket == null) return;
    ticket.stepIndex = _stepIndex;
    ticket.mistakes = _mistakes;
    ticket.serviceSeconds = _serviceSeconds;
  }

  void selectStation(CoffeeStation station) {
    activeStation = station;
    notifyListeners();
  }

  void moveToAdjacentStation(int direction) {
    if (direction == 0) return;
    final nextIndex = (activeStation.index + direction)
        .clamp(0, CoffeeStation.values.length - 1)
        .toInt();
    if (nextIndex == activeStation.index) return;
    activeStation = CoffeeStation.values[nextIndex];
    notifyListeners();
  }

  void moveToLocation(ShopLocation destination) {
    if (location == destination) return;
    location = destination;
    feedback = destination == ShopLocation.street
        ? 'Anda berada di jalan depan deretan ruko.'
        : 'Kembali ke dalam coffee shop.';
    notifyListeners();
  }

  bool claimSideJobReward({
    required String item,
    required int quantity,
    required int experience,
    int staminaCost = 0,
  }) {
    if (location != ShopLocation.street ||
        item.trim().isEmpty ||
        quantity <= 0 ||
        experience < 0 ||
        staminaCost < 0) {
      return false;
    }
    if (biodata.stamina < staminaCost) {
      feedback = 'Energi tidak cukup untuk menyelesaikan side job.';
      notifyListeners();
      return false;
    }
    sideJobInventory[item] = (sideJobInventory[item] ?? 0) + quantity;
    biodata = biodata.copyWith(
      exp: biodata.exp + experience,
      stamina: biodata.stamina - staminaCost,
    );
    feedback = '$quantity $item didapatkan dari side job.';
    _publish();
    return true;
  }

  bool sellSideJobItem({
    required String item,
    required int quantity,
    required int unitPrice,
  }) {
    final available = sideJobInventory[item] ?? 0;
    if (quantity <= 0 || unitPrice <= 0 || available < quantity) return false;
    sideJobInventory[item] = available - quantity;
    if (sideJobInventory[item] == 0) sideJobInventory.remove(item);
    final earnings = quantity * unitPrice;
    biodata = biodata.copyWith(
      cash: biodata.cash + earnings,
      balance: biodata.balance + earnings,
    );
    feedback = '$quantity $item terjual seharga Rp $earnings.';
    _publish();
    return true;
  }

  bool consumeSideJobFruit({int quantity = 1}) {
    const item = 'Buah';
    final available = sideJobInventory[item] ?? 0;
    if (quantity <= 0 || available < quantity) return false;
    sideJobInventory[item] = available - quantity;
    if (sideJobInventory[item] == 0) sideJobInventory.remove(item);
    biodata = biodata.copyWith(
      stamina: (biodata.stamina + 20 * quantity)
          .clamp(0, biodata.maxStamina)
          .toInt(),
    );
    feedback = 'Buah dimakan. Energi bertambah.';
    _publish();
    return true;
  }

  bool performStep(
    RecipeStep step, {
    CoffeeBean? beans,
    int? shots,
    SyrupType? syrup,
    int? syrupPumps,
    MilkType? milk,
    int? milkTemperatureC,
    int? sugarPumps,
    IceLevel? ice,
  }) {
    final currentOrder = order;
    if (phase != ShopPhase.preparing ||
        currentOrder == null ||
        currentStep == null) {
      return false;
    }
    if (step != currentStep) {
      _recordMistake(
        'Urutan belum tepat. ${currentStep!.label} perlu dikerjakan lebih dulu.',
      );
      return false;
    }
    if (activeStation != stationForStep(step)) {
      feedback =
          'Pindah ke ${stationForStep(step).label} sebelum mengerjakan langkah ini.';
      notifyListeners();
      return false;
    }

    final customization = currentOrder.customization;
    final correct = switch (step) {
      RecipeStep.beans => beans == customization.beans,
      RecipeStep.espresso => shots == customization.shots,
      RecipeStep.syrup =>
        syrup == customization.syrup && syrupPumps == customization.syrupPumps,
      RecipeStep.steam =>
        milk == customization.milk &&
            milkTemperatureC == customization.milkTemperatureC,
      RecipeStep.sugar => sugarPumps == customization.sugarPumps,
      RecipeStep.ice => ice == customization.ice,
      RecipeStep.mixing => true,
    };
    if (!correct) {
      _recordMistake(_stepHint(step, customization));
      return false;
    }

    final requiredStock = _stockForStep(step);
    final stockNeeded = _stockUse(step);
    if (requiredStock != null && (stock[requiredStock] ?? 0) < stockNeeded) {
      _recordMistake(
        'Stok ${requiredStock.label} habis. Buka Mart untuk mengisi kembali.',
      );
      return false;
    }
    if (requiredStock != null) {
      stock[requiredStock] = stock[requiredStock]! - stockNeeded;
    }

    feedback = '${step.label} selesai sesuai pesanan.';
    _stepIndex++;
    _saveActiveTicket();
    final nextStep = currentStep;
    feedback += nextStep == null
        ? ' Pindah ke area finishing.'
        : ' Pindah ke ${stationForStep(nextStep).label}.';
    notifyListeners();
    return true;
  }

  bool selectServing(ServingStyle style) {
    final currentOrder = order;
    if (phase != ShopPhase.preparing || currentOrder == null) return false;
    if (currentStep != null) {
      _recordMistake(
        '${currentStep!.label} belum selesai. Periksa urutan pada tiket.',
      );
      return false;
    }
    if (activeStation != CoffeeStation.finishing) {
      feedback = 'Pindah ke area finishing sebelum memilih penyajian.';
      notifyListeners();
      return false;
    }
    if (style != currentOrder.servingStyle) {
      _recordMistake(
        'Pelanggan meminta ${currentOrder.servingStyle.label.toLowerCase()}. '
        'Pilih jenis penyajian yang benar.',
      );
      return false;
    }
    phase = ShopPhase.ready;
    _pickupElapsedSeconds = 0;
    _pickupCalled = false;
    activeStation = CoffeeStation.pickup;
    feedback =
        'Pesanan ${currentOrder.customerName} siap. Panggil namanya di meja pickup.';
    notifyListeners();
    return true;
  }

  bool customerPickup() {
    final currentOrder = order;
    if (phase != ShopPhase.ready || currentOrder == null) return false;
    final elapsed = serviceMinutes;
    final stars = _calculateRating(
      currentOrder.detailLevel,
      _mistakes,
      elapsed,
    );
    final response = switch (stars) {
      3 => 'Terima kasih! Kopinya pas, nyaman sekali ngopi di sini.',
      2 => 'Terima kasih, kopinya enak. Semoga berikutnya lebih cepat!',
      _ => 'Kopi dan waktu tunggunya belum sesuai harapan saya.',
    };
    lastReview = CustomerReview(
      stars: stars,
      mistakes: _mistakes,
      serviceMinutes: elapsed,
      response: response,
    );
    if (activeTicket != null) {
      paidTickets.remove(activeTicket);
      activeTicket = null;
    }
    final nextCupsSold = biodata.cupsSold + 1;
    final reviewScore = (stars * 100 / 3).round();
    final nextReputation = nextCupsSold == 1
        ? reviewScore
        : ((biodata.reputation * biodata.cupsSold + reviewScore) / nextCupsSold)
              .round();
    biodata = biodata.copyWith(
      exp: biodata.exp + 15,
      cupsSold: nextCupsSold,
      reputation: nextReputation,
      stamina: (biodata.stamina - 5).clamp(0, biodata.maxStamina).toInt(),
    );
    feedback = response;
    phase = ShopPhase.review;
    activeStation = CoffeeStation.pickup;
    onProgressChanged?.call(biodata);
    notifyListeners();
    return true;
  }

  void nextCustomer() {
    if (phase != ShopPhase.review) return;
    lastReview = null;
    _mistakes = 0;
    _serviceSeconds = 0;
    _pickupElapsedSeconds = 0;
    _pickupCalled = false;
    selectedDrink = null;
    selectedCustomization = const DrinkCustomization();
    selectedAddOn = null;
    selectedPayment = null;
    invoicePrinted = false;
    invoiceTotal = 0;
    if (!biodata.isOpen) {
      order = null;
      phase = ShopPhase.closed;
      feedback = 'Shift dijeda karena kedai sedang tutup.';
    } else if (waitingCustomers.isNotEmpty) {
      order = waitingCustomers.removeAt(0);
      phase = ShopPhase.waiting;
      activeStation = CoffeeStation.cashier;
      feedback = '${order!.customerName} berikutnya menunggu di kasir.';
    } else {
      order = null;
      phase = ShopPhase.waiting;
      activeStation = CoffeeStation.cashier;
      feedback =
          'Belum ada pelanggan. Pelanggan berikutnya akan segera datang.';
    }
    notifyListeners();
  }

  bool purchaseStock(StockItem item, {int quantity = 10}) {
    if (quantity <= 0) return false;
    final cost = item.purchasePrice * quantity;
    if (biodata.cash < cost) {
      feedback = 'Saldo tunai tidak cukup untuk membeli stok.';
      notifyListeners();
      return false;
    }
    stock[item] = (stock[item] ?? 0) + quantity;
    biodata = biodata.copyWith(
      cash: biodata.cash - cost,
      balance: biodata.balance - cost,
    );
    feedback = 'Stok ${item.label} bertambah $quantity.';
    _publish();
    return true;
  }

  bool purchaseShopProduct(ShopProduct product) {
    if (biodata.level < product.requiredLevel ||
        coffeeSkillLevel < product.requiredSkill) {
      feedback =
          '${product.name} terkunci. Butuh level toko ${product.requiredLevel} '
          'dan skill ${product.requiredSkill}.';
      notifyListeners();
      return false;
    }
    if (biodata.cash < product.cost) {
      feedback = 'Saldo tunai tidak cukup untuk membeli ${product.name}.';
      notifyListeners();
      return false;
    }
    biodata = biodata.copyWith(
      cash: biodata.cash - product.cost,
      balance: biodata.balance - product.cost,
    );
    productInventory[product.id] = (productInventory[product.id] ?? 0) + 1;
    feedback = '${product.name} ditambahkan ke stok display.';
    _publish();
    return true;
  }

  void activatePromotion() {
    _promotionMinutesRemaining = 48 * 60;
    feedback =
        'Promo aktif selama 2 hari. Pelanggan baru bisa datang lebih ramai!';
    notifyListeners();
  }

  bool upgradeCoffeeSkill() {
    final cost = coffeeSkillLevel * 45000;
    if (biodata.cash < cost) {
      feedback = 'Saldo tunai tidak cukup untuk upgrade skill barista.';
      notifyListeners();
      return false;
    }
    coffeeSkillLevel++;
    biodata = biodata.copyWith(
      cash: biodata.cash - cost,
      balance: biodata.balance - cost,
    );
    feedback = 'Skill barista naik ke level $coffeeSkillLevel.';
    _publish();
    return true;
  }

  bool upgradeShop() {
    final cost = biodata.businessLevel * 120000;
    if (biodata.cash < cost) {
      feedback = 'Saldo tunai tidak cukup untuk upgrade level toko.';
      notifyListeners();
      return false;
    }
    biodata = biodata.copyWith(
      businessLevel: biodata.businessLevel + 1,
      cash: biodata.cash - cost,
      balance: biodata.balance - cost,
    );
    feedback = 'Level coffee shop naik ke ${biodata.businessLevel}.';
    _publish();
    return true;
  }

  CoffeeOrder _createOrder() {
    const names = [
      'Nadia',
      'Raka',
      'Sinta',
      'Dimas',
      'Alya',
      'Bima',
      'Maya',
      'Rafi',
      'Intan',
      'Farhan',
      'Laras',
      'Bagas',
    ];
    const skinTones = [
      Color(0xFFF1C7A5),
      Color(0xFFD8A47E),
      Color(0xFFBD825D),
      Color(0xFFA96D4E),
    ];
    const hairTones = [Color(0xFF33271F), Color(0xFF4A3428), Color(0xFF201C1A)];
    const shirts = [
      Color(0xFF668775),
      Color(0xFFB87963),
      Color(0xFF667C9A),
      Color(0xFFCAAA69),
      Color(0xFF8C6D8B),
      Color(0xFF718C8A),
    ];
    final sequence = _orderSequence++;
    final drink =
        Stage1Catalog.drinks[_random.nextInt(Stage1Catalog.drinks.length)];
    final syrup = drink.usesSyrup
        ? SyrupType.values[1 + _random.nextInt(SyrupType.values.length - 1)]
        : null;
    final milk = drink.usesMilk ? MilkType.values[_random.nextInt(2)] : null;
    final stockedProducts = shopProducts.where(
      (product) =>
          biodata.level >= product.requiredLevel &&
          coffeeSkillLevel >= product.requiredSkill &&
          (productInventory[product.id] ?? 0) > 0,
    );
    final requestedProduct =
        stockedProducts.isNotEmpty && _random.nextInt(4) == 0
        ? stockedProducts.elementAt(_random.nextInt(stockedProducts.length))
        : null;
    final name = names[_random.nextInt(names.length)];
    return CoffeeOrder(
      customerName: name,
      drink: drink,
      customization: DrinkCustomization(
        shots: drink.usesEspresso ? 1 + _random.nextInt(2) : null,
        beans: drink.usesEspresso
            ? CoffeeBean.values[_random.nextInt(CoffeeBean.values.length)]
            : null,
        syrup: syrup,
        syrupPumps: syrup == null || syrup == SyrupType.none
            ? 0
            : 1 + _random.nextInt(3),
        milk: milk,
        milkTemperatureC: milk == null || milk == MilkType.none
            ? null
            : [60, 65, 70][_random.nextInt(3)],
        ice: drink.usesIce
            ? IceLevel.values[_random.nextInt(IceLevel.values.length)]
            : null,
        sugarPumps: _random.nextInt(4),
      ),
      servingStyle:
          ServingStyle.values[_random.nextInt(ServingStyle.values.length)],
      paymentMethod:
          PaymentMethod.values[_random.nextInt(PaymentMethod.values.length)],
      detailLevel: CustomerDetailLevel
          .values[_random.nextInt(CustomerDetailLevel.values.length)],
      gender:
          CustomerGender.values[_random.nextInt(CustomerGender.values.length)],
      ageGroup: CustomerAgeGroup
          .values[_random.nextInt(CustomerAgeGroup.values.length)],
      skinColor: skinTones[_random.nextInt(skinTones.length)],
      hairColor: hairTones[_random.nextInt(hairTones.length)],
      shirtColor:
          shirts[(sequence + _random.nextInt(shirts.length)) % shirts.length],
      arrivalMinute: gameMinutes,
      requestedProduct: requestedProduct,
    );
  }

  CoffeeStation stationForStep(RecipeStep step) => switch (step) {
    RecipeStep.beans => CoffeeStation.beans,
    RecipeStep.espresso => CoffeeStation.espresso,
    RecipeStep.syrup => CoffeeStation.syrup,
    RecipeStep.steam => CoffeeStation.steamer,
    RecipeStep.sugar => CoffeeStation.sugar,
    RecipeStep.ice || RecipeStep.mixing => CoffeeStation.mixing,
  };

  StockItem? _stockForStep(RecipeStep step) => switch (step) {
    RecipeStep.beans => StockItem.coffeeBeans,
    RecipeStep.espresso || RecipeStep.mixing => null,
    RecipeStep.syrup => StockItem.syrup,
    RecipeStep.steam => StockItem.milk,
    RecipeStep.sugar => StockItem.sugar,
    RecipeStep.ice => StockItem.ice,
  };

  int _stockUse(RecipeStep step) {
    final customization = order!.customization;
    return switch (step) {
      RecipeStep.syrup => max(1, customization.syrupPumps ?? 1),
      RecipeStep.sugar => max(1, customization.sugarPumps ?? 1),
      _ => 1,
    };
  }

  String _stepHint(
    RecipeStep step,
    DrinkCustomization customization,
  ) => switch (step) {
    RecipeStep.beans => 'Pelanggan meminta biji ${customization.beans?.label}.',
    RecipeStep.espresso =>
      'Tiket meminta ${customization.shots} shot espresso.',
    RecipeStep.syrup =>
      'Tiket meminta ${customization.syrupPumps} pump ${customization.syrup?.label}.',
    RecipeStep.steam =>
      'Gunakan ${customization.milk?.label} pada ${customization.milkTemperatureC}°C.',
    RecipeStep.sugar => 'Tiket meminta ${customization.sugarPumps} pump gula.',
    RecipeStep.ice => 'Takaran es belum sesuai dengan tiket.',
    RecipeStep.mixing => 'Aduk sampai seluruh bahan tercampur rata.',
  };

  int _calculateRating(
    CustomerDetailLevel detail,
    int mistakes,
    int elapsedMinutes,
  ) {
    if (mistakes == 0 && elapsedMinutes <= 10) return 3;
    final timePenalty = elapsedMinutes > 18
        ? 2
        : elapsedMinutes > 10
        ? 1
        : 0;
    final strictnessPenalty = (detail.strictness - 1) ~/ 2;
    final highestRating =
        (3 - min(mistakes, 2) - strictnessPenalty - timePenalty)
            .clamp(1, 3)
            .toInt();
    final weights = List<int>.generate(highestRating, (index) => index + 1);
    final totalWeight = weights.reduce((sum, weight) => sum + weight);
    var roll = _random.nextInt(totalWeight);
    for (var index = 0; index < weights.length; index++) {
      roll -= weights[index];
      if (roll < 0) return index + 1;
    }
    return highestRating;
  }

  String _invoiceNumber() =>
      'CS-${(_orderSequence + biodata.cupsSold).toString().padLeft(4, '0')}';

  void _recordMistake(String message) {
    _mistakes++;
    _saveActiveTicket();
    feedback = 'Pelanggan: “$message”';
    notifyListeners();
  }

  void _publish() {
    onProgressChanged?.call(biodata);
    notifyListeners();
  }
}
