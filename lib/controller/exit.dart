import 'dart:io';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

/// Nút thoát dạng sprite, bám theo viewport (HUD).
class ExitButton extends SpriteComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  /// Tỉ lệ vị trí theo viewport (0..1). Dùng 2 số để tránh default non-const.
  final double posXPct;
  final double posYPct;
// helper nhỏ
bool get _isMobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  /// Kích thước pixel của nút.
  final double widthPx;
  final double heightPx;

  /// Tên ảnh nút (đã khai báo trong pubspec.yaml).
  final String assetName;

  ExitButton({
    this.assetName = 'nutthoat.png',
    this.posXPct = 0.95,   // góc phải trên
    this.posYPct = 0.06,
    this.widthPx = 120,
    this.heightPx = 48,
  }) : super(priority: 10000, anchor: Anchor.topRight);

  @override
  Future<void> onLoad() async {             // vẽ theo HUD
    size = Vector2(widthPx, heightPx);
    sprite = Sprite(await gameRef.images.load(assetName));

    // Đặt vị trí theo tỉ lệ viewport
    position = Vector2(gameRef.size.x * posXPct, gameRef.size.y * posYPct);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    position = Vector2(size.x * posXPct, size.y * posYPct);
  }

  
@override
void onTapDown(TapDownEvent event) {
  // chỉ bật joystick nếu là mobile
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
