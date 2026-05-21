// lib/map/map_background.dart
import 'package:coffeeshopgame/character/Customer.dart';
import 'package:coffeeshopgame/debug/move.dart';
import 'package:coffeeshopgame/state/game_flags.dart';
import 'package:flame/components.dart';
import 'package:flame_tiled/flame_tiled.dart';
import 'wall.dart';
import 'bar_trigger.dart';
import 'package:coffeeshopgame/controller/open.dart';
import 'package:coffeeshopgame/debug/customer_spawner.dart';


class MapBackground extends PositionComponent with HasGameRef {
  late TiledComponent map;

  // 👇 THÊM field này để dùng trong onOpenStart/onOpenEnd
  CustomerSpawner? _spawner;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    map = await TiledComponent.load('map.tmx', Vector2.all(32));
    map.scale = Vector2(0.8, 0.41);
    add(map);
    GameFlags.registerSeats(MoveBook.allSeats());
    final collisionLayer = map.tileMap.getLayer<ObjectGroup>('collision');
    if (collisionLayer != null) {
      for (final o in collisionLayer.objects) {
        final pos  = Vector2(o.x * map.scale.x, o.y * map.scale.y);
        final size = Vector2(o.width * map.scale.x, o.height * map.scale.y);
        add(Wall(position: pos, size: size));
      }
    }

    final triggerLayer = map.tileMap.getLayer<ObjectGroup>('triggers');
    if (triggerLayer != null) {
      for (final o in triggerLayer.objects) {
        final pos  = Vector2(o.x * map.scale.x, o.y * map.scale.y);
        final size = Vector2(o.width * map.scale.x, o.height * map.scale.y);
        add(BarTrigger(position: pos, size: size));
      }
    }

   add(
  OpenButton(
    worldPos: Vector2(230, 130),
    buttonSize: Vector2(72, 72),
    assetName: 'open.png',

    // ⬇️ dùng thời gian mở cửa của màn hiện tại
    openDuration: GameFlags.openTime,

    onOpenStart: () {
      _spawner?.removeFromParent();

      _spawner = CustomerSpawner(
        // ⬇️ số khách của màn hiện tại
        total: GameFlags.customersPerShift,

        // ⬇️ tổng thời gian sinh khách theo màn
        totalDuration: GameFlags.spawnTotalTime,

        spawnImmediately: true,
        addTo: this,

        // ⬇️ thời gian chờ trên ghế
        seatWaitSeconds: GameFlags.seatWaitSeconds,

        // ⬇️ thời gian bong bóng order
        orderBubbleDuration: GameFlags.orderBubbleDuration,
      );

      add(_spawner!);
      _spawner!.start();
    },

    onOpenEnd: () {
      _spawner?.stop();

      for (final c in children.whereType<Customer>()) {
        c.leaveNow(sayBye: false);
      }

      // ✅ reset ghế khi đóng quán
      GameFlags.resetSeats();
    },
  ),
);
  }
}
