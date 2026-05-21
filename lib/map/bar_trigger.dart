// lib/game/bar_trigger.dart
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import '../game/my_game.dart';
import '../character/player.dart';

class BarTrigger extends RectangleComponent
    with CollisionCallbacks, HasGameRef<MyGame> {
  BarTrigger({required super.position, required super.size})
      : super(
          anchor: Anchor.topLeft,
          paint: Paint()..color = const Color.fromARGB(0, 0, 255, 255),
        ) {
    add(RectangleHitbox()..collisionType = CollisionType.passive);
    debugMode = false;
    debugColor = const Color(0xFF00FF00);
  }

  bool _entered = false;

  @override
  void onCollisionStart(Set<Vector2> points, PositionComponent other) {
    super.onCollisionStart(points, other);
    if (_entered || other is! Player) return;
    _entered = true;

    // Tắt overlay + reset hướng joystick để không “kẹt”
    gameRef.overlays.remove('joystick');
    gameRef.joyDir.setZero();

    // Vào Bar
    gameRef.router.pushNamed('bar');

    // (tùy) nếu cần cho phép vào lại sau này:
     Future.microtask(() => _entered = false);
  }
}
