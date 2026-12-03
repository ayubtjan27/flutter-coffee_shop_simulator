import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/shop_simulation_controller.dart';
import '../../models/biodata_model.dart';
import '../../models/menu_item_model.dart';
import '../../theme/game_theme.dart';
import '../side_jobs/side_jobs_dialog.dart';

class GameHudOverlay extends StatefulWidget {
  final ShopSimulationController controller;
  final BiodataModel biodata;
  final String syncStatus;
  final VoidCallback onToggleOpen;
  final VoidCallback onBackPressed;
  final ValueChanged<Offset>? onMovementChanged;
  final ValueChanged<Offset>? onCameraLook;

  const GameHudOverlay({
    super.key,
    required this.controller,
    required this.biodata,
    required this.syncStatus,
    required this.onToggleOpen,
    required this.onBackPressed,
    this.onMovementChanged,
    this.onCameraLook,
  });

  @override
  State<GameHudOverlay> createState() => _GameHudOverlayState();
}

class _GameHudOverlayState extends State<GameHudOverlay> {
  Timer? _gameClock;
  bool _isPaused = false;
  bool _ticketPanelOpen = false;
  bool _utilityBarExpanded = true;
  SyrupType? _selectedSyrupForStep;
  MilkType? _selectedMilkForStep;

  ShopSimulationController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _gameClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isPaused || !mounted) return;
      controller.advanceTime();
      controller.advancePickup();
    });
  }

  @override
  void dispose() {
    _gameClock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final panelWidth = ((width - 360) / 2).clamp(170.0, 260.0);
          final compact = width < 900;
          final phase = controller.phase;
          return Stack(
            children: [
              Positioned(top: 4, left: 8, right: 8, child: _topBar()),
              if (phase == ShopPhase.takingOrder)
                ..._menuPanels(panelWidth.toDouble())
              else if (phase == ShopPhase.closed)
                Positioned(
                  top: 75,
                  left: math.max(8, (width - 540) / 2).toDouble(),
                  right: math.max(8, (width - 540) / 2).toDouble(),
                  child: Center(child: _phasePanel(context)),
                )
              else if (phase == ShopPhase.waiting)
                Positioned(
                  top: 76,
                  bottom: 64,
                  right: 8,
                  width: math.min(270, width * 0.42),
                  child: _phasePanel(context),
                )
              else if (phase == ShopPhase.details ||
                  phase == ShopPhase.payment ||
                  phase == ShopPhase.paid ||
                  phase == ShopPhase.preparing ||
                  phase == ShopPhase.ready ||
                  phase == ShopPhase.review)
                Positioned(
                  top: compact ? 56 : 64,
                  bottom: phase == ShopPhase.preparing ? 105 : 54,
                  right: 8,
                  width: math.min(380, width * 0.42),
                  child: phase == ShopPhase.preparing
                      ? SingleChildScrollView(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: _phasePanel(context),
                          ),
                        )
                      : Align(
                          alignment: Alignment.centerRight,
                          child: _phasePanel(context),
                        ),
                ),
              if (phase == ShopPhase.preparing)
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 58,
                  child: _stationNavigation(),
                ),
              if (controller.paidTickets.isNotEmpty &&
                  (phase == ShopPhase.waiting ||
                      phase == ShopPhase.paid ||
                      phase == ShopPhase.preparing))
                Positioned(
                  top: 74,
                  left: 8,
                  bottom: phase == ShopPhase.preparing ? 105 : 63,
                  child: _paidTicketDrawer(),
                ),
              if (phase == ShopPhase.preparing)
                Positioned(
                  top: 132,
                  bottom: 112,
                  left: 210,
                  right: math.min(390, width * 0.41),
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanUpdate: (details) =>
                        widget.onCameraLook?.call(details.delta),
                    child: const Center(
                      child: Text(
                        'GESER UNTUK MENGATUR SUDUT KAMERA',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                        ),
                      ),
                    ),
                  ),
                ),
              if (phase == ShopPhase.preparing ||
                  controller.location == ShopLocation.street)
                Positioned(
                  left: phase == ShopPhase.preparing ? 60 : 12,
                  bottom: phase == ShopPhase.preparing ? 106 : 60,
                  child: _MovementJoystick(
                    onChanged: widget.onMovementChanged ?? (_) {},
                  ),
                ),
              if (controller.location == ShopLocation.street)
                Positioned(
                  top: 72,
                  left: 72,
                  right: 12,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanUpdate: (details) =>
                        widget.onCameraLook?.call(details.delta),
                    child: const Align(
                      alignment: Alignment.topRight,
                      child: Text(
                        'GESER LAYAR UNTUK MENGATUR SUDUT KAMERA',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(left: 8, right: 8, bottom: 3, child: _bottomBar()),
            ],
          );
        },
      ),
    );
  }

  Widget _topBar() {
    final profile = controller.biodata;
    final compact = MediaQuery.sizeOf(context).width < 900;
    final stars = (profile.reputation / 20).round().clamp(0, 5);
    final energy = profile.maxStamina == 0
        ? 0
        : (profile.stamina * 100 / profile.maxStamina).round().clamp(0, 100);
    return Container(
      height: compact ? 49 : 57,
      padding: EdgeInsets.symmetric(horizontal: 9, vertical: compact ? 3 : 5),
      decoration: BoxDecoration(
        color: GameTheme.espresso.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GameTheme.bronze.withValues(alpha: 0.8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => setState(() => _isPaused = !_isPaused),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        controller.formattedTime,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 18 : 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (_isPaused)
                        const Icon(
                          Icons.pause_circle_filled_rounded,
                          color: GameTheme.accentRed,
                          size: 15,
                        ),
                    ],
                  ),
                  Text(
                    'HARI ${profile.dayCount}  •  JAWA',
                    style: TextStyle(
                      color: Color(0xFFE0D4C1),
                      fontSize: compact ? 7 : 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: compact ? 0 : 11),
          if (!compact) ...[
            _topIndicator(
              'REVIEW',
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var index = 0; index < 5; index++)
                    Icon(
                      index < stars ? Icons.star_rounded : Icons.star_outline,
                      color: const Color(0xFFFFD166),
                      size: 13,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _topIndicator(
              'ENERGI $energy%',
              SizedBox(
                width: 52,
                child: LinearProgressIndicator(
                  value: energy / 100,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(4),
                  color: energy > 25
                      ? const Color(0xFFFFD166)
                      : GameTheme.accentRed,
                  backgroundColor: Colors.white24,
                ),
              ),
            ),
            const SizedBox(width: 9),
            _topIndicator(
              'PERINGKAT',
              Text(
                '#${(250000 - profile.cupsSold * 120).clamp(1, 999999)}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 10 : 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
          const Spacer(),
          Flexible(
            flex: 2,
            child: Text(
              profile.businessName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 10 : 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const Spacer(),
          Container(
            width: compact ? 40 : 27,
            height: 31,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: GameTheme.bronze,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              compact
                  ? 'Lv${profile.businessLevel}'
                  : '${profile.businessLevel}',
              style: const TextStyle(
                color: GameTheme.espresso,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ),
          SizedBox(width: compact ? 2 : 5),
          _topIndicator(
            compact ? 'ANTRE' : 'LEVEL KEDAI',
            Text(
              compact
                  ? '${controller.queueCount}/6'
                  : '${controller.queueCount}/6 ANTRE',
              style: const TextStyle(
                color: Color(0xFFE0D4C1),
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: compact ? 5 : 9),
          if (compact)
            Flexible(
              child: _balanceIndicator(
                'CASH',
                GameTheme.formatRupiah(profile.cash),
                const Color(0xFF80D09A),
              ),
            )
          else
            _balanceIndicator(
              'CASH',
              GameTheme.formatRupiah(profile.cash),
              const Color(0xFF80D09A),
            ),
          SizedBox(width: compact ? 0 : 8),
          if (compact)
            Flexible(
              child: _balanceIndicator(
                'QRIS',
                GameTheme.formatRupiah(profile.qrisBalance),
                const Color(0xFF90CAF9),
              ),
            )
          else
            _balanceIndicator(
              'QRIS',
              GameTheme.formatRupiah(profile.qrisBalance),
              const Color(0xFF90CAF9),
            ),
          IconButton(
            tooltip: 'Menu dan pengaturan',
            onPressed: () => _showMenuDialog(context),
            visualDensity: VisualDensity.compact,
            padding: compact ? EdgeInsets.zero : null,
            constraints: compact
                ? const BoxConstraints.tightFor(width: 32, height: 32)
                : null,
            icon: Icon(
              Icons.menu_rounded,
              color: Colors.white,
              size: compact ? 21 : 25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _topIndicator(String title, Widget value) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: Color(0xFFFFE6C2),
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 3),
      value,
    ],
  );

  Widget _balanceIndicator(String title, String value, Color color) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: MediaQuery.sizeOf(context).width < 900 ? 10 : 12,
          fontWeight: FontWeight.w900,
        ),
      ),
      Text(
        title,
        style: TextStyle(
          color: Colors.white70,
          fontSize: MediaQuery.sizeOf(context).width < 900 ? 7 : 8,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  List<Widget> _menuPanels(double panelWidth) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < 900;
    final splitAt = (Stage1Catalog.drinks.length / 2).ceil();
    return [
      Positioned(
        top: 76,
        bottom: 66,
        left: 8,
        width: panelWidth,
        child: _catalogPanel(
          'ESPRESSO & SIGNATURE',
          Stage1Catalog.drinks.take(splitAt).toList(),
        ),
      ),
      Positioned(
        top: 76,
        bottom: 66,
        right: 8,
        width: panelWidth,
        child: _catalogPanel(
          'NON-COFFEE & FAVORIT',
          Stage1Catalog.drinks.skip(splitAt).toList(),
        ),
      ),
      Positioned(
        top: 78,
        left: panelWidth + 18,
        right: panelWidth + 18,
        child: IgnorePointer(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: GameTheme.espresso.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                compact
                    ? 'PILIH KOPI SESUAI CATATAN PELANGGAN'
                    : 'MENU KASIR  •  PILIH KOPI SESUAI CATATAN PELANGGAN',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _catalogPanel(String title, List<DrinkMenuItem> drinks) {
    final order = controller.order!;
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: const Color(0xD92B211A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GameTheme.bronze.withValues(alpha: 0.8)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
            decoration: BoxDecoration(
              color: GameTheme.espresso,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFFE6C2),
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Expanded(
            child: ListView.separated(
              itemCount: drinks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 5),
              itemBuilder: (context, index) {
                final drink = drinks[index];
                final requested = drink.id == order.drink.id;
                return Material(
                  color: requested
                      ? GameTheme.forest.withValues(alpha: 0.82)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    onTap: () => controller.selectMenuItem(drink),
                    borderRadius: BorderRadius.circular(9),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 29,
                            height: 29,
                            decoration: BoxDecoration(
                              color: drink.badgeColor,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Icon(
                              drink.icon,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  drink.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  GameTheme.formatRupiah(drink.price),
                                  style: const TextStyle(
                                    color: Color(0xFFD8CBB7),
                                    fontSize: 9,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (requested)
                            const Icon(
                              Icons.assignment_turned_in_rounded,
                              color: Color(0xFFFFD166),
                              size: 15,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _phasePanel(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: ConstrainedBox(
        key: ValueKey(controller.phase),
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 350),
        child: switch (controller.phase) {
          ShopPhase.closed => _statusCard(
            Icons.store_mall_directory_rounded,
            'Kedai sedang tutup',
            'Buka kedai untuk menyambut pelanggan.',
            FilledButton.icon(
              onPressed: widget.onToggleOpen,
              icon: const Icon(Icons.storefront_rounded),
              label: const Text('Buka kedai'),
            ),
          ),
          ShopPhase.waiting => _waitingCard(),
          ShopPhase.takingOrder => const SizedBox.shrink(),
          ShopPhase.details => _detailCard(),
          ShopPhase.payment => _paymentCard(),
          ShopPhase.paid => _paidCard(),
          ShopPhase.preparing => _preparingCard(),
          ShopPhase.ready => _pickupCard(),
          ShopPhase.review => _reviewCard(),
        },
      ),
    );
  }

  Widget _waitingCard() {
    final order = controller.order;
    if (order == null) {
      return _statusCard(
        Icons.hourglass_bottom_rounded,
        'Menunggu pelanggan',
        'Pelanggan baru datang secara berkala. '
            'Antrean saat ini: ${controller.queueCount}.',
        null,
      );
    }
    return _statusCard(
      Icons.record_voice_over_rounded,
      '${order.customerName} datang',
      'Terima pesanan untuk membuka catatan.',
      FilledButton.icon(
        onPressed: controller.acceptCustomer,
        icon: const Icon(Icons.point_of_sale_rounded),
        label: const Text('Terima pesanan'),
      ),
    );
  }

  Widget _statusCard(
    IconData icon,
    String title,
    String message,
    Widget? action,
  ) {
    final compact = MediaQuery.sizeOf(context).width < 900;
    return _panel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: GameTheme.forest, size: 30),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: GameTheme.textDark,
              fontSize: compact ? 14 : 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: GameTheme.textMuted, fontSize: 12),
          ),
          if (action != null) ...[const SizedBox(height: 8), action],
        ],
      ),
    );
  }

  Widget _detailCard() {
    final drink = controller.selectedDrink!;
    final draft = controller.selectedCustomization;
    final compact = MediaQuery.sizeOf(context).width < 900;
    return _panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 9 : 13,
              compact ? 4 : 7,
              7,
              compact ? 1 : 4,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tune_rounded,
                  color: GameTheme.forest,
                  size: compact ? 19 : 24,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Detail Kopi',
                    style: TextStyle(
                      color: GameTheme.textDark,
                      fontSize: compact ? 14 : 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Kembali ke menu kopi',
                  onPressed: controller.backToMenu,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                compact ? 8 : 12,
                4,
                compact ? 8 : 12,
                6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    drink.name,
                    style: TextStyle(
                      color: GameTheme.forest,
                      fontSize: compact ? 11 : 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (drink.usesEspresso)
                    _choiceGroup('Shot espresso', [
                      for (final value in [1, 2])
                        _choiceChip(
                          value == 1
                              ? 'Single shot'
                              : 'Double shot (+Rp 8.000)',
                          draft.shots == value,
                          () => _updateDraft(shots: value),
                        ),
                    ]),
                  if (drink.usesEspresso)
                    _choiceGroup('Jenis & asal biji kopi', [
                      for (final bean in CoffeeBean.values)
                        _choiceChip(
                          '${bean.label} (+Rp ${_shortPrice(bean.priceExtra)})',
                          draft.beans == bean,
                          () => _updateDraft(beans: bean),
                        ),
                    ]),
                  if (drink.usesSyrup)
                    _choiceGroup('Jenis sirup', [
                      for (final syrup in SyrupType.values)
                        _choiceChip(
                          syrup.basePrice == 0
                              ? syrup.label
                              : '${syrup.label} (+Rp ${_shortPrice(syrup.basePrice)})',
                          draft.syrup == syrup,
                          () => _updateDraft(
                            syrup: syrup,
                            syrupPumps: syrup == SyrupType.none ? 0 : null,
                            clearSyrupPumps: syrup != SyrupType.none,
                          ),
                        ),
                    ]),
                  if (drink.usesSyrup &&
                      draft.syrup != null &&
                      draft.syrup != SyrupType.none)
                    _choiceGroup('Takaran sirup (pump)', [
                      for (final value in [1, 2, 3])
                        _choiceChip(
                          '$value pump',
                          draft.syrupPumps == value,
                          () => _updateDraft(syrupPumps: value),
                        ),
                    ]),
                  if (drink.usesMilk)
                    _choiceGroup('Pilihan susu', [
                      for (final milk in MilkType.values)
                        _choiceChip(
                          milk.label,
                          draft.milk == milk,
                          () => _updateDraft(
                            milk: milk,
                            clearMilkTemperature: true,
                          ),
                        ),
                    ]),
                  if (drink.usesMilk &&
                      draft.milk != null &&
                      draft.milk != MilkType.none)
                    _choiceGroup('Target suhu susu', [
                      for (final value in [60, 65, 70])
                        _choiceChip(
                          '$value°C',
                          draft.milkTemperatureC == value,
                          () => _updateDraft(milkTemperatureC: value),
                        ),
                    ]),
                  _choiceGroup('Takaran gula', [
                    for (final value in [0, 1, 2, 3])
                      _choiceChip(
                        '$value pump',
                        draft.sugarPumps == value,
                        () => _updateDraft(sugarPumps: value),
                      ),
                  ]),
                  if (drink.usesIce)
                    _choiceGroup('Takaran es batu', [
                      for (final ice in IceLevel.values)
                        _choiceChip(
                          ice.label,
                          draft.ice == ice,
                          () => _updateDraft(ice: ice),
                        ),
                    ]),
                  if (controller.availableProducts.any(
                    (product) =>
                        (controller.productInventory[product.id] ?? 0) > 0,
                  ))
                    _choiceGroup('Tambahan etalase (sesuai permintaan)', [
                      _choiceChip(
                        'Tanpa tambahan',
                        controller.selectedAddOn == null,
                        () => controller.setAddOn(null),
                      ),
                      for (final product in controller.availableProducts)
                        if ((controller.productInventory[product.id] ?? 0) > 0)
                          _choiceChip(
                            '${product.name} (+Rp ${_shortPrice(product.price)})',
                            controller.selectedAddOn?.id == product.id,
                            () => controller.setAddOn(product),
                          ),
                    ]),
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              compact ? 8 : 12,
              compact ? 4 : 6,
              compact ? 8 : 12,
              compact ? 4 : 7,
            ),
            decoration: const BoxDecoration(
              color: GameTheme.cream,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: compact
                ? Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'TOTAL HARGA',
                              style: TextStyle(
                                color: GameTheme.textMuted,
                                fontSize: 7,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              GameTheme.formatRupiah(controller.estimatedTotal),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: GameTheme.forest,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.icon(
                        onPressed: draft.isCompleteFor(drink)
                            ? controller.printInvoice
                            : null,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.receipt_long_rounded, size: 14),
                        label: const Text(
                          'Cetak',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'TOTAL HARGA',
                              style: TextStyle(
                                color: GameTheme.textMuted,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              GameTheme.formatRupiah(controller.estimatedTotal),
                              style: const TextStyle(
                                color: GameTheme.forest,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: controller.backToMenu,
                        child: const Text('Batal'),
                      ),
                      FilledButton.icon(
                        onPressed: draft.isCompleteFor(drink)
                            ? controller.printInvoice
                            : null,
                        icon: const Icon(Icons.receipt_long_rounded, size: 17),
                        label: const Text('Cetak invoice'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  void _updateDraft({
    int? shots,
    CoffeeBean? beans,
    SyrupType? syrup,
    int? syrupPumps,
    bool clearSyrupPumps = false,
    MilkType? milk,
    int? milkTemperatureC,
    bool clearMilkTemperature = false,
    IceLevel? ice,
    int? sugarPumps,
  }) {
    final old = controller.selectedCustomization;
    controller.setCustomization(
      DrinkCustomization(
        shots: shots ?? old.shots,
        beans: beans ?? old.beans,
        syrup: syrup ?? old.syrup,
        syrupPumps: clearSyrupPumps ? null : syrupPumps ?? old.syrupPumps,
        milk: milk ?? old.milk,
        milkTemperatureC: clearMilkTemperature
            ? null
            : milkTemperatureC ?? old.milkTemperatureC,
        ice: ice ?? old.ice,
        sugarPumps: sugarPumps ?? old.sugarPumps,
      ),
    );
  }

  Widget _paymentCard() {
    final order = controller.order!;
    final compact = MediaQuery.sizeOf(context).width < 900;
    return _panel(
      padding: EdgeInsets.all(compact ? 8 : 12),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.payments_rounded,
              color: GameTheme.forest,
              size: compact ? 22 : 27,
            ),
            Text(
              'Pembayaran & invoice',
              style: TextStyle(
                color: GameTheme.textDark,
                fontSize: compact ? 14 : 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              '${order.customerName} • ${controller.selectedDrink!.name}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: GameTheme.textMuted,
                fontSize: compact ? 9 : 11,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Pelanggan memilih ${order.paymentMethod.label}. Pilih manual:',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: GameTheme.textMuted,
                fontSize: compact ? 9 : 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: compact ? 3 : 6),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              children: [
                for (final method in PaymentMethod.values)
                  ChoiceChip(
                    avatar: Icon(_paymentIcon(method), size: 15),
                    label: Text(
                      method.label,
                      style: TextStyle(fontSize: compact ? 9 : 12),
                    ),
                    selected: controller.selectedPayment == method,
                    onSelected: (_) => controller.selectPayment(method),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
              ],
            ),
            SizedBox(height: compact ? 3 : 6),
            Text(
              'Invoice ${controller.invoiceId}  •  ${GameTheme.formatRupiah(controller.invoiceTotal)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: GameTheme.forest,
                fontSize: compact ? 11 : 14,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: compact ? 3 : 5),
            FilledButton.icon(
              onPressed: controller.confirmPayment,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 10 : 16,
                  vertical: compact ? 6 : 8,
                ),
              ),
              icon: const Icon(Icons.verified_rounded, size: 17),
              label: Text(
                compact ? 'Konfirmasi' : 'Konfirmasi pembayaran',
                style: TextStyle(fontSize: compact ? 11 : 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paidCard() {
    final ticket = controller.activeTicket!;
    final compact = MediaQuery.sizeOf(context).width < 900;
    return _panel(
      padding: EdgeInsets.all(compact ? 8 : 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.receipt_long_rounded,
            color: GameTheme.forest,
            size: compact ? 22 : 29,
          ),
          Text(
            'Invoice tercetak',
            style: TextStyle(
              color: GameTheme.textDark,
              fontSize: compact ? 14 : 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            '${ticket.order.customerName} • ${ticket.drink.name} • '
            '${GameTheme.formatRupiah(ticket.total)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: GameTheme.textMuted,
              fontSize: compact ? 9 : 10,
            ),
          ),
          SizedBox(height: compact ? 4 : 8),
          FilledButton.icon(
            onPressed: controller.startPreparing,
            icon: const Icon(Icons.coffee_maker_rounded),
            label: Text(compact ? 'Buat kopi' : 'Buat kopi sekarang'),
          ),
          TextButton.icon(
            onPressed: controller.acceptNextCustomer,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(
              compact ? 'Antrean berikutnya' : 'Terima pesanan baru dulu',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _preparingCard() {
    final order = controller.order!;
    final step = controller.currentStep;
    return _panel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1C9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'INVOICE ${controller.invoiceId}  •  ${order.customerName}  •  '
              '${GameTheme.formatRupiah(controller.invoiceTotal)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: GameTheme.textDark,
                fontSize: 9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1C9),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              'CATATAN: ${order.orderNote}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: GameTheme.textDark,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            step?.label ?? 'Pilih cara penyajian',
            style: const TextStyle(
              color: GameTheme.forest,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            step == null
                ? 'Akhirnya, serahkan minuman ke meja pickup.'
                : 'Stasiun: ${step.stationLabel}  •  '
                      '${controller.stepProgressLabel}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: GameTheme.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          if (step == null &&
              controller.activeStation != CoffeeStation.finishing)
            _actionChip(
              'Pindah ke area finishing',
              () => controller.selectStation(CoffeeStation.finishing),
              icon: Icons.arrow_forward_rounded,
            )
          else if (step == null)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 7,
              children: [
                for (final style in ServingStyle.values)
                  FilledButton.tonalIcon(
                    onPressed: () => controller.selectServing(style),
                    icon: Icon(
                      style == ServingStyle.dineIn
                          ? Icons.coffee_rounded
                          : Icons.takeout_dining_rounded,
                    ),
                    label: Text(style.label),
                  ),
              ],
            )
          else
            _preparationActions(step),
          const SizedBox(height: 4),
          Text(
            controller.feedback,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: controller.feedback.startsWith('Pelanggan:')
                  ? GameTheme.accentRed
                  : GameTheme.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _preparationActions(RecipeStep step) {
    final requiredStation = controller.stationForStep(step);
    if (controller.activeStation != requiredStation) {
      return _actionChip(
        'Pindah ke ${requiredStation.label}',
        () => controller.selectStation(requiredStation),
        icon: Icons.arrow_forward_rounded,
      );
    }

    final List<Widget> options = switch (step) {
      RecipeStep.beans => [
        for (final bean in CoffeeBean.values)
          _actionChip(
            bean.label,
            () => controller.performStep(step, beans: bean),
          ),
      ],
      RecipeStep.espresso => [
        for (final shots in [1, 2])
          _actionChip(
            shots == 1 ? 'Single shot' : 'Double shot',
            () => controller.performStep(step, shots: shots),
          ),
      ],
      RecipeStep.syrup => _syrupStepActions(step),
      RecipeStep.steam => _milkStepActions(step),
      RecipeStep.sugar => [
        for (final pumps in [0, 1, 2, 3])
          _actionChip(
            '$pumps pump',
            () => controller.performStep(step, sugarPumps: pumps),
          ),
      ],
      RecipeStep.ice => [
        for (final level in IceLevel.values)
          _actionChip(
            level.label,
            () => controller.performStep(step, ice: level),
          ),
      ],
      RecipeStep.mixing => [
        _actionChip(
          'Aduk sampai rata',
          () => controller.performStep(step),
          icon: Icons.sync_rounded,
        ),
      ],
    };

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 5,
      runSpacing: 3,
      children: options,
    );
  }

  List<Widget> _syrupStepActions(RecipeStep step) {
    final selectedSyrup = _selectedSyrupForStep;
    if (selectedSyrup == null) {
      return [
        for (final syrup in SyrupType.values)
          if (syrup != SyrupType.none)
            _actionChip(
              syrup.label,
              () => setState(() => _selectedSyrupForStep = syrup),
            ),
      ];
    }

    return [
      _actionChip(
        'Ganti jenis sirup',
        () => setState(() => _selectedSyrupForStep = null),
        icon: Icons.arrow_back_rounded,
      ),
      for (final pumps in [1, 2, 3])
        _actionChip('$pumps pump ${selectedSyrup.label}', () {
          final succeeded = controller.performStep(
            step,
            syrup: selectedSyrup,
            syrupPumps: pumps,
          );
          if (succeeded) setState(() => _selectedSyrupForStep = null);
        }),
    ];
  }

  List<Widget> _milkStepActions(RecipeStep step) {
    final selectedMilk = _selectedMilkForStep;
    if (selectedMilk == null) {
      return [
        for (final milk in [MilkType.dairy, MilkType.oat])
          _actionChip(
            milk.label,
            () => setState(() => _selectedMilkForStep = milk),
          ),
      ];
    }

    return [
      _actionChip(
        'Ganti susu',
        () => setState(() => _selectedMilkForStep = null),
        icon: Icons.arrow_back_rounded,
      ),
      for (final temperature in [60, 65, 70])
        _actionChip('${selectedMilk.label} · $temperature°C', () {
          final succeeded = controller.performStep(
            step,
            milk: selectedMilk,
            milkTemperatureC: temperature,
          );
          if (succeeded) setState(() => _selectedMilkForStep = null);
        }),
    ];
  }

  Widget _pickupCard() {
    final order = controller.order!;
    return _statusCard(
      Icons.room_service_rounded,
      'Pesanan ${order.customerName} siap',
      'Minuman sudah di meja pickup. Pelanggan akan berjalan mengambilnya otomatis.',
      FilledButton.icon(
        onPressed: controller.pickupCalled ? null : controller.callCustomer,
        icon: const Icon(Icons.campaign_rounded),
        label: Text('Panggil ${order.customerName}'),
      ),
    );
  }

  Widget _reviewCard() {
    final review = controller.lastReview!;
    final order = controller.order!;
    return _panel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${order.customerName} • Ulasan Google Maps',
            style: const TextStyle(
              color: GameTheme.textDark,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var index = 0; index < 3; index++)
                Icon(
                  index < review.stars
                      ? Icons.star_rounded
                      : Icons.star_outline,
                  color: const Color(0xFFD3A339),
                  size: 27,
                ),
            ],
          ),
          Text(
            '“${review.response}”',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: GameTheme.textMuted,
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
          Text(
            'Waktu layanan ${review.serviceMinutes} menit • ${review.mistakes} koreksi',
            style: const TextStyle(
              color: GameTheme.textMuted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: controller.nextCustomer,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              controller.biodata.isOpen ? 'Lanjutkan shift' : 'Akhiri shift',
            ),
          ),
        ],
      ),
    );
  }

  Widget _stationNavigation() => Container(
    height: 43,
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    decoration: BoxDecoration(
      color: GameTheme.espresso.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: GameTheme.bronze.withValues(alpha: 0.8)),
    ),
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        for (final station in CoffeeStation.values)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: TextButton(
              onPressed: () => controller.selectStation(station),
              style: TextButton.styleFrom(
                backgroundColor: controller.activeStation == station
                    ? GameTheme.forestLight
                    : Colors.transparent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 9),
                minimumSize: const Size(54, 35),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                station.label,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _paidTicketDrawer() => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    width: _ticketPanelOpen ? 184 : 46,
    decoration: BoxDecoration(
      color: GameTheme.espresso.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: GameTheme.bronze.withValues(alpha: 0.8)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IconButton(
          tooltip: 'Daftar pesanan',
          onPressed: () => setState(() => _ticketPanelOpen = !_ticketPanelOpen),
          icon: Icon(
            _ticketPanelOpen
                ? Icons.chevron_left_rounded
                : Icons.chat_bubble_outline_rounded,
            color: const Color(0xFFFFD166),
          ),
        ),
        if (_ticketPanelOpen) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'TIKET DIBAYAR',
              style: TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(5),
              children: [
                for (final ticket in controller.paidTickets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Material(
                      color: controller.activeTicket == ticket
                          ? GameTheme.forestLight
                          : Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _selectedSyrupForStep = null;
                            _selectedMilkForStep = null;
                          });
                          controller.startPaidTicket(ticket);
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ticket.order.customerName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                ticket.drink.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    ),
  );

  Widget _bottomBar() {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final expandedWidth = (screenWidth - 64).clamp(46.0, 560.0).toDouble();
    return SizedBox(
      height: 51,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 49,
            height: 49,
            decoration: BoxDecoration(
              color: GameTheme.espresso.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: GameTheme.bronze.withValues(alpha: 0.8),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: _utilityButton(
              Icons.smartphone_rounded,
              'HP',
              () => _showPhoneDialog(context),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            width: _utilityBarExpanded ? expandedWidth : 48,
            height: 49,
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
            decoration: BoxDecoration(
              color: GameTheme.espresso.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: GameTheme.bronze.withValues(alpha: 0.8),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: _utilityBarExpanded
                ? Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          reverse: true,
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _utilityButton(
                                Icons.logout_rounded,
                                'Keluar',
                                widget.onBackPressed,
                              ),
                              _utilityButton(
                                Icons.campaign_rounded,
                                '${controller.promotionDaysRemaining} hari',
                                () => _showPromotionDialog(context),
                                badge: controller.promotionDaysRemaining
                                    .toString(),
                              ),
                              _utilityButton(
                                Icons.inventory_2_rounded,
                                'Stok',
                                () => _showStockDialog(context),
                              ),
                              _utilityButton(
                                Icons.storefront_rounded,
                                'Mart',
                                () => _showMartDialog(context),
                              ),
                              _utilityButton(
                                Icons.upgrade_rounded,
                                'Upgrade',
                                () => _showUpgradeDialog(context),
                              ),
                              _utilityButton(
                                Icons.school_rounded,
                                'Skills',
                                () => _showSkillsDialog(context),
                              ),
                              _utilityButton(
                                Icons.menu_book_rounded,
                                'Menu',
                                () => _showMenuDialog(context),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _utilityBarToggle(Icons.chevron_right_rounded, false),
                    ],
                  )
                : _utilityBarToggle(Icons.chevron_left_rounded, true),
          ),
        ],
      ),
    );
  }

  Widget _utilityBarToggle(IconData icon, bool expand) => IconButton(
    tooltip: expand ? 'Tampilkan menu' : 'Sembunyikan menu',
    visualDensity: VisualDensity.compact,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 40, height: 44),
    onPressed: () => setState(() => _utilityBarExpanded = expand),
    icon: Icon(icon, color: Colors.white, size: 23),
  );

  Widget _utilityButton(
    IconData icon,
    String label,
    VoidCallback onPressed, {
    String? badge,
  }) => SizedBox(
    width: 64,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: const Color(0xFFFFD166), size: 20),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (badge != null)
            Positioned(
              top: 0,
              right: 11,
              child: Container(
                width: 14,
                height: 14,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: GameTheme.accentRed,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _panel({required Widget child, EdgeInsets? padding}) => Container(
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: GameTheme.paper.withValues(alpha: 0.97),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: GameTheme.bronze, width: 1.7),
      boxShadow: const [
        BoxShadow(
          color: Color(0x55000000),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );

  Widget _choiceGroup(String title, List<Widget> chips) => Padding(
    padding: EdgeInsets.only(
      top: MediaQuery.sizeOf(context).width < 900 ? 4 : 7,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: GameTheme.textDark,
            fontSize: MediaQuery.sizeOf(context).width < 900 ? 9 : 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Wrap(spacing: 4, runSpacing: 3, children: chips),
      ],
    ),
  );

  Widget _choiceChip(String label, bool selected, VoidCallback onTap) =>
      ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            fontSize: MediaQuery.sizeOf(context).width < 900 ? 9 : 10,
          ),
        ),
        selected: selected,
        onSelected: (_) => onTap(),
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );

  Widget _actionChip(String label, VoidCallback onTap, {IconData? icon}) =>
      ActionChip(
        avatar: icon == null ? null : Icon(icon, size: 15),
        label: Text(label, style: const TextStyle(fontSize: 9)),
        onPressed: () {
          unawaited(SystemSound.play(SystemSoundType.click));
          onTap();
        },
        visualDensity: VisualDensity.compact,
      );

  String _shortPrice(int price) =>
      price >= 1000 ? '${price ~/ 1000}.000' : '$price';

  IconData _paymentIcon(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => Icons.payments_rounded,
    PaymentMethod.qris => Icons.qr_code_2_rounded,
    PaymentMethod.debit => Icons.credit_card_rounded,
  };

  void _showPromotionDialog(BuildContext context) {
    _showUtilityDialog(
      context,
      'Promotion & event',
      AnimatedBuilder(
        animation: controller,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.campaign_rounded,
              color: GameTheme.forest,
              size: 35,
            ),
            Text(
              'Promo aktif ${controller.promotionDaysRemaining} hari lagi',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const Text(
              'Promo berganti otomatis mengikuti waktu dan hari kedai.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                controller.activatePromotion();
                Navigator.pop(context);
              },
              child: const Text('Aktifkan promo 2 hari'),
            ),
          ],
        ),
      ),
    );
  }

  void _showStockDialog(BuildContext context) {
    _showUtilityDialog(
      context,
      'Stok bahan & perlengkapan',
      AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in StockItem.values)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.inventory_2_rounded),
                  title: Text(item.label),
                  subtitle: Text('Tersedia ${controller.stock[item] ?? 0}'),
                  trailing: IconButton(
                    tooltip: 'Beli 10',
                    onPressed: () => controller.purchaseStock(item),
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMartDialog(BuildContext context) {
    _showUtilityDialog(
      context,
      'Mart • tumbler & bakery',
      AnimatedBuilder(
        animation: controller,
        builder: (context, _) => SizedBox(
          width: 440,
          height: 290,
          child: ListView(
            children: [
              for (final product in ShopSimulationController.shopProducts)
                ListTile(
                  leading: Icon(product.icon, color: GameTheme.forest),
                  title: Text(product.name),
                  subtitle: Text(
                    '${product.category} • Level ${product.requiredLevel} '
                    '• Skill ${product.requiredSkill} • Stok '
                    '${controller.productInventory[product.id] ?? 0}',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed:
                        controller.biodata.level >= product.requiredLevel &&
                            controller.coffeeSkillLevel >= product.requiredSkill
                        ? () => controller.purchaseShopProduct(product)
                        : null,
                    child: Text(GameTheme.formatRupiah(product.cost)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showUpgradeDialog(BuildContext context) {
    _showUtilityDialog(
      context,
      'Upgrade coffee shop',
      AnimatedBuilder(
        animation: controller,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.upgrade_rounded,
              color: GameTheme.forest,
              size: 35,
            ),
            Text('Level toko ${controller.biodata.businessLevel}'),
            Text('Skill kopi ${controller.coffeeSkillLevel}'),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: controller.upgradeShop,
              icon: const Icon(Icons.storefront_rounded),
              label: const Text('Upgrade level toko'),
            ),
            const SizedBox(height: 4),
            FilledButton.tonalIcon(
              onPressed: controller.upgradeCoffeeSkill,
              icon: const Icon(Icons.coffee_maker_rounded),
              label: const Text('Upgrade skill barista'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSkillsDialog(BuildContext context) {
    _showUtilityDialog(
      context,
      'Skills barista',
      AnimatedBuilder(
        animation: controller,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.school_rounded, color: GameTheme.forest, size: 35),
            Text('Skill racik kopi level ${controller.coffeeSkillLevel}'),
            const Text(
              'Tingkatkan skill untuk membuka menu bakery dan merchandise.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: controller.upgradeCoffeeSkill,
              child: const Text('Latih skill'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPhoneDialog(BuildContext context) {
    const apps = [
      ('Review', Icons.star_rate_rounded),
      ('Mart', Icons.storefront_rounded),
      ('Stok', Icons.inventory_2_rounded),
      ('Skills', Icons.school_rounded),
      ('Peta', Icons.map_rounded),
      ('Side Job', Icons.hiking_rounded),
      ('Misi', Icons.flag_rounded),
      ('Kalender', Icons.calendar_month_rounded),
      ('Laporan', Icons.bar_chart_rounded),
    ];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.9,
          ),
          child: SingleChildScrollView(
            child: Container(
              width: 290,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF202923),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: GameTheme.bronze, width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white38,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    controller.formattedTime,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'APLIKASI KEDAI',
                    style: TextStyle(
                      color: Color(0xFFE0D4C1),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 8,
                    children: [
                      for (final app in apps)
                        InkWell(
                          onTap: () {
                            Navigator.pop(dialogContext);
                            switch (app.$1) {
                              case 'Mart':
                                _showMartDialog(context);
                              case 'Stok':
                                _showStockDialog(context);
                              case 'Skills':
                                _showSkillsDialog(context);
                              case 'Peta':
                                _showMapDialog(context);
                              case 'Side Job':
                                SideJobsDialog.show(context, controller);
                              case 'Misi':
                                _showUtilityDialog(
                                  context,
                                  'Quest & Mission',
                                  const Text(
                                    'Quest dan misi lingkungan akan segera hadir.',
                                    textAlign: TextAlign.center,
                                  ),
                                );
                              default:
                                _showMenuDialog(context);
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAF1E8),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  app.$2,
                                  color: GameTheme.forest,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                app.$1,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  IconButton(
                    tooltip: 'Tutup smartphone',
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(
                      Icons.radio_button_unchecked_rounded,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showMapDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: GameTheme.paper,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final isOutside = controller.location == ShopLocation.street;
            final nextLocation = isOutside
                ? ShopLocation.coffeeShop
                : ShopLocation.street;
            final screenSize = MediaQuery.sizeOf(dialogContext);
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.min(440, screenSize.width - 32),
                maxHeight: screenSize.height - 24,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Peta lingkungan',
                      style: TextStyle(
                        color: GameTheme.textDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 6,
                              children: [
                                ChoiceChip(
                                  label: const Text('Dalam kedai'),
                                  selected: !isOutside,
                                  onSelected: (_) => controller.moveToLocation(
                                    ShopLocation.coffeeShop,
                                  ),
                                ),
                                ChoiceChip(
                                  label: const Text('Ruko & jalan'),
                                  selected: isOutside,
                                  onSelected: (_) => controller.moveToLocation(
                                    ShopLocation.street,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE7E0D3),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: GameTheme.bronze),
                              ),
                              child: isOutside
                                  ? _streetMap()
                                  : _coffeeShopMap(),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isOutside
                                  ? 'Ruko lain akan dibuka melalui quest & mission.'
                                  : 'Jelajahi area kasir, barista, dan pickup.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: GameTheme.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            if (isOutside) ...[
                              const SizedBox(height: 6),
                              const Text(
                                'Quest & mission segera hadir.',
                                style: TextStyle(
                                  color: GameTheme.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () =>
                            controller.moveToLocation(nextLocation),
                        icon: Icon(
                          isOutside
                              ? Icons.storefront_rounded
                              : Icons.directions_walk_rounded,
                        ),
                        label: Text(
                          isOutside
                              ? 'Masuk coffee shop'
                              : 'Jalan ke luar ruko',
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Tutup peta'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _coffeeShopMap() => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: _mapTile(
              Icons.point_of_sale_rounded,
              'Kasir',
              GameTheme.forest,
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, color: GameTheme.textMuted),
          Expanded(
            child: _mapTile(
              Icons.coffee_maker_rounded,
              'Barista',
              GameTheme.bronze,
            ),
          ),
        ],
      ),
      const SizedBox(height: 7),
      Row(
        children: [
          Expanded(
            child: _mapTile(
              Icons.chair_alt_rounded,
              'Area duduk',
              const Color(0xFF8A6448),
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, color: GameTheme.textMuted),
          Expanded(
            child: _mapTile(
              Icons.coffee_rounded,
              'Pickup',
              const Color(0xFF52765F),
            ),
          ),
        ],
      ),
      const SizedBox(height: 7),
      _mapTile(
        Icons.door_front_door_rounded,
        'Pintu menuju jalan ruko',
        const Color(0xFF6D503B),
      ),
    ],
  );

  Widget _streetMap() => Column(
    children: [
      const Text(
        'DERETAN RUKO DEPAN',
        style: TextStyle(
          color: GameTheme.textDark,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          for (var index = 0; index < 3; index++) ...[
            if (index > 0)
              const Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: GameTheme.textMuted,
              ),
            Expanded(
              child: _mapTile(
                index == 1
                    ? Icons.local_cafe_rounded
                    : Icons.store_mall_directory_rounded,
                index == 1 ? 'Coffee Shop' : 'Ruko Soon',
                index == 1 ? GameTheme.forest : const Color(0xFF8A7865),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 5),
      _mapTile(
        Icons.directions_walk_rounded,
        'Jalan setapak penghubung',
        const Color(0xFF6A6B65),
      ),
      const SizedBox(height: 5),
      const Text(
        'DERETAN RUKO BELAKANG',
        style: TextStyle(
          color: GameTheme.textDark,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          for (var index = 0; index < 3; index++) ...[
            if (index > 0)
              const Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: GameTheme.textMuted,
              ),
            Expanded(
              child: _mapTile(
                Icons.store_mall_directory_rounded,
                'Ruko Soon',
                const Color(0xFF8A7865),
              ),
            ),
          ],
        ],
      ),
    ],
  );

  Widget _mapTile(IconData icon, String label, Color color) => Container(
    constraints: const BoxConstraints(minHeight: 54),
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: color.withValues(alpha: 0.55)),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: GameTheme.textDark,
            fontSize: 9,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  void _showMenuDialog(BuildContext context) {
    _showUtilityDialog(
      context,
      'Menu & pengaturan',
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.pause_circle_outline_rounded),
            title: Text(_isPaused ? 'Lanjutkan waktu' : 'Jeda waktu'),
            onTap: () {
              setState(() => _isPaused = !_isPaused);
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.volume_up_rounded),
            title: const Text('Audio'),
            subtitle: const Text('Efek audio belum diaktifkan'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.exit_to_app_rounded),
            title: const Text('Keluar dari kedai'),
            onTap: () {
              Navigator.pop(context);
              widget.onBackPressed();
            },
          ),
        ],
      ),
    );
  }

  void _showUtilityDialog(BuildContext context, String title, Widget content) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: GameTheme.paper,
        title: Text(
          title,
          style: const TextStyle(
            color: GameTheme.textDark,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.62,
          ),
          child: SingleChildScrollView(child: content),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _MovementJoystick extends StatefulWidget {
  final ValueChanged<Offset> onChanged;

  const _MovementJoystick({required this.onChanged});

  @override
  State<_MovementJoystick> createState() => _MovementJoystickState();
}

class _MovementJoystickState extends State<_MovementJoystick> {
  static const double _size = 86;
  static const double _thumbRadius = 13;
  static const double _travel = 25;
  Offset _input = Offset.zero;

  void _updateInput(Offset position) {
    final delta = position - const Offset(_size / 2, _size / 2);
    final length = math.sqrt(delta.dx * delta.dx + delta.dy * delta.dy);
    final normalized = length <= _travel ? delta / _travel : delta / length;
    setState(() => _input = normalized);
    widget.onChanged(normalized);
  }

  void _stop() {
    setState(() => _input = Offset.zero);
    widget.onChanged(Offset.zero);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const ValueKey('movement-joystick'),
    onPanDown: (details) => _updateInput(details.localPosition),
    onPanUpdate: (details) => _updateInput(details.localPosition),
    onPanEnd: (_) => _stop(),
    onPanCancel: _stop,
    child: SizedBox(
      width: _size,
      height: _size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xB3222A26),
          shape: BoxShape.circle,
          border: Border.all(color: GameTheme.bronze, width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x55000000), blurRadius: 8, spreadRadius: 1),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.gamepad_rounded, color: Colors.white24, size: 37),
            Transform.translate(
              offset: _input * _travel,
              child: Container(
                width: _thumbRadius * 2,
                height: _thumbRadius * 2,
                decoration: BoxDecoration(
                  color: const Color(0xFFE6D6B8),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF344A3C), width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
