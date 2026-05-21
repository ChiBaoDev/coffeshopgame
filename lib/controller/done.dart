// lib/controller/done.dart
import 'dart:io';

import 'package:coffeeshopgame/state/game_flags.dart';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

class DoneButton extends SpriteComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  final String assetName;
  final double posXPct, posYPct;
  final double widthPx, heightPx;
  DoneButton({
    this.assetName = 'done.png',   // => dùng hình nền xanh chữ DONE
    this.posXPct = 0.78,           // đặt cạnh nút reset, tuỳ bạn chỉnh
    this.posYPct = 0.08,
    this.widthPx = 96,
    this.heightPx = 40,
  }) : super(priority: 10000, anchor: Anchor.topCenter);

  @override
  Future<void> onLoad() async {
    size = Vector2(widthPx, heightPx);
    sprite = Sprite(await gameRef.images.load(assetName));
    position = Vector2(gameRef.size.x * posXPct, gameRef.size.y * posYPct);

    // hitbox để nhận tap chuẩn
    add(RectangleHitbox());

    // mặc định ẩn như nút reset
    opacity = 0;
  }

  // API giống ResetButton
  void show() => opacity = 1;
  void hide() => opacity = 0;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    position = Vector2(size.x * posXPct, size.y * posYPct);
  }

   @override
  void onTapDown(TapDownEvent event) {
    // ✅ đánh dấu đã bấm Done
    GameFlags.setDone(true);

    // chỉ bật joystick nếu là mobile
    final _isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (_isMobile) {
      if (!gameRef.overlays.isActive('joystick')) {
        gameRef.overlays.add('joystick');
      }
    }

    final router = gameRef.children.whereType<RouterComponent>().first;
    if (router.canPop()) {
      router.pop();
    } else {
      router.pushNamed('overworld'); // fallback
    }
  }
}
