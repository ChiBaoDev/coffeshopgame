// lib/game/empty_cup.dart
import 'package:coffeeshopgame/controller/reset.dart';
import 'package:coffeeshopgame/database/database.dart';
import 'package:coffeeshopgame/state/game_flags.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'package:coffeeshopgame/controller/done.dart';
class Cup extends SpriteComponent with HasGameRef, CollisionCallbacks {
  final Vector2 posPct;
  final double widthPx;
  final double heightPx;
  String? _recipeNameVi;
  String? get recipeNameVi => _recipeNameVi;
  final Map<int, Vector2> waterOffsetPerLevel;
  final List<String> _poured = [];
  Cup({
    required this.posPct,
    this.widthPx = 72,
    this.heightPx = 72,
    this.waterOffsetPerLevel = const {},
  }) : super(priority: 10, anchor: Anchor.bottomCenter);

  // Sprites nền ly theo level
  late Sprite _empty;
  // ignore: unused_field
  late Sprite _oneThird;
  // ignore: unused_field
  late Sprite _twoThirds;
  // ignore: unused_field
  late Sprite _full;

  // Sprites lớp nước theo level (overlay)
  late Sprite _oneThirdWater;
  late Sprite _twoThirdsWater;
  late Sprite _fullWater;

  // Lớp overlay nước
  late SpriteComponent _waterLayer;

  int _level = 0;                // 0=rỗng, 1=1/3, 2=2/3, 3=đầy
  Color _waterColor = const Color(0xFF1E88E5); 

  @override
  Future<void> onLoad() async {
    // Load sprites nền ly
    _empty     = Sprite(await gameRef.images.load('cailydai.png'));
    _oneThird  = Sprite(await gameRef.images.load('cailydai_1phan3.png'));
    _twoThirds = Sprite(await gameRef.images.load('cailydai_2phan3.png'));
    _full      = Sprite(await gameRef.images.load('cailydai_full.png'));

    // Load sprites nước (overlay)
    _oneThirdWater  = Sprite(await gameRef.images.load('cailydai_1phan3_water.png'));
    _twoThirdsWater = Sprite(await gameRef.images.load('cailydai_2phan3_water.png'));
    _fullWater      = Sprite(await gameRef.images.load('cailydai_full_water.png'));

    // Thiết lập kích thước & vị trí
    size = Vector2(widthPx, heightPx);
    position = Vector2(gameRef.size.x * posPct.x, gameRef.size.y * posPct.y);

    // Ly ban đầu rỗng
    sprite = _empty;

    // Lớp nước: cần sprite ngay khi add để tránh assert; ẩn khi level=0
    _waterLayer = SpriteComponent(
      sprite: _fullWater,       // sprite tạm, sẽ thay theo level
      size: size,
      anchor: anchor,
      priority: priority + 1,
      position: Vector2.zero(),
    )..opacity = 0;

    add(RectangleHitbox());
    add(_waterLayer);
  }
  // Gọi từ Bottle: truyền Btname (để nhận diện công thức) và colorName (để tô màu)
void increaseFillBy({required String btname, required String colorName}) {
  final incoming = colorFromName(colorName);

  if (_level == 0) {
    _waterColor = incoming;
  } else if (_level < 3) {
    _waterColor = mixColor(_waterColor, _level.toDouble(), incoming, 1.0);
  }

  if (_poured.length < 3) _poured.add(btname);

  if (_level < 3) _level++;
  setFillLevel(_level);

  // ✅ Khi đầy (3/3): nhận diện & LUÔN lưu GameFlags (dù đúng/sai)
  if (_level == 3) {
    final recipeKey = detectRecipeByIngredients(_poured); // 'tra_sua' | 'thuoc doc' | null
    if (recipeKey != null && recipeKey != 'thuoc doc') {
      final vi = displayNameFromRecipeKey(recipeKey);
      _recipeNameVi = vi;

      GameFlags.setCompletedDrink(
        valid: true,
        recipeKey: recipeKey,
        recipeNameVi: vi,
        pouredSeq: List<String>.from(_poured),
      );
      print('[Cup] Hoàn thành: $_recipeNameVi với $_poured');
    } else {
      // ❌ Không khớp công thức: vẫn lưu để còn trừ điểm khi giao
      _recipeNameVi = null;

      const wrongKey = 'thuoc doc';     // giữ đúng key bạn đang dùng
      const wrongVi  = 'Thuốc độc';     // tên hiển thị khi pha sai

      GameFlags.setCompletedDrink(
        valid: false,
        recipeKey: wrongKey,
        recipeNameVi: wrongVi,
        pouredSeq: List<String>.from(_poured),
      );
      print('[Cup] Không khớp công thức: $_poured -> lưu $wrongVi');
    }
  }
}
 void setFillLevel(int level) {
    _level = level.clamp(0, 3);
    sprite = _empty;

    if (_level == 0) {
      _waterLayer.opacity = 0;
      _poured.clear();
      _recipeNameVi = null; 
      GameFlags.resetDrink();
       GameFlags.resetDone();
      _waterLayer.paint.colorFilter = null;
    } else {
      _waterLayer.opacity = 1;
      switch (_level) {
        case 1: _waterLayer.sprite = _oneThirdWater;  break;
        case 2: _waterLayer.sprite = _twoThirdsWater; break;
        case 3: _waterLayer.sprite = _fullWater;      break;
      }
      _waterLayer
        ..size = size
        ..anchor = anchor
        ..position = Vector2.zero();

      _waterLayer.paint.colorFilter =
          ColorFilter.mode(_waterColor, BlendMode.srcIn);

      final off = waterOffsetPerLevel[_level];
      if (off != null) _waterLayer.position.add(off);
    }

    _updateActionButtonsVisibility(); // 👈 bật/tắt cả Reset & Done
  }
// Tiện: dùng luôn ngoài chỗ khác nếu cần
  bool get isFull => _level == 3;

  void _updateActionButtonsVisibility() {
    // 1) Gom tất cả Cup
    final cups = <Cup>[];
    void collectCups(Component node) {
      if (node is Cup) cups.add(node);
      for (final c in node.children) collectCups(c);
    }
    collectCups(gameRef);
    final anyFull = cups.any((c) => c.isFull);
    print('[Cup.debug] cups=${cups.length}, anyFull=$anyFull');

    // 2) Ưu tiên viewport trước
    final vpReset = gameRef.camera.viewport.children.whereType<ResetButton>().toList();
    final vpDone  = gameRef.camera.viewport.children.whereType<DoneButton>().toList();

    if (vpReset.isNotEmpty || vpDone.isNotEmpty) {
      for (final b in vpReset) b.opacity = anyFull ? 1 : 0;
      for (final b in vpDone)  b.opacity = anyFull ? 1 : 0;
      return;
    }

    // 3) Fallback: quét toàn cây
    final allReset = <ResetButton>[];
    final allDone  = <DoneButton>[];
    void collectButtons(Component node) {
      if (node is ResetButton) allReset.add(node);
      if (node is DoneButton)  allDone.add(node);
      for (final c in node.children) collectButtons(c);
    }
    collectButtons(gameRef);

    for (final b in allReset) b.opacity = anyFull ? 1 : 0;
    for (final b in allDone)  b.opacity = anyFull ? 1 : 0;
  }
}
