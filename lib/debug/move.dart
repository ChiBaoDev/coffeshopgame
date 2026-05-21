// lib/debug/move.dart

import 'package:flame/components.dart';

class WP {
  final double x, y;
  final String? look;
  final double wait;
  const WP(this.x, this.y, {this.look, this.wait = 0});
  Vector2 v() => Vector2(x, y);
}

class MoveBook {
  static final Map<String, List<WP>> _routes = {
    'S1': [
      WP(246, 153, look: 'down'),
      WP(246, 295, look: 'right'),
      WP(407, 295, look: 'up'),
      WP(407, 235, look: 'up'),
    ],
    'S2': [
      WP(246, 153, look: 'down'),
      WP(246, 295, look: 'right'),
      WP(600, 295, look: 'up'),
      WP(600, 235, look: 'up'),
    ],
    'S3': [
     WP(246, 153, look: 'down'),
     WP(246, 261, look: 'left'),
     WP(170, 261, look: 'down'),
     WP(170, 360, look: 'right'),
    ],
    'S4': [
     WP(246, 153, look: 'down'),
     WP(246, 310, look: 'right'),
     WP(570, 310, look: 'down'),
     WP(570, 360, look: 'right'),
    ],
  };

  static List<WP> forSeat(String seatId) =>
      _routes[seatId]?.map((e) => WP(e.x, e.y, look: e.look, wait: e.wait)).toList() ?? <WP>[];

  // 🔹 Danh sách seatId
  static List<String> allSeats() => _routes.keys.toList(growable: false);

  // 🔹 Toạ độ spawn (điểm đầu route)
  static Vector2 spawnPos(String seatId) {
    final r = _routes[seatId];
    if (r == null || r.isEmpty) return Vector2.zero();
    final first = r.first;
    return Vector2(first.x, first.y);
  }

  // 🔹 Toạ độ ghế (điểm cuối route)
  static Vector2 seatPos(String seatId) {
    final r = _routes[seatId];
    if (r == null || r.isEmpty) return Vector2.zero();
    final last = r.last;
    return Vector2(last.x, last.y);
  }
}
