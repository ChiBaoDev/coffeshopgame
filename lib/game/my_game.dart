// lib/game/my_game.dart
import 'package:coffeeshopgame/map/start_scene.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import '../map/world_map.dart';
import '../map/bar_scene.dart';

class MyGame extends FlameGame
    with HasKeyboardHandlerComponents, HasCollisionDetection {

  final Vector2 joyDir = Vector2.zero();

  // 👉 Field router để chỗ khác gọi gameRef.router
  late final RouterComponent router;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    router = RouterComponent(
      initialRoute: 'start',           // 👉 vào StartScene trước
      routes: {
        'start'    : Route(() => StartScene()),
        'overworld': Route(() => WorldMap(start: Vector2(600, 185))),
        'bar'      : Route(() => BarScene()),
      },
    );
    add(router);
  }
}
