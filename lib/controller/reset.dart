// lib/controller/reset.dart
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:coffeeshopgame/object/Cup.dart';
import 'package:flutter/foundation.dart';

class ResetButton extends SpriteComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  final String assetName;
  final double posXPct, posYPct;
  final double widthPx, heightPx;

  ResetButton({
    this.assetName = 'reset.png',
    this.posXPct = 0.90,
    this.posYPct = 0.08,
    this.widthPx = 96,
    this.heightPx = 40,
  }) : super(priority: 10000, anchor: Anchor.topCenter) ;

  @override
  Future<void> onLoad() async {
    size = Vector2(widthPx, heightPx);
    sprite = Sprite(await gameRef.images.load(assetName));
    position = Vector2(gameRef.size.x * posXPct, gameRef.size.y * posYPct);

    // ✅ Thêm hitbox chữ nhật đúng kích thước để bắt tap chắc chắn
    add(RectangleHitbox());

    opacity = 0;
  }
  // 👉 THÊM 2 HÀM NÀY
  void show() => opacity = 1;
  void hide() => opacity = 0;
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    position = Vector2(size.x * posXPct, size.y * posYPct);
  }

 // 👉 PUBLIC API: gọi reset bằng code
  void performReset() {
    int count = 0;

    void resetFrom(Component root) {
      if (root is Cup) {
        root.setFillLevel(0);
        count++;
      }
      for (final child in root.children) {
        resetFrom(child);
      }
    }

    resetFrom(gameRef);
    debugPrint('[ResetButton] performReset -> reset $count cup(s)');
  }

  @override
  void onTapDown(TapDownEvent event) {
    performReset(); // dùng chung logic
  }

}
