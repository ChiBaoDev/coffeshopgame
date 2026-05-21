import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../game/my_game.dart';
import '../map/wall.dart';
import 'package:coffeeshopgame/state/game_flags.dart';
import 'package:coffeeshopgame/object/chat_bubble.dart';

enum PlayerState { idleDown, idleRight, idleUp, walkDown, walkRight, walkUp }

class Player extends SpriteAnimationGroupComponent<PlayerState>
    with KeyboardHandler, HasGameRef<MyGame>, CollisionCallbacks {
  Player({Vector2? position})
      : super(
          position: position ?? Vector2.zero(),
          size: Vector2(64, 64),
          anchor: Anchor.bottomCenter,
        );

  final double speed = 200;
  final _pressed = <LogicalKeyboardKey>{};
  Vector2 _lastMove = Vector2.zero();

  // Cờ chặn 4 hướng
  bool blockLeft = false;
  bool blockRight = false;
  bool blockUp = false;
  bool blockDown = false;

  ChatBubble? _carryBubble;

  @override
  Future<void> onLoad() async {
    // Hitbox ở chân
    add(
      RectangleHitbox.relative(
        Vector2(0.6, 0.8),
        parentSize: size,
        anchor: Anchor.bottomCenter,
        position: Vector2(size.x * 0.5, size.y * 0.5),
      )
        ..collisionType = CollisionType.active
        ..debugMode = false
        ..debugColor = Colors.green,
    );

    // === animations ===
    final idleDown = await gameRef.loadSpriteAnimation(
      'tile000.png',
      SpriteAnimationData.sequenced(
        amount: 6,
        stepTime: 0.2,
        textureSize: Vector2(48, 48),
      ),
    );
    final idleRight = await gameRef.loadSpriteAnimation(
      'tile001.png',
      SpriteAnimationData.sequenced(
        amount: 6,
        stepTime: 0.2,
        textureSize: Vector2(48, 48),
      ),
    );
    final idleUp = await gameRef.loadSpriteAnimation(
      'tile002.png',
      SpriteAnimationData.sequenced(
        amount: 6,
        stepTime: 0.2,
        textureSize: Vector2(48, 48),
      ),
    );
    final walkDown = await gameRef.loadSpriteAnimation(
      'tile003.png',
      SpriteAnimationData.sequenced(
        amount: 6,
        stepTime: 0.12,
        textureSize: Vector2(48, 48),
      ),
    );
    final walkRight = await gameRef.loadSpriteAnimation(
      'tile004.png',
      SpriteAnimationData.sequenced(
        amount: 6,
        stepTime: 0.12,
        textureSize: Vector2(48, 48),
      ),
    );
    final walkUp = await gameRef.loadSpriteAnimation(
      'tile005.png',
      SpriteAnimationData.sequenced(
        amount: 6,
        stepTime: 0.12,
        textureSize: Vector2(48, 48),
      ),
    );

    animations = {
      PlayerState.idleDown: idleDown,
      PlayerState.idleRight: idleRight,
      PlayerState.idleUp: idleUp,
      PlayerState.walkDown: walkDown,
      PlayerState.walkRight: walkRight,
      PlayerState.walkUp: walkUp,
    };
    current = PlayerState.idleDown;
  }

  @override
  bool onKeyEvent(KeyEvent e, Set<LogicalKeyboardKey> keysPressed) {
    if (e is KeyDownEvent) _pressed.add(e.logicalKey);
    if (e is KeyUpEvent) _pressed.remove(e.logicalKey);
    return true;
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Clamp dt để tránh nhảy xa khi resume
    final double safeDt = (dt > 0.05) ? 0.016 : dt;

    // 1) Lấy đầu vào...
    double dx = gameRef.joyDir.x;
    double dy = gameRef.joyDir.y;

    const double deadZone = 0.22;
    if (gameRef.joyDir.length2 < deadZone * deadZone) {
      dx = 0;
      dy = 0;
      if (_pressed.contains(LogicalKeyboardKey.arrowLeft) ||
          _pressed.contains(LogicalKeyboardKey.keyA)) dx -= 1;
      if (_pressed.contains(LogicalKeyboardKey.arrowRight) ||
          _pressed.contains(LogicalKeyboardKey.keyD)) dx += 1;
      if (_pressed.contains(LogicalKeyboardKey.arrowUp) ||
          _pressed.contains(LogicalKeyboardKey.keyW)) dy -= 1;
      if (_pressed.contains(LogicalKeyboardKey.arrowDown) ||
          _pressed.contains(LogicalKeyboardKey.keyS)) dy += 1;
    } else {
      if (dx.abs() < deadZone) dx = 0;
      if (dy.abs() < deadZone) dy = 0;
    }

    final move = Vector2(dx, dy);

    if (move.length2 > 0) {
      final unit = move.normalized();
      _lastMove.setFrom(unit);

      final step = unit * speed * safeDt;

      // Di chuyển tách trục, vẫn dùng cờ block
      // → đi chéo sẽ "trượt" dọc tường, không lao xuyên 1 phát
      if (step.x < 0 && !blockLeft) {
        position.x += step.x;
      } else if (step.x > 0 && !blockRight) {
        position.x += step.x;
      }

      if (step.y < 0 && !blockUp) {
        position.y += step.y;
      } else if (step.y > 0 && !blockDown) {
        position.y += step.y;
      }

      // chọn animation
      final ax = dx.abs();
      final ay = dy.abs();
      if (ax > ay) {
        current = PlayerState.walkRight;
        if (dx < 0 && scale.x > 0) scale.x = -scale.x;
        if (dx > 0 && scale.x < 0) scale.x = -scale.x;
      } else {
        if (dy < 0) {
          current = PlayerState.walkUp;
        } else if (dy > 0) {
          current = PlayerState.walkDown;
        }
      }
    } else {
      switch (current) {
        case PlayerState.walkRight:
          current = PlayerState.idleRight;
          break;
        case PlayerState.walkUp:
          current = PlayerState.idleUp;
          break;
        case PlayerState.walkDown:
          current = PlayerState.idleDown;
          break;
        default:
          break;
      }
    }

    // Bubble cầm ly
    if (GameFlags.donePressed) {
      _ensureCarryBubble();
    } else {
      _removeCarryBubble();
    }
  }

  // =====================
  // COLLISION VỚI WALL
  // =====================
  @override
  void onCollisionStart(Set<Vector2> points, PositionComponent other) {
    super.onCollisionStart(points, other);

    if (other is Wall) {
      // Tính vector pháp tuyến từ các điểm va chạm
      Vector2 normal = Vector2.zero();
      if (points.length >= 2) {
        double minX = points.first.x;
        double maxX = points.first.x;
        double minY = points.first.y;
        double maxY = points.first.y;

        for (final p in points) {
          minX = math.min(minX, p.x);
          maxX = math.max(maxX, p.x);
          minY = math.min(minY, p.y);
          maxY = math.max(maxY, p.y);
        }

        final overlapW = maxX - minX;
        final overlapH = maxY - minY;

        // Xác định pháp tuyến dựa trên mặt nào có overlap nhỏ hơn
        // overlap nhỏ hơn → va chạm trên mặt đó (ví dụ: overlapH nhỏ → va chạm trên/dưới)
        if (overlapW > overlapH) {
          // Va chạm theo phương dọc (trên/dưới)
          // Kiểm tra player ở phía nào của tường
          final playerCenter = absoluteCenter;
          final wallCenter = other.absoluteCenter;
          if (playerCenter.y < wallCenter.y) {
            // player ở trên tường → block down (không thể đi xuống)
            blockDown = true;
          } else {
            // player ở dưới tường → block up (không thể đi lên)
            blockUp = true;
          }
        } else {
          // Va chạm theo phương ngang (trái/phải)
          final playerCenter = absoluteCenter;
          final wallCenter = other.absoluteCenter;
          if (playerCenter.x < wallCenter.x) {
            // player ở bên trái tường → block right (không thể sang phải)
            blockRight = true;
          } else {
            // player ở bên phải tường → block left (không thể sang trái)
            blockLeft = true;
          }
        }
      } else {
        // fallback: dùng hướng di chuyển
        if (_lastMove.x.abs() > _lastMove.y.abs()) {
          if (_lastMove.x < 0) blockLeft = true;
          if (_lastMove.x > 0) blockRight = true;
        } else {
          if (_lastMove.y < 0) blockUp = true;
          if (_lastMove.y > 0) blockDown = true;
        }
      }
    }
  }

  @override
  void onCollisionEnd(PositionComponent other) {
    super.onCollisionEnd(other);
    if (other is Wall) {
      // đơn giản: reset, frame sau nếu còn đụng tường khác
      // thì onCollisionStart sẽ bật lại cờ tương ứng
      blockLeft = blockRight = blockUp = blockDown = false;
    }
  }

  // =====================
  // BUBBLE "🥤"
  // =====================
  void _ensureCarryBubble() {
    if (_carryBubble == null || !_carryBubble!.isMounted) {
      _carryBubble = ChatBubble(
        message: '🥤',
        autoHideSeconds: 0,
        yOffset: 50,
        xOffset: 87,
        maxWidth: 70,
        textScale: 2.0,
        bubbleScale: 0.01,
      );
      add(_carryBubble!);
    }
  }

  void _removeCarryBubble() {
    if (_carryBubble != null && _carryBubble!.isMounted) {
      _carryBubble!.removeNow();
    }
    _carryBubble = null;
  }
}
