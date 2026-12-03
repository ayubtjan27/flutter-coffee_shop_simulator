import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../models/menu_item_model.dart';
import 'shop_simulation_controller.dart';

class CoffeeShopGame extends FlameGame {
  final ShopSimulationController controller;
  late final TextPaint _signPaint;
  late final TextPaint _stationPaint;
  double _cameraX = 0;
  double _cameraYaw = 0;
  double _cameraPitch = 0;
  double _baristaX = 0;
  double _baristaDepth = 0;
  double _streetPlayerX = 0;
  double _streetPlayerY = 0.86;
  Offset _movementInput = Offset.zero;
  CoffeeStation? _observedStation;
  CoffeeStation? _walkTarget;
  ShopLocation? _observedLocation;
  double _animationTime = 0;

  CoffeeShopGame({required this.controller});

  double get _worldWidth => size.x * 4;

  double _stationX(CoffeeStation station) =>
      _worldWidth *
      (0.14 + station.index * 0.72 / (CoffeeStation.values.length - 1));

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _signPaint = TextPaint(
      style: const TextStyle(
        color: Color(0xFFF4E7CF),
        fontSize: 15,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.8,
      ),
    );
    _stationPaint = TextPaint(
      style: const TextStyle(
        color: Color(0xFF294538),
        fontSize: 9,
        fontWeight: FontWeight.w800,
      ),
    );
    _cameraX = _stationX(controller.activeStation);
    _baristaX = _cameraX;
    _observedStation = controller.activeStation;
    _observedLocation = controller.location;
    _streetPlayerX = size.x / 2;
  }

  void setMovementInput(Offset input) {
    _movementInput = Offset(
      input.dx.clamp(-1.0, 1.0).toDouble(),
      input.dy.clamp(-1.0, 1.0).toDouble(),
    );
  }

  void lookCamera(Offset delta) {
    _cameraYaw = (_cameraYaw + delta.dx * 0.0015).clamp(-0.12, 0.12);
    _cameraPitch = (_cameraPitch + delta.dy * 0.16).clamp(-22.0, 22.0);
  }

  void resetCamera() {
    _cameraYaw = 0;
    _cameraPitch = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animationTime += dt;
    if (_observedLocation != controller.location) {
      _observedLocation = controller.location;
      if (controller.location == ShopLocation.street) {
        _streetPlayerX = size.x / 2;
        _streetPlayerY = 0.86;
      } else {
        _baristaX = _stationX(controller.activeStation);
        _baristaDepth = 0;
        _cameraX = _baristaX;
      }
    }

    if (controller.location == ShopLocation.street) {
      _streetPlayerX = (_streetPlayerX + _movementInput.dx * size.x * 0.62 * dt)
          .clamp(28, size.x - 28)
          .toDouble();
      _streetPlayerY = (_streetPlayerY + _movementInput.dy * 0.32 * dt)
          .clamp(0.75, 0.94)
          .toDouble();
      return;
    }

    if (controller.activeStation != _observedStation) {
      _observedStation = controller.activeStation;
      if (_movementInput == Offset.zero) {
        _walkTarget = controller.activeStation;
      }
    }

    if (_movementInput != Offset.zero) {
      _walkTarget = null;
      _baristaX = (_baristaX + _movementInput.dx * size.x * 0.72 * dt)
          .clamp(size.x * 0.12, _worldWidth - size.x * 0.12)
          .toDouble();
      _baristaDepth = (_baristaDepth + _movementInput.dy * 0.42 * dt)
          .clamp(-0.12, 0.12)
          .toDouble();
      final nearestStation = CoffeeStation.values.reduce(
        (nearest, station) =>
            (_stationX(station) - _baristaX).abs() <
                (_stationX(nearest) - _baristaX).abs()
            ? station
            : nearest,
      );
      if (nearestStation != controller.activeStation) {
        controller.selectStation(nearestStation);
        _observedStation = nearestStation;
      }
    } else if (_walkTarget != null) {
      final targetX = _stationX(_walkTarget!);
      final walkBlend = (dt * 2.8).clamp(0.0, 1.0).toDouble();
      _baristaX += (targetX - _baristaX) * walkBlend;
      if ((targetX - _baristaX).abs() < 2) {
        _baristaX = targetX;
        _walkTarget = null;
      }
    }

    final focusX = controller.phase == ShopPhase.ready
        ? _stationX(CoffeeStation.cashier) +
              (_stationX(CoffeeStation.pickup) -
                      _stationX(CoffeeStation.cashier)) *
                  controller.pickupProgress
        : _baristaX;
    final cameraTarget = focusX
        .clamp(size.x / 2, _worldWidth - size.x / 2)
        .toDouble();
    final blend = (dt * 2.4).clamp(0.0, 1.0).toDouble();
    _cameraX += (cameraTarget - _cameraX) * blend;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final width = _worldWidth;
    final height = size.y;
    if (width <= 0 || height <= 0) return;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, height),
      Paint()..color = const Color(0xFFDFD6C5),
    );
    canvas.save();
    canvas.translate(size.x / 2, height / 2);
    canvas.rotate(_cameraYaw);
    canvas.translate(-size.x / 2, -height / 2 + _cameraPitch);
    if (controller.location == ShopLocation.street) {
      _drawStreet(canvas, size.x, height);
    } else {
      canvas.translate(size.x / 2 - _cameraX, 0);
      _drawCafe(canvas, width, height);
    }
    canvas.restore();
  }

  void _drawStreet(Canvas canvas, double width, double height) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFB8D5D5),
    );
    canvas.drawCircle(
      Offset(width * 0.84, height * 0.15),
      height * 0.075,
      Paint()..color = const Color(0xFFFFE6A8),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, height * 0.55, width, height * 0.14),
      Paint()..color = const Color(0xFFD8CBB7),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, height * 0.69, width, height * 0.31),
      Paint()..color = const Color(0xFF555653),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, height * 0.68, width, height * 0.025),
      Paint()..color = const Color(0xFFB8AA92),
    );
    for (var index = 0; index < 5; index++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            width * (0.04 + index * 0.21),
            height * 0.82,
            width * 0.13,
            height * 0.018,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFD8CBB7),
      );
    }

    final unitWidth = width / 3;
    for (var index = 0; index < 3; index++) {
      final backUnit = Rect.fromLTWH(
        unitWidth * index + 10,
        height * 0.045,
        unitWidth - 20,
        height * 0.14,
      );
      _drawPanel(canvas, backUnit, const Color(0xFFB7A58D), 4);
      _drawPanel(
        canvas,
        Rect.fromLTWH(
          backUnit.left + backUnit.width * 0.12,
          backUnit.top + height * 0.035,
          backUnit.width * 0.76,
          height * 0.055,
        ),
        const Color(0xFF75634F),
        3,
      );
      _drawStreetLabel(
        canvas,
        'RUKO BELAKANG ${index + 1}',
        Offset(backUnit.center.dx, backUnit.top + height * 0.062),
        width: backUnit.width * 0.72,
        fontSize: math.max(6, height * 0.016),
        color: Colors.white,
      );
      _drawPanel(
        canvas,
        Rect.fromLTWH(
          backUnit.left + backUnit.width * 0.18,
          backUnit.top + height * 0.1,
          backUnit.width * 0.64,
          height * 0.03,
        ),
        const Color(0xFF8DA9A2),
        2,
      );
    }

    for (var index = 0; index < 3; index++) {
      final facade = Rect.fromLTWH(
        unitWidth * index + 3,
        height * 0.25,
        unitWidth - 6,
        height * 0.31,
      );
      final isPlayerShop = index == 1;
      _drawPanel(
        canvas,
        facade,
        isPlayerShop ? const Color(0xFFE9E0D1) : const Color(0xFFD7C8B2),
        5,
      );
      canvas.drawRect(
        Rect.fromLTWH(facade.left, facade.top, facade.width, height * 0.04),
        Paint()..color = const Color(0xFF6D503B),
      );
      _drawPanel(
        canvas,
        Rect.fromLTWH(
          facade.left + facade.width * 0.1,
          facade.top + height * 0.075,
          facade.width * 0.8,
          height * 0.11,
        ),
        isPlayerShop ? const Color(0xFF244C3A) : const Color(0xFF7C6A57),
        4,
      );
      _drawStreetLabel(
        canvas,
        isPlayerShop
            ? controller.biodata.businessName.toUpperCase()
            : 'RUKO ${index + 1}',
        Offset(facade.center.dx, facade.top + height * 0.13),
        width: facade.width * 0.74,
        fontSize: math.max(7, height * 0.027),
        color: Colors.white,
      );
      _drawPanel(
        canvas,
        Rect.fromLTWH(
          facade.left + facade.width * 0.16,
          facade.top + height * 0.21,
          facade.width * 0.68,
          height * 0.1,
        ),
        const Color(0xFF9ABCB6),
        3,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          facade.left + facade.width * 0.44,
          facade.top + height * 0.21,
          2,
          height * 0.1,
        ),
        Paint()..color = const Color(0xFFF3E9D9),
      );
      if (!isPlayerShop) {
        _drawStreetLabel(
          canvas,
          'SEGERA HADIR',
          Offset(facade.center.dx, facade.bottom - height * 0.035),
          width: facade.width * 0.8,
          fontSize: math.max(6, height * 0.018),
          color: const Color(0xFF5F503F),
        );
      }
    }

    _drawPerson(
      canvas,
      Offset(_streetPlayerX, height * _streetPlayerY),
      const Color(0xFFD6A47A),
      const Color(0xFF352920),
      const Color(0xFF243E31),
      CustomerGender.man,
      CustomerAgeGroup.adult,
      _animationTime,
    );
    _drawStreetLabel(
      canvas,
      'JALAN DEPAN DERETAN RUKO',
      Offset(width * 0.5, height * 0.61),
      width: width * 0.7,
      fontSize: math.max(7, height * 0.025),
      color: const Color(0xFF3B3027),
    );
  }

  void _drawStreetLabel(
    Canvas canvas,
    String text,
    Offset center, {
    required double width,
    required double fontSize,
    required Color color,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: width);
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }

  void _drawCafe(Canvas canvas, double width, double height) {
    final floorY = height * 0.68;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, floorY),
      Paint()..color = const Color(0xFFD8CBB7),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, floorY, width, height - floorY),
      Paint()..color = const Color(0xFF8C674B),
    );
    _drawWindowsAndShelves(canvas, width, height);
    _drawCafeFurniture(canvas, width, height);
    _drawEquipment(canvas, height);
    _drawSink(canvas, height);
    _drawQueue(canvas, height);
    _drawCounter(canvas, width, height);
    _drawBarista(canvas, height);
    _drawActiveAction(canvas, height);
    if (controller.phase == ShopPhase.ready) _drawPickupDrink(canvas, height);
  }

  void _drawWindowsAndShelves(Canvas canvas, double width, double height) {
    for (var index = 0; index < 3; index++) {
      final window = Rect.fromLTWH(
        width * (0.025 + index * 0.32),
        height * 0.14,
        width * 0.24,
        height * 0.29,
      );
      _drawPanel(canvas, window, const Color(0xFFB8D0C5), 10);
      canvas.drawRect(
        Rect.fromLTWH(window.center.dx - 2, window.top, 4, window.height),
        Paint()..color = const Color(0xFFF2E8D8),
      );
      canvas.drawRect(
        Rect.fromLTWH(window.left, window.center.dy, window.width, 4),
        Paint()..color = const Color(0xFFF2E8D8),
      );
      canvas.drawCircle(
        Offset(window.center.dx + 20, window.bottom - 12),
        19,
        Paint()..color = const Color(0x777D9A6B),
      );
    }

    final sign = Rect.fromCenter(
      center: Offset(width / 2, height * 0.085),
      width: width * 0.26,
      height: height * 0.09,
    );
    _drawPanel(canvas, sign, const Color(0xFF244C3A), 10);
    _signPaint.render(
      canvas,
      'COFFEE HOUSE',
      Vector2(sign.center.dx, sign.center.dy),
      anchor: Anchor.center,
    );

    for (var index = 0; index < 3; index++) {
      final shelfY = height * (0.19 + index * 0.09);
      canvas.drawRect(
        Rect.fromLTWH(width * 0.34, shelfY, width * 0.32, 5),
        Paint()..color = const Color(0xFF77563D),
      );
      for (var jar = 0; jar < 9; jar++) {
        final jarX = width * 0.35 + jar * width * 0.034;
        final colors = [
          const Color(0xFFB98C60),
          const Color(0xFF69816A),
          const Color(0xFF8D5B42),
        ];
        _drawPanel(
          canvas,
          Rect.fromLTWH(jarX, shelfY - 18, 12, 16),
          colors[(jar + index) % colors.length],
          3,
        );
      }
    }
  }

  void _drawCafeFurniture(Canvas canvas, double width, double height) {
    for (var index = 0; index < 4; index++) {
      final x = width * (0.13 + index * 0.23);
      final y = height * 0.54;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y + 23), width: 82, height: 20),
        Paint()..color = const Color(0x5533261F),
      );
      _drawPanel(
        canvas,
        Rect.fromCenter(center: Offset(x, y), width: 78, height: 14),
        const Color(0xFF694A34),
        6,
      );
      for (final chairX in [x - 37, x + 37]) {
        _drawPanel(
          canvas,
          Rect.fromCenter(
            center: Offset(chairX, y + 28),
            width: 21,
            height: 26,
          ),
          const Color(0xFF375A47),
          6,
        );
      }
      canvas.drawCircle(
        Offset(x, y - 11),
        4,
        Paint()..color = const Color(0xFFF0E1CA),
      );
    }

    final displayX = _stationX(CoffeeStation.finishing);
    final caseRect = Rect.fromLTWH(displayX + 30, height * 0.45, 105, 51);
    _drawPanel(canvas, caseRect, const Color(0xFF536B5D), 7);
    _drawPanel(
      canvas,
      Rect.fromLTWH(caseRect.left + 5, caseRect.top + 6, 95, 29),
      const Color(0xFFD9C6A7),
      4,
    );
    for (var cake = 0; cake < 3; cake++) {
      _drawPanel(
        canvas,
        Rect.fromLTWH(
          caseRect.left + 13 + cake * 27,
          caseRect.top + 15,
          20,
          15,
        ),
        [
          const Color(0xFFB8783E),
          const Color(0xFF9D604A),
          const Color(0xFFDFC187),
        ][cake],
        4,
      );
    }

    final tumblerShelf = _stationX(CoffeeStation.pickup) - 25;
    for (var tumbler = 0; tumbler < 3; tumbler++) {
      _drawPanel(
        canvas,
        Rect.fromLTWH(tumblerShelf + tumbler * 19, height * 0.34, 13, 28),
        [
          const Color(0xFF52765F),
          const Color(0xFFB17C67),
          const Color(0xFFC49A68),
        ][tumbler],
        5,
      );
    }
  }

  void _drawEquipment(Canvas canvas, double height) {
    for (final station in CoffeeStation.values) {
      final x = _stationX(station);
      final y = height * 0.47;
      switch (station) {
        case CoffeeStation.cashier:
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 24, y, 48, 34),
            const Color(0xFF3D5148),
            5,
          );
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 20, y - 12, 39, 21),
            const Color(0xFF24332D),
            4,
          );
          canvas.drawRect(
            Rect.fromLTWH(x - 15, y - 8, 29, 11),
            Paint()..color = const Color(0xFF9DC8B1),
          );
        case CoffeeStation.beans:
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 26, y - 4, 52, 39),
            const Color(0xFF75533A),
            7,
          );
          canvas.drawCircle(
            Offset(x, y + 11),
            12,
            Paint()..color = const Color(0xFFB28A60),
          );
          canvas.drawCircle(
            Offset(x, y + 11),
            6,
            Paint()..color = const Color(0xFF493322),
          );
        case CoffeeStation.espresso:
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 36, y - 8, 72, 50),
            const Color(0xFF3D5148),
            7,
          );
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 27, y, 54, 16),
            const Color(0xFFB6C7BB),
            3,
          );
          for (var handle = 0; handle < 2; handle++) {
            canvas.drawLine(
              Offset(x - 14 + handle * 27, y + 27),
              Offset(x - 9 + handle * 27, y + 38),
              Paint()
                ..color = const Color(0xFFD1A86F)
                ..strokeWidth = 3,
            );
          }
        case CoffeeStation.syrup:
          for (var bottle = 0; bottle < 3; bottle++) {
            final bottleX = x - 24 + bottle * 20;
            _drawPanel(
              canvas,
              Rect.fromLTWH(bottleX, y, 15, 36),
              [
                const Color(0xFF9A603A),
                const Color(0xFFBD9458),
                const Color(0xFF80533B),
              ][bottle],
              4,
            );
            canvas.drawRect(
              Rect.fromLTWH(bottleX + 5, y - 5, 5, 7),
              Paint()..color = const Color(0xFF3D5148),
            );
          }
        case CoffeeStation.steamer:
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 25, y - 5, 50, 42),
            const Color(0xFFCBD4CC),
            8,
          );
          canvas.drawLine(
            Offset(x - 20, y + 18),
            Offset(x - 30, y + 36),
            Paint()
              ..color = const Color(0xFF53665B)
              ..strokeWidth = 4,
          );
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 9, y + 27, 24, 19),
            const Color(0xFFAA8965),
            5,
          );
          _drawSteam(canvas, x - 5, y - 17);
        case CoffeeStation.sugar:
          for (var jar = 0; jar < 3; jar++) {
            _drawPanel(
              canvas,
              Rect.fromLTWH(x - 24 + jar * 18, y + 2, 14, 28),
              [
                const Color(0xFFE5D9C4),
                const Color(0xFF9D744E),
                const Color(0xFFBD9458),
              ][jar],
              4,
            );
          }
        case CoffeeStation.ice:
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 25, y + 3, 50, 31),
            const Color(0xFF8FB6B4),
            7,
          );
          for (var cube = 0; cube < 4; cube++) {
            _drawPanel(
              canvas,
              Rect.fromLTWH(x - 18 + cube * 10, y + 10, 8, 8),
              const Color(0xFFDFF3F1),
              2,
            );
          }
        case CoffeeStation.mixing:
          _drawPanel(
            canvas,
            Rect.fromLTWH(x - 30, y + 3, 60, 38),
            const Color(0xFF5E7867),
            8,
          );
          canvas.drawLine(
            Offset(x, y + 5),
            Offset(x + 13, y + 28),
            Paint()
              ..color = const Color(0xFFD9BD8B)
              ..strokeWidth = 3,
          );
        case CoffeeStation.finishing:
        case CoffeeStation.pickup:
          for (var cup = 0; cup < 3; cup++) {
            _drawPanel(
              canvas,
              Rect.fromLTWH(x - 25 + cup * 18, y + 4, 15, 29),
              cup.isEven ? const Color(0xFFF1E8D8) : const Color(0xFF52765F),
              4,
            );
          }
      }
      _stationPaint.render(
        canvas,
        station.label.toUpperCase(),
        Vector2(x, height * 0.43),
        anchor: Anchor.center,
      );
    }
  }

  void _drawSink(Canvas canvas, double height) {
    final x = _stationX(CoffeeStation.syrup) + 52;
    _drawPanel(
      canvas,
      Rect.fromLTWH(x, height * 0.49, 43, 22),
      const Color(0xFFBCC7BE),
      5,
    );
    canvas.drawArc(
      Rect.fromLTWH(x + 12, height * 0.43, 21, 22),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFF69786F)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawBarista(Canvas canvas, double height) {
    final scale = (height / 360).clamp(0.8, 1.35);
    final bob = math.sin(_animationTime * 2.3) * 1.5 * scale;
    final center = Offset(_baristaX, height * (0.9 + _baristaDepth) + bob);
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, 36 * scale),
        width: 68 * scale,
        height: 15 * scale,
      ),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawLine(
      center.translate(-12 * scale, 26 * scale),
      center.translate(-14 * scale, 50 * scale),
      Paint()
        ..color = const Color(0xFF3B332C)
        ..strokeWidth = 9 * scale,
    );
    canvas.drawLine(
      center.translate(12 * scale, 26 * scale),
      center.translate(14 * scale, 50 * scale),
      Paint()
        ..color = const Color(0xFF3B332C)
        ..strokeWidth = 9 * scale,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(0, 8 * scale),
          width: 62 * scale,
          height: 70 * scale,
        ),
        Radius.circular(12 * scale),
      ),
      Paint()..color = const Color(0xFF243E31),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(0, 16 * scale),
          width: 34 * scale,
          height: 50 * scale,
        ),
        Radius.circular(5 * scale),
      ),
      Paint()..color = const Color(0xFFB9875D),
    );
    canvas.drawLine(
      center.translate(-27 * scale, -3 * scale),
      center.translate(-46 * scale, -39 * scale + bob),
      Paint()
        ..color = const Color(0xFFD6A47A)
        ..strokeWidth = 11 * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      center.translate(27 * scale, -3 * scale),
      center.translate(46 * scale, -39 * scale - bob),
      Paint()
        ..color = const Color(0xFFD6A47A)
        ..strokeWidth = 11 * scale
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      center.translate(0, -56 * scale),
      22 * scale,
      Paint()..color = const Color(0xFFD6A47A),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, -64 * scale),
        width: 43 * scale,
        height: 35 * scale,
      ),
      Paint()..color = const Color(0xFF352920),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, -41 * scale),
        width: 43 * scale,
        height: 16 * scale,
      ),
      Paint()..color = const Color(0xFF352920),
    );
    _drawPanel(
      canvas,
      Rect.fromCenter(
        center: center.translate(0, -82 * scale),
        width: 45 * scale,
        height: 10 * scale,
      ),
      const Color(0xFFF2E8D8),
      5 * scale,
    );
  }

  void _drawQueue(Canvas canvas, double height) {
    final order = controller.order;
    if (order != null && controller.phase != ShopPhase.closed) {
      final isReady = controller.phase == ShopPhase.ready;
      final isAtPickup = controller.phase == ShopPhase.review;
      final customerX = isReady
          ? _stationX(CoffeeStation.cashier) +
                (_stationX(CoffeeStation.pickup) -
                        _stationX(CoffeeStation.cashier)) *
                    controller.pickupProgress
          : _stationX(
              isAtPickup ? CoffeeStation.pickup : CoffeeStation.cashier,
            );
      final customerCenter = Offset(customerX + 49, height * 0.64);
      _drawPerson(
        canvas,
        customerCenter,
        order.skinColor,
        order.hairColor,
        order.shirtColor,
        order.gender,
        order.ageGroup,
        _animationTime,
      );
      if (controller.phase == ShopPhase.takingOrder ||
          controller.phase == ShopPhase.details ||
          controller.phase == ShopPhase.payment) {
        _drawSpeechBubble(canvas, customerCenter, height, order);
      }
    }

    final cashierX = _stationX(CoffeeStation.cashier);
    for (var index = 0; index < controller.waitingCustomers.length; index++) {
      final customer = controller.waitingCustomers[index];
      _drawPerson(
        canvas,
        Offset(cashierX + 100 + index * 32, height * 0.64),
        customer.skinColor,
        customer.hairColor,
        customer.shirtColor,
        customer.gender,
        customer.ageGroup,
        _animationTime + index,
      );
    }
  }

  void _drawSpeechBubble(
    Canvas canvas,
    Offset person,
    double height,
    CoffeeOrder order,
  ) {
    final bubbleWidth = size.x < 760 ? 205.0 : 275.0;
    final leftShift = size.x < 760 ? 90.0 : 100.0;
    final bubbleHeight = 102.0;
    final bubble = Rect.fromCenter(
      center: Offset(person.dx - leftShift, height * 0.37),
      width: bubbleWidth,
      height: bubbleHeight,
    );
    final tail = Path()
      ..moveTo(bubble.right - 66, bubble.bottom - 1)
      ..lineTo(bubble.right - 29, bubble.bottom + 13)
      ..lineTo(bubble.right - 42, bubble.bottom - 1)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFFFAF1D4));
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubble, const Radius.circular(17)),
      Paint()..color = const Color(0xFFFAF1D4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubble, const Radius.circular(17)),
      Paint()
        ..color = const Color(0xFF9C7D55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final fontSize = size.x < 760 ? 8.0 : 9.0;
    final spans = <TextSpan>[
      TextSpan(
        text: '${order.customerName}: ${order.drink.name}',
        style: TextStyle(
          color: const Color(0xFF315B46),
          fontSize: fontSize + 0.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    ];

    void addDetail(String label, String value, Color color) {
      spans.add(
        TextSpan(
          text: '\n$label: ',
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
      spans.add(
        TextSpan(
          text: value,
          style: TextStyle(
            color: const Color(0xFF3B3027),
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    final customization = order.customization;
    if (order.drink.usesEspresso) {
      addDetail(
        'ESPRESSO',
        '${customization.shots ?? '?'} shot · ${customization.beans?.label ?? '?'}',
        const Color(0xFF6D4C41),
      );
    }
    if (order.drink.usesSyrup) {
      addDetail(
        'SIRUP',
        '${customization.syrup?.label ?? '?'} · ${customization.syrupPumps ?? '?'} pump',
        const Color(0xFFAD6500),
      );
    }
    if (order.drink.usesMilk) {
      addDetail(
        'SUSU',
        '${customization.milk?.label ?? '?'} · ${customization.milkTemperatureC ?? '-'}°C',
        const Color(0xFF496A8A),
      );
    }
    addDetail(
      'GULA',
      '${customization.sugarPumps ?? '?'} pump',
      const Color(0xFF80552F),
    );
    if (order.drink.usesIce) {
      addDetail(
        'ES BATU',
        customization.ice?.label ?? '?',
        const Color(0xFF16739A),
      );
    }
    addDetail(
      'SAJI / BAYAR',
      '${order.servingStyle.label} · ${order.paymentMethod.label}',
      const Color(0xFF315B46),
    );

    final title = TextPainter(
      text: TextSpan(children: spans),
      textDirection: TextDirection.ltr,
      maxLines: 8,
      ellipsis: '…',
    )..layout(maxWidth: bubble.width - 20);
    title.paint(canvas, Offset(bubble.left + 10, bubble.top + 7));
  }

  void _drawPerson(
    Canvas canvas,
    Offset feet,
    Color skin,
    Color hair,
    Color shirt,
    CustomerGender gender,
    CustomerAgeGroup age,
    double animationTime,
  ) {
    final scale = age == CustomerAgeGroup.child ? 0.72 : 1.0;
    final bob = math.sin(animationTime * 2) * 1.5;
    final center = feet.translate(0, bob);
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, 20 * scale),
        width: 30,
        height: 8,
      ),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawLine(
      center.translate(-5 * scale, 4 * scale),
      center.translate(-6 * scale, 20 * scale),
      Paint()
        ..color = const Color(0xFF45362B)
        ..strokeWidth = 5 * scale,
    );
    canvas.drawLine(
      center.translate(5 * scale, 4 * scale),
      center.translate(6 * scale, 20 * scale),
      Paint()
        ..color = const Color(0xFF45362B)
        ..strokeWidth = 5 * scale,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(0, -5 * scale),
          width: 22 * scale,
          height: 26 * scale,
        ),
        Radius.circular(7 * scale),
      ),
      Paint()..color = shirt,
    );
    _drawHead(
      canvas,
      center.translate(0, -25 * scale),
      skin,
      hair,
      gender,
      age,
      scale: scale,
    );
    if (age == CustomerAgeGroup.elder) {
      canvas.drawLine(
        center.translate(14 * scale, -7 * scale),
        center.translate(15 * scale, 16 * scale),
        Paint()
          ..color = const Color(0xFF78634D)
          ..strokeWidth = 2,
      );
    }
  }

  void _drawHead(
    Canvas canvas,
    Offset center,
    Color skin,
    Color hair,
    CustomerGender gender,
    CustomerAgeGroup age, {
    double scale = 1,
  }) {
    final radius = (age == CustomerAgeGroup.child ? 8.5 : 10.5) * scale;
    canvas.drawCircle(center, radius, Paint()..color = skin);
    final hairRect = Rect.fromCenter(
      center: center.translate(0, -radius * 0.47),
      width: radius * (gender == CustomerGender.woman ? 2.2 : 1.9),
      height: radius * 1.15,
    );
    canvas.drawArc(hairRect, math.pi, math.pi, true, Paint()..color = hair);
    if (gender == CustomerGender.woman) {
      canvas.drawCircle(
        center.translate(-radius * 0.82, radius * 0.4),
        radius * 0.42,
        Paint()..color = hair,
      );
      canvas.drawCircle(
        center.translate(radius * 0.82, radius * 0.4),
        radius * 0.42,
        Paint()..color = hair,
      );
    }
    for (final eyeX in [-radius * 0.34, radius * 0.34]) {
      canvas.drawCircle(
        center.translate(eyeX, 0),
        0.8 * scale,
        Paint()..color = const Color(0xFF3E3027),
      );
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: center.translate(0, radius * 0.25),
        width: radius * 0.56,
        height: radius * 0.38,
      ),
      0.1,
      math.pi - 0.2,
      false,
      Paint()
        ..color = const Color(0xFF8D4F46)
        ..strokeWidth = 1.2 * scale
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawSteam(Canvas canvas, double x, double y) {
    final paint = Paint()
      ..color = const Color(0xAAFFFFFF)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (var index = 0; index < 3; index++) {
      final shift = math.sin(_animationTime * 3 + index) * 3;
      canvas.drawArc(
        Rect.fromLTWH(x + index * 7 + shift, y, 8, 15),
        math.pi * 0.45,
        math.pi,
        false,
        paint,
      );
    }
  }

  void _drawActiveAction(Canvas canvas, double height) {
    final step = controller.currentStep;
    if (step == null ||
        controller.stationForStep(step) != controller.activeStation) {
      return;
    }
    final x = _stationX(controller.activeStation);
    final surfaceY = height * 0.59;
    final pulse = (math.sin(_animationTime * 5) + 1) / 2;
    canvas.drawCircle(
      Offset(x, surfaceY),
      24 + pulse * 4,
      Paint()
        ..color = const Color(0x443F8B62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final cup = Rect.fromLTWH(x + 24, surfaceY - 5, 23, 30);
    _drawPanel(canvas, cup, const Color(0xFFF2E8D8), 4);
    switch (step) {
      case RecipeStep.espresso:
        canvas.drawLine(
          Offset(x, surfaceY - 22),
          Offset(x, surfaceY + 1),
          Paint()
            ..color = const Color(0xFF70412E)
            ..strokeWidth = 3,
        );
      case RecipeStep.syrup:
        final dropY = surfaceY - 24 + pulse * 17;
        canvas.drawCircle(
          Offset(x, dropY),
          3.5,
          Paint()..color = const Color(0xFF9A603A),
        );
      case RecipeStep.steam:
        _drawSteam(canvas, x - 9, surfaceY - 39);
      case RecipeStep.sugar:
        for (var index = 0; index < 4; index++) {
          canvas.drawCircle(
            Offset(x + index * 3 - 4, surfaceY - 14 + pulse * 10),
            1.5,
            Paint()..color = const Color(0xFFFFE6A8),
          );
        }
      case RecipeStep.ice:
        final cubeY = surfaceY - 21 + pulse * 15;
        _drawPanel(
          canvas,
          Rect.fromLTWH(x - 4, cubeY, 8, 8),
          const Color(0xFFDFF3F1),
          2,
        );
      case RecipeStep.mixing:
        final angle = _animationTime * 4;
        canvas.drawLine(
          Offset(x, surfaceY + 3),
          Offset(x + math.cos(angle) * 13, surfaceY + 16),
          Paint()
            ..color = const Color(0xFFD9BD8B)
            ..strokeWidth = 3,
        );
      case RecipeStep.beans:
        for (var bean = 0; bean < 3; bean++) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x - 5 + bean * 5, surfaceY - 11 + pulse * 8),
              width: 4,
              height: 7,
            ),
            Paint()..color = const Color(0xFF5C3927),
          );
        }
    }
  }

  void _drawPickupDrink(Canvas canvas, double height) {
    final x = _stationX(CoffeeStation.pickup);
    final top = height * 0.51;
    final label = Rect.fromCenter(
      center: Offset(x - 58, top - 8),
      width: 168,
      height: 22,
    );
    _drawPanel(canvas, label, const Color(0xFFF7EEDB), 6);
    final orderLabel = TextPainter(
      text: TextSpan(
        text:
            '${controller.order!.customerName} • ${controller.order!.drink.name}',
        style: const TextStyle(
          color: Color(0xFF294538),
          fontSize: 8,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: label.width - 12);
    orderLabel.paint(
      canvas,
      Offset(
        label.center.dx - orderLabel.width / 2,
        label.center.dy - orderLabel.height / 2,
      ),
    );
    _drawPanel(
      canvas,
      Rect.fromLTWH(x + 40, top + 8, 18, 30),
      const Color(0xFFF2E8D8),
      4,
    );
    canvas.drawRect(
      Rect.fromLTWH(x + 41, top + 24, 16, 12),
      Paint()..color = const Color(0xFF70412E),
    );
  }

  void _drawCounter(Canvas canvas, double width, double height) {
    final counter = Rect.fromLTWH(0, height * 0.64, width, height * 0.25);
    canvas.drawRect(counter, Paint()..color = const Color(0xFF80593D));
    canvas.drawRect(
      Rect.fromLTWH(0, counter.top, width, 11),
      Paint()..color = const Color(0xFF332B25),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, counter.top + 11, width, 5),
      Paint()..color = const Color(0xFFC49A68),
    );
    for (var x = 12.0; x < width; x += 22) {
      canvas.drawRect(
        Rect.fromLTWH(x, counter.top + 19, 3, counter.height - 25),
        Paint()..color = const Color(0x44784C31),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, counter.bottom - 8, width, 8),
      Paint()..color = const Color(0xFF483326),
    );
  }

  void _drawPanel(Canvas canvas, Rect rect, Color color, double radius) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()..color = color,
    );
  }
}
