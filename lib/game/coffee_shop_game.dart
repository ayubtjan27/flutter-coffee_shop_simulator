/* mobile_apps\coffee_shop_simulator\lib\game\coffee_shop_game.dart */

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import '../models/biodata_model.dart';

class CoffeeShopGame extends FlameGame with TapCallbacks {
  BiodataModel biodata;
  final Future<void> Function(BiodataModel updated)? onProgressChanged;

  late final TextPaint _titlePaint;
  late final TextPaint _hudPaint;

  CoffeeShopGame({
    required this.biodata,
    this.onProgressChanged,
  });

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _titlePaint = TextPaint(
      style: const TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.bold,
      ),
    );
    _hudPaint = TextPaint(
      style: const TextStyle(
        color: Color(0xFFFFE0B2),
        fontSize: 15,
      ),
    );
  }

  @override
  void render(Canvas canvas) {
    canvas.drawColor(const Color(0xFF2C1810), BlendMode.src);
    super.render(canvas);

    _titlePaint.render(
      canvas,
      '${biodata.businessName} - Hari ${biodata.dayCount}',
      Vector2(24, 32),
    );
    _hudPaint.render(
      canvas,
      'Barista: ${biodata.displayName} | Saldo: Rp ${biodata.balance.toStringAsFixed(0)} | Kopi Terjual: ${biodata.cupsSold}',
      Vector2(24, 68),
    );
    _hudPaint.render(
      canvas,
      'Tap layar untuk mensimulasikan 1 gelas kopi terjual (+Rp 25.000)',
      Vector2(24, 100),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);

    const cupPrice = 25000.0;
    final nextCups = biodata.cupsSold + 1;
    final nextBalance = biodata.balance + cupPrice;
    final nextExp = biodata.exp + 15;

    biodata = BiodataModel(
      id: biodata.id,
      playerCode: biodata.playerCode,
      displayName: biodata.displayName,
      businessName: biodata.businessName,
      categoryCode: biodata.categoryCode,
      categoryName: biodata.categoryName,
      bio: biodata.bio,
      level: biodata.level,
      exp: nextExp,
      cash: nextBalance.round(),
      reputation: biodata.reputation,
      businessListingId: biodata.businessListingId,
      tagline: biodata.tagline,
      districtZone: biodata.districtZone,
      seatingCapacity: biodata.seatingCapacity,
      isOpen: biodata.isOpen,
      businessLevel: biodata.businessLevel,
      playerLevel: biodata.playerLevel,
      balance: nextBalance,
      cupsSold: nextCups,
      dayCount: biodata.dayCount,
      stamina: (biodata.stamina - 5).clamp(0, biodata.maxStamina),
      maxStamina: biodata.maxStamina,
    );

    onProgressChanged?.call(biodata);
  }
}
