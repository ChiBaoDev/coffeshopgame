// lib/game/world_map.dart
import 'package:flame/components.dart';
import 'package:coffeeshopgame/map/map_background.dart';
import '../character/player.dart';


class WorldMap extends MapBackground {
  final Vector2 start;
  WorldMap({required this.start});

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    

    // Player
    final player = Player(position: start)..size = Vector2.all(160);
    add(player);
    
  }
}
