import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/shop_simulation_controller.dart';
import '../../theme/game_theme.dart';

enum _SideJob { fishing, fruitHarvest }

enum _FishingPhase { idle, waiting, bite, hookWindow, reeling, caught, escaped }

class SideJobsDialog extends StatefulWidget {
  final ShopSimulationController controller;

  const SideJobsDialog({super.key, required this.controller});

  static Future<void> show(
    BuildContext context,
    ShopSimulationController controller,
  ) => showDialog<void>(
    context: context,
    builder: (_) => SideJobsDialog(controller: controller),
  );

  @override
  State<SideJobsDialog> createState() => _SideJobsDialogState();
}

class _SideJobsDialogState extends State<SideJobsDialog> {
  final Random _random = Random();
  Timer? _timer;
  _SideJob _selectedJob = _SideJob.fishing;
  _FishingPhase _fishingPhase = _FishingPhase.idle;
  double _baitDelay = 0;
  double _pulseElapsed = 0;
  double _hookWindow = 0;
  double _pullProgress = 0;
  double _tension = 0;
  double _directionChangeIn = 0;
  double _timingPosition = 0;
  double _chopProgress = 0;
  bool _isReeling = false;
  bool _isChopping = false;
  int _remainingVibrations = 0;
  int _fishDirection = 1;
  int _reelDirection = 0;
  int _lastHapticSecond = -1;
  int _chopYield = 0;
  String _fishName = 'Ikan nila';
  String _fishRarity = 'Common';
  double _fishWeight = 0;
  String? _jobMessage;

  ShopSimulationController get controller => widget.controller;
  bool get _isOutside => controller.location == ShopLocation.street;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startFishing() {
    if (!_isOutside) return;
    if (_fishingPhase == _FishingPhase.reeling) return;
    setState(() {
      _jobMessage = null;
      _fishName = _chooseFish();
      _fishWeight = _chooseWeight();
      _fishingPhase = _FishingPhase.waiting;
      _baitDelay = 4 + _random.nextDouble() * 4;
      _remainingVibrations = 0;
      _hookWindow = 0;
      _pullProgress = 0;
      _tension = 0.12;
      _isReeling = false;
    });
    _ensureTicker();
  }

  String _chooseFish() {
    final roll = _random.nextInt(100);
    if (roll < 3) {
      _fishRarity = 'Legendary';
      return const ['Arwana emas', 'Koi bintang', 'Lele raksasa'][_random
          .nextInt(3)];
    }
    if (roll < 15) {
      _fishRarity = 'Special';
      return const ['Gurame mutiara', 'Patin perak', 'Bawal merah'][_random
          .nextInt(3)];
    }
    if (roll < 40) {
      _fishRarity = 'Rare';
      return const ['Ikan mas', 'Nila biru', 'Gabus tutul'][_random.nextInt(3)];
    }
    _fishRarity = 'Common';
    return const ['Ikan nila', 'Lele', 'Mujair'][_random.nextInt(3)];
  }

  double _chooseWeight() {
    final maximum = switch (_fishRarity) {
      'Legendary' => 28.0,
      'Special' => 16.0,
      'Rare' => 8.0,
      _ => 3.5,
    };
    return (0.25 + _random.nextDouble() * maximum)
        .clamp(0.25, maximum)
        .toDouble();
  }

  void _ensureTicker() {
    _timer ??= Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => _tick(),
    );
  }

  void _tick() {
    if (!mounted) return;
    const dt = 0.1;
    var changed = false;

    switch (_fishingPhase) {
      case _FishingPhase.waiting:
        _baitDelay -= dt;
        if (_baitDelay <= 0) {
          _remainingVibrations = switch (_fishRarity) {
            'Legendary' => 5,
            'Special' => 4,
            'Rare' => 3,
            _ => 1 + _random.nextInt(2),
          };
          _pulseElapsed = 0;
          _fishingPhase = _FishingPhase.bite;
        }
        changed = true;
      case _FishingPhase.bite:
        _pulseElapsed += dt;
        if (_pulseElapsed >= 0.42) {
          _pulseElapsed = 0;
          _remainingVibrations--;
          unawaited(HapticFeedback.selectionClick());
          if (_remainingVibrations <= 0) {
            _fishingPhase = _FishingPhase.hookWindow;
            _hookWindow = 1.8;
            unawaited(HapticFeedback.mediumImpact());
          }
        }
        changed = true;
      case _FishingPhase.hookWindow:
        _hookWindow -= dt;
        if (_hookWindow <= 0) {
          _fishingPhase = _FishingPhase.escaped;
          _jobMessage = 'Umpan terlewat. Coba lempar kail lagi.';
        }
        changed = true;
      case _FishingPhase.reeling:
        _directionChangeIn -= dt;
        if (_directionChangeIn <= 0) {
          _fishDirection = _random.nextBool() ? 1 : -1;
          _directionChangeIn = 1.6 + _random.nextDouble() * 1.3;
        }
        _timingPosition = (_timingPosition + dt * 0.62) % 1;
        if (_isReeling) {
          if (_reelDirection == _fishDirection) {
            _pullProgress = (_pullProgress + dt * 0.12)
                .clamp(0.0, 1.0)
                .toDouble();
            _tension = (_tension + dt * 0.065).clamp(0.0, 1.0).toDouble();
          } else if (_reelDirection != 0) {
            _pullProgress = (_pullProgress - dt * 0.035)
                .clamp(0.0, 1.0)
                .toDouble();
            _tension = (_tension + dt * 0.24).clamp(0.0, 1.0).toDouble();
          } else {
            _tension = (_tension + dt * 0.11).clamp(0.0, 1.0).toDouble();
          }
        } else {
          _tension = (_tension - dt * 0.12).clamp(0.0, 1.0).toDouble();
        }
        if (_tension >= 0.82) {
          final hapticSecond = DateTime.now().second;
          if (hapticSecond != _lastHapticSecond) {
            _lastHapticSecond = hapticSecond;
            unawaited(HapticFeedback.heavyImpact());
          }
        }
        if (_tension >= 1) {
          _fishingPhase = _FishingPhase.escaped;
          _isReeling = false;
          _jobMessage = 'Tarikan terlalu kuat. Ikan berhasil melepaskan diri.';
          unawaited(HapticFeedback.vibrate());
        } else if (_pullProgress >= 1) {
          _landFish();
        }
        changed = true;
      case _FishingPhase.idle || _FishingPhase.caught || _FishingPhase.escaped:
        break;
    }

    if (_isChopping) {
      _chopProgress = (_chopProgress + dt * 0.34).clamp(0.0, 1.0).toDouble();
      if (_chopProgress >= 1) _finishChopping();
      changed = true;
    }
    if (changed) setState(() {});
  }

  void _hookFish() {
    if (_fishingPhase != _FishingPhase.hookWindow) return;
    setState(() {
      _fishingPhase = _FishingPhase.reeling;
      _directionChangeIn = 0.2;
      _pullProgress = 0.04;
      _tension = 0.16;
      _jobMessage = 'Tahan gulung, lalu arahkan sesuai gerakan ikan.';
    });
    unawaited(HapticFeedback.mediumImpact());
  }

  void _landFish() {
    final caught = controller.claimSideJobReward(
      item: '$_fishRarity $_fishName',
      quantity: 1,
      experience: 8 + _rarityBonus,
      staminaCost: 3,
    );
    setState(() {
      _isReeling = false;
      _fishingPhase = caught ? _FishingPhase.caught : _FishingPhase.escaped;
      _jobMessage = caught
          ? '$_fishName mendarat! Berat ${_fishWeight.toStringAsFixed(1)} kg.'
          : 'Energi terlalu rendah untuk menarik ikan ke darat.';
    });
  }

  int get _rarityBonus => switch (_fishRarity) {
    'Legendary' => 42,
    'Special' => 24,
    'Rare' => 14,
    _ => 0,
  };

  void _setReeling(bool held) {
    if (_fishingPhase != _FishingPhase.reeling) return;
    setState(() => _isReeling = held);
  }

  void _setReelDirection(int direction) {
    if (_fishingPhase != _FishingPhase.reeling) return;
    setState(() => _reelDirection = direction);
  }

  void _hitTimingWindow() {
    if (_fishingPhase != _FishingPhase.reeling) return;
    final perfect = _timingPosition >= 0.45 && _timingPosition <= 0.62;
    setState(() {
      if (perfect) {
        _pullProgress = (_pullProgress + 0.13).clamp(0.0, 1.0);
        _tension = (_tension - 0.22).clamp(0.0, 1.0).toDouble();
        _jobMessage = 'Timing pas! Ikan tertarik mendekat.';
      } else {
        _tension = (_tension + 0.11).clamp(0.0, 1.0).toDouble();
        _jobMessage = 'Timing meleset. Tunggu indikator masuk zona hijau.';
      }
    });
    if (perfect && _pullProgress >= 1) _landFish();
  }

  void _finishChopping() {
    _isChopping = false;
    final quantity = 1 + _random.nextInt(3);
    final harvested = controller.claimSideJobReward(
      item: 'Buah',
      quantity: quantity,
      experience: 4,
      staminaCost: 2,
    );
    _chopProgress = 0;
    _chopYield = harvested ? quantity : 0;
    _jobMessage = harvested
        ? '$quantity buah jatuh dari pohon.'
        : 'Energi tidak cukup untuk menebang pohon.';
  }

  void _startChopping() {
    if (!_isOutside || _isChopping) return;
    setState(() {
      _jobMessage = null;
      _isChopping = true;
    });
    _ensureTicker();
  }

  void _stopChopping() {
    if (!_isChopping) return;
    setState(() => _isChopping = false);
  }

  Color get _tensionColor {
    if (_tension >= 0.78) return const Color(0xFFE53935);
    if (_tension >= 0.55) return const Color(0xFFFFB300);
    if (_tension >= 0.28) return const Color(0xFF53A66A);
    return const Color(0xFF43B7D6);
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final availableHeight = screenSize.height - 24;
    return Dialog(
      backgroundColor: GameTheme.paper,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: min(660.0, screenSize.width - 28),
            maxHeight: min(availableHeight, 560.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(Icons.hiking_rounded, color: GameTheme.forest),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Side Job',
                        style: TextStyle(
                          color: GameTheme.textDark,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                if (!_isOutside)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Pergi ke luar kedai melalui aplikasi Peta untuk memulai side job.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: GameTheme.textMuted),
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Memancing'),
                      avatar: const Icon(Icons.phishing_rounded, size: 18),
                      selected: _selectedJob == _SideJob.fishing,
                      onSelected: (_) =>
                          setState(() => _selectedJob = _SideJob.fishing),
                    ),
                    ChoiceChip(
                      label: const Text('Panen buah'),
                      avatar: const Icon(Icons.park_rounded, size: 18),
                      selected: _selectedJob == _SideJob.fruitHarvest,
                      onSelected: (_) =>
                          setState(() => _selectedJob = _SideJob.fruitHarvest),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: _selectedJob == _SideJob.fishing
                      ? _fishingPanel()
                      : _treePanel(),
                ),
                if (_jobMessage != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _jobMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: GameTheme.textDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fishingPanel() {
    final inventory = controller.sideJobInventory;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 96,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFD8E9E5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(double.infinity, 96),
                  painter: _WaterPainter(),
                ),
                if (_fishingPhase == _FishingPhase.waiting ||
                    _fishingPhase == _FishingPhase.bite ||
                    _fishingPhase == _FishingPhase.hookWindow)
                  Positioned(
                    right: 12,
                    top: 10,
                    child: Icon(
                      _fishingPhase == _FishingPhase.hookWindow
                          ? Icons.bubble_chart_rounded
                          : Icons.water_drop_rounded,
                      color: _fishingPhase == _FishingPhase.hookWindow
                          ? Colors.white
                          : const Color(0xFF6D9E9B),
                      size: 25,
                    ),
                  ),
                if (_fishingPhase == _FishingPhase.reeling ||
                    _fishingPhase == _FishingPhase.caught)
                  CustomPaint(
                    size: const Size(90, 50),
                    painter: _FishShadowPainter(
                      sizeFactor: (_fishWeight / 20)
                          .clamp(0.35, 1.5)
                          .toDouble(),
                    ),
                  ),
                Text(
                  _fishingStatus,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: GameTheme.textDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (_fishingPhase == _FishingPhase.reeling) ...[
            _meter(
              label: 'Tarik ikan ke permukaan',
              value: _pullProgress,
              color: GameTheme.forest,
            ),
            const SizedBox(height: 6),
            _meter(
              label: 'Tegangan tali',
              value: _tension,
              color: _tensionColor,
            ),
            const SizedBox(height: 5),
            SizedBox(
              height: 18,
              width: double.infinity,
              child: CustomPaint(
                painter: _TimingPainter(position: _timingPosition),
              ),
            ),
            TextButton.icon(
              onPressed: _hitTimingWindow,
              icon: const Icon(Icons.ads_click_rounded, size: 17),
              label: const Text('Tarikan timing'),
            ),
            Row(
              children: [
                Expanded(
                  child: _directionHoldButton(
                    icon: Icons.arrow_left_rounded,
                    direction: -1,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _directionHoldButton(
                    icon: Icons.arrow_right_rounded,
                    direction: 1,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  flex: 2,
                  child: Listener(
                    onPointerDown: (_) => _setReeling(true),
                    onPointerUp: (_) => _setReeling(false),
                    onPointerCancel: (_) => _setReeling(false),
                    child: FilledButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.phishing_rounded),
                      label: const Text('TAHAN GULUNG'),
                      style: FilledButton.styleFrom(
                        backgroundColor: GameTheme.forest,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: GameTheme.forest,
                        disabledForegroundColor: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (_fishingPhase == _FishingPhase.hookWindow)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _hookFish,
                icon: const Icon(Icons.bolt_rounded),
                label: Text(
                  'TARIK KAIL • ${_hookWindow.toStringAsFixed(1)} dtk',
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                    _isOutside &&
                        (_fishingPhase == _FishingPhase.idle ||
                            _fishingPhase == _FishingPhase.caught ||
                            _fishingPhase == _FishingPhase.escaped)
                    ? _startFishing
                    : null,
                icon: const Icon(Icons.phishing_rounded),
                label: Text(
                  _fishingPhase == _FishingPhase.waiting ||
                          _fishingPhase == _FishingPhase.bite
                      ? 'TUNGGU GETARAN • ${_baitDelay.clamp(0, 9).toStringAsFixed(1)} dtk'
                      : _fishingPhase == _FishingPhase.caught
                      ? 'LEMPAR KAIL LAGI'
                      : _fishingPhase == _FishingPhase.escaped
                      ? 'COBA LAGI'
                      : 'MULAI MEMANCING',
                ),
              ),
            ),
          const SizedBox(height: 5),
          _inventoryRow(inventory, 'Jual ikan'),
        ],
      ),
    );
  }

  String get _fishingStatus => switch (_fishingPhase) {
    _FishingPhase.idle => 'Kolam pemancingan • lempar umpan',
    _FishingPhase.waiting => 'Umpan di air • tunggu getaran',
    _FishingPhase.bite => 'Getaran ${_remainingVibrations}x • bersiap!',
    _FishingPhase.hookWindow => 'GELEMBUNG! Tarik kail sekarang',
    _FishingPhase.reeling =>
      '$_fishRarity • $_fishName • ${_fishWeight.toStringAsFixed(1)} kg\n'
          'Ikan bergerak ${_fishDirection < 0 ? 'KIRI' : 'KANAN'}',
    _FishingPhase.caught =>
      '$_fishName • ${_fishWeight.toStringAsFixed(1)} kg • $_fishRarity',
    _FishingPhase.escaped => 'Ikan lolos',
  };

  Widget _directionHoldButton({
    required IconData icon,
    required int direction,
  }) => Listener(
    onPointerDown: (_) => _setReelDirection(direction),
    onPointerUp: (_) => _setReelDirection(0),
    onPointerCancel: (_) => _setReelDirection(0),
    child: FilledButton(
      onPressed: null,
      style: FilledButton.styleFrom(
        disabledBackgroundColor: const Color(0xFF52645A),
        disabledForegroundColor: Colors.white,
      ),
      child: Icon(icon),
    ),
  );

  Widget _treePanel() {
    final fruitCount = controller.sideJobInventory['Buah'] ?? 0;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 112,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFE4EAD8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: CustomPaint(
              painter: _TreePainter(
                progress: _chopProgress,
                droppedFruit: _chopYield > 0,
              ),
              child: Center(
                child: Text(
                  _chopYield > 0
                      ? '$_chopYield buah jatuh'
                      : 'Tahan tombol untuk menebang',
                  style: const TextStyle(
                    color: GameTheme.textDark,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _meter(
            label: 'Progres menebang',
            value: _chopProgress,
            color: const Color(0xFF8A6949),
          ),
          const SizedBox(height: 8),
          Listener(
            onPointerDown: (_) => _startChopping(),
            onPointerUp: (_) => _stopChopping(),
            onPointerCancel: (_) => _stopChopping(),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: null,
                icon: const Icon(Icons.park_rounded),
                label: const Text('TAHAN UNTUK MENEBANG'),
                style: FilledButton.styleFrom(
                  disabledBackgroundColor: const Color(0xFF657D4F),
                  disabledForegroundColor: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(child: Text('Buah tersedia: $fruitCount')),
              TextButton(
                onPressed: fruitCount > 0 && _isOutside
                    ? () => controller.consumeSideJobFruit()
                    : null,
                child: const Text('Makan +20 energi'),
              ),
              TextButton(
                onPressed: fruitCount > 0 && _isOutside
                    ? () => controller.sellSideJobItem(
                        item: 'Buah',
                        quantity: 1,
                        unitPrice: 2000,
                      )
                    : null,
                child: const Text('Jual Rp 2.000'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inventoryRow(Map<String, int> inventory, String label) {
    final count = inventory.entries
        .where((entry) => entry.key != 'Buah')
        .fold<int>(0, (total, entry) => total + entry.value);
    final fishEntries = inventory.entries
        .where((entry) => entry.key != 'Buah')
        .toList(growable: false);
    final firstFish = fishEntries.isEmpty ? null : fishEntries.first;
    if (count == 0 || firstFish == null) {
      return Text(
        'Ikan di inventory: $count',
        style: const TextStyle(color: GameTheme.textMuted, fontSize: 12),
      );
    }
    return Row(
      children: [
        Expanded(child: Text('Ikan di inventory: $count')),
        TextButton(
          onPressed: () => controller.sellSideJobItem(
            item: firstFish.key,
            quantity: 1,
            unitPrice: _fishSalePrice(firstFish.key),
          ),
          child: Text('$label Rp ${_fishSalePrice(firstFish.key)}'),
        ),
      ],
    );
  }

  int _fishSalePrice(String fish) {
    if (fish.startsWith('Legendary ')) return 25000;
    if (fish.startsWith('Special ')) return 12000;
    if (fish.startsWith('Rare ')) return 6000;
    return 2500;
  }

  Widget _meter({
    required String label,
    required double value,
    required Color color,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 11))),
          Text('${(value * 100).round()}%'),
        ],
      ),
      const SizedBox(height: 3),
      LinearProgressIndicator(
        value: value,
        minHeight: 8,
        backgroundColor: const Color(0xFFD8D5CC),
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    ],
  );
}

class _WaterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final water = Paint()
      ..color = const Color(0xFF83B8B2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var index = 0; index < 3; index++) {
      final y = size.height * (0.32 + index * 0.24);
      final path = Path()
        ..moveTo(size.width * 0.08, y)
        ..quadraticBezierTo(size.width * 0.27, y - 5, size.width * 0.45, y)
        ..quadraticBezierTo(size.width * 0.7, y + 5, size.width * 0.92, y);
      canvas.drawPath(path, water);
    }
  }

  @override
  bool shouldRepaint(covariant _WaterPainter oldDelegate) => false;
}

class _FishShadowPainter extends CustomPainter {
  final double sizeFactor;

  const _FishShadowPainter({required this.sizeFactor});

  @override
  void paint(Canvas canvas, Size size) {
    final fishWidth = 48 * sizeFactor;
    final fishHeight = 19 * sizeFactor;
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = const Color(0x88404845);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: fishWidth, height: fishHeight),
      paint,
    );
    final tail = Path()
      ..moveTo(center.dx - fishWidth * 0.42, center.dy)
      ..lineTo(center.dx - fishWidth * 0.68, center.dy - fishHeight * 0.6)
      ..lineTo(center.dx - fishWidth * 0.68, center.dy + fishHeight * 0.6)
      ..close();
    canvas.drawPath(tail, paint);
  }

  @override
  bool shouldRepaint(covariant _FishShadowPainter oldDelegate) =>
      sizeFactor != oldDelegate.sizeFactor;
}

class _TimingPainter extends CustomPainter {
  final double position;

  const _TimingPainter({required this.position});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      Paint()..color = const Color(0xFFD8D5CC),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.45, 0, size.width * 0.17, size.height),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF67AE70),
    );
    canvas.drawCircle(
      Offset(size.width * position, size.height / 2),
      size.height * 0.43,
      Paint()..color = const Color(0xFF273B32),
    );
  }

  @override
  bool shouldRepaint(covariant _TimingPainter oldDelegate) =>
      position != oldDelegate.position;
}

class _TreePainter extends CustomPainter {
  final double progress;
  final bool droppedFruit;

  const _TreePainter({required this.progress, required this.droppedFruit});

  @override
  void paint(Canvas canvas, Size size) {
    final trunk = Paint()..color = const Color(0xFF76533B);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.47,
          size.height * 0.34,
          20,
          size.height * 0.5,
        ),
        const Radius.circular(7),
      ),
      trunk,
    );
    final leaves = Paint()..color = const Color(0xFF6F8F5A);
    for (final (x, y, radius) in [
      (0.42, 0.27, 24.0),
      (0.56, 0.25, 28.0),
      (0.49, 0.1, 23.0),
    ]) {
      canvas.drawCircle(
        Offset(size.width * x, size.height * y),
        radius,
        leaves,
      );
    }
    final fruitPaint = Paint()..color = const Color(0xFFD87945);
    final fruits = [Offset(0.37, 0.67), Offset(0.66, 0.75), Offset(0.75, 0.87)];
    for (var index = 0; index < (droppedFruit ? fruits.length : 2); index++) {
      final fruit = fruits[index];
      final y = droppedFruit
          ? size.height * fruit.dy
          : size.height * (0.24 + index * 0.1);
      final x = size.width * fruit.dx;
      canvas.drawCircle(Offset(x, y), 5, fruitPaint);
      if (droppedFruit) {
        canvas.drawCircle(
          Offset(x, y + size.height * progress * 0.08),
          5,
          fruitPaint,
        );
      }
    }
    if (progress > 0) {
      final cut = Paint()
        ..color = const Color(0xFFEAD8AF)
        ..strokeWidth = 3;
      canvas.drawLine(
        Offset(size.width * 0.46, size.height * 0.72),
        Offset(size.width * (0.49 + progress * 0.06), size.height * 0.78),
        cut,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TreePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      droppedFruit != oldDelegate.droppedFruit;
}
