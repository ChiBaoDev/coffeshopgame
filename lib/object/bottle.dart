// lib/game/bottle.dart
import 'package:coffeeshopgame/database/database.dart';
import 'package:coffeeshopgame/map/bar_scene.dart';
import 'package:coffeeshopgame/object/label.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/effects.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/animation.dart';

import 'Cup.dart';

class Bottle extends SpriteComponent
    with HasGameRef, DragCallbacks, CollisionCallbacks {
  final String assetName;
  final String tiltSuffix;
  final Vector2 posPct;
  final double widthPx;
  final double heightPx;
  final String color;  
  final String Btname;
   Label? label; 
  Bottle({
    required this.assetName,
    required this.posPct,
    required this.color,     
    required this.Btname,  
    this.widthPx = 72,
    this.heightPx = 72,
    this.tiltSuffix = "1",
  }) : super(priority: 10, anchor: Anchor.bottomCenter);

  late Sprite _normal, _tilted;
  late Vector2 _homePos;
  int _basePriority = 10;
  bool _dragging = false;

  String _tiltedName(String name) {
    final i = name.lastIndexOf('.');
    if (i <= 0) return '$name$tiltSuffix';
    return '${name.substring(0, i)}$tiltSuffix${name.substring(i)}';
  }
  // helper: tìm BarScene tổ tiên
  BarScene? _findBarScene() {
    Component? p = parent;
    while (p != null) {
      if (p is BarScene) return p;
      p = p.parent;
    }
    return null;
  }
  @override
  Future<void> onLoad() async {
    _normal = Sprite(await gameRef.images.load(assetName));
    _tilted = Sprite(await gameRef.images.load(_tiltedName(assetName)));
    sprite = _normal;

    size = Vector2(widthPx, heightPx);
    _homePos = Vector2(gameRef.size.x * posPct.x, gameRef.size.y * posPct.y);
    position = _homePos.clone();
    _basePriority = priority;

    add(RectangleHitbox());
  }

  @override
  void onGameResize(Vector2 newSize) {
    super.onGameResize(newSize);
    _homePos = Vector2(newSize.x * posPct.x, newSize.y * posPct.y);
    if (!_dragging) position = _homePos.clone();

    // cập nhật vị trí label nếu đang hiển thị
    if (label?.parent != null) {
      label!.position = Vector2(gameRef.size.x * 0.75, gameRef.size.y * 0.33);
    }
  }

  @override
  void onDragStart(DragStartEvent e) {
    super.onDragStart(e);
    _dragging = true;
    sprite = _tilted;
    priority = _basePriority + 100;
     final uiColor = colorFromName(color);
    // tạo label hello ở góc trái (toạ độ theo BarScene)
    label ??= Label(
      pos: Vector2(gameRef.size.x * 0.7, gameRef.size.y * 0.33),
      text: displayNameFromBtname(Btname),
      fontSize: 40,
      color:  uiColor,
       showShadow: false,   // <- tắt bóng// bật nền mờ để chắc chắn thấy
    );

    // add vào chính BarScene (giống Bottle/Exit/Reset)
    final scene = _findBarScene();
    if (scene != null && label!.parent == null) {
      scene.add(label!);
      // debug
       print('[Bottle] Added Label to BarScene at ${label!.position}');
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent e) {
    if (_dragging) {
      position.add(e.localDelta);
    }
  }

  @override
  void onDragEnd(DragEndEvent e) {
    super.onDragEnd(e);
    return _endDrag();
  }
  @override
  void onDragCancel(DragCancelEvent e) {
    super.onDragCancel(e);
    return _endDrag();
  }

  void _endDrag() {
    if (!_dragging) return;
    _dragging = false;
    sprite = _normal;
    priority = _basePriority;

    label?.removeFromParent(); // ẩn

    add(MoveEffect.to(
      _homePos.clone(),
      EffectController(duration: 0.18, curve: Curves.easeOut),
    ));
  }

  // ✅ Xử lý va chạm với Cup
  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is Cup) {
      other.increaseFillBy(btname: Btname, colorName: color);
    }
  }
}
