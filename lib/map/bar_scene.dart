// lib/game/bar_scene.dart
import 'package:coffeeshopgame/controller/done.dart';
import 'package:coffeeshopgame/controller/exit.dart';
import 'package:coffeeshopgame/controller/reset.dart';
import 'package:coffeeshopgame/object/book.dart';
import 'package:coffeeshopgame/state/game_flags.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import '../object/Cup.dart';
import '../object/bottle.dart';

class BarScene extends PositionComponent
    with HasGameRef, KeyboardHandler, TapCallbacks {
  @override
  Future<void> onLoad() async {
    // phủ full màn để nhận tap khắp ảnh
    size = gameRef.size;
    position = Vector2.zero();
    anchor = Anchor.topLeft;
    
    final img = await gameRef.images.load('bar.png'); // nhớ khai báo trong pubspec.yaml
    add(
      SpriteComponent(
        sprite: Sprite(img),
        size: gameRef.size,
        position: Vector2.zero(),
        anchor: Anchor.topLeft,
      ),
    );
    add(ExitButton(
        assetName: 'nutthoat.png',
        posXPct: 0.965,   // chỉnh tuỳ ý
        posYPct: 0.06,
        widthPx: 120,
        heightPx: 100,
      ));
     add(ResetButton(
        assetName: 'reset_white.png',
        posXPct: 0.58,   // chỉnh tuỳ ý
        posYPct: 0.7,
        widthPx: 60,
        heightPx: 45,
      ));
      add(DoneButton(
            assetName: 'done.png',
            posXPct: 0.5,   
            posYPct: 0.5,
            widthPx: 100,
            heightPx: 70,
          ));
     add(Cup(
      posPct: Vector2(0.50, 0.88),  // canh lại cho đúng vị trí trên mặt quầy
      widthPx: 100,
      heightPx: 100,
       waterOffsetPerLevel: {
        1: Vector2(50, 100),  // bù lên 2px cho 1/3
        2: Vector2(50, 100),  // bù lên 1px cho 2/3
        3: Vector2(50,  100),  // full không bù
      },
    ));
    add(Bottle(
      assetName: 'tile007.png',        
      posPct: Vector2(0.12, 0.22),
      widthPx: 80,
      heightPx: 80,
      color: 'black',  
      Btname: 'vang'               // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile018.png',        // ảnh thẳng
      posPct: Vector2(0.18, 0.22),
      widthPx: 80,
      heightPx: 80,
      color: 'brown', 
      Btname: 'tao'                // -> load nghiêng: tile0301_green.png
    ));
     add(Bottle(
      assetName: 'tile006.png',        // ảnh thẳng
      posPct: Vector2(0.24, 0.22),
       widthPx: 80,
      heightPx: 80,
      color: 'blue',  
      Btname: 'nuocloc'               // -> load nghiêng: tile0301_green.png
    ));
     add(Bottle(
      assetName: 'tile024.png',        // ảnh thẳng
      posPct: Vector2(0.3, 0.22),
       widthPx: 80,
      heightPx: 80,
       color: 'black',     
       Btname: 'cafe'              // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile027.png',        // ảnh thẳng
      posPct: Vector2(0.36, 0.22),
     widthPx: 80,
      heightPx: 80,
      color: 'white',     
      Btname: 'volka'            // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile030.png',        // ảnh thẳng
      posPct: Vector2(0.42, 0.22),
       widthPx: 80,
      heightPx: 80,
      color: 'brown',   
      Btname: 'le'              // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile048.png',        // ảnh thẳng
      posPct: Vector2(0.48, 0.22),
       widthPx: 80,
      heightPx: 80,
      color: 'orange', 
      Btname: 'cam'                // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile051.png',        // ảnh thẳng
      posPct: Vector2(0.54, 0.22),
      widthPx: 80,
      heightPx: 80,
      color: 'pink',   
      Btname: 'hoahong'              // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile066.png',        // ảnh thẳng
      posPct: Vector2(0.61, 0.22),
       widthPx: 80,
      heightPx: 80,
      color: 'red',          
      Btname: 'phucbontu'       // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile072.png',        // ảnh thẳng
      posPct: Vector2(0.67, 0.22),
       widthPx: 80,
      heightPx: 80,
      color: 'green',  
      Btname: 'bacha'               // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile075.png',        // ảnh thẳng
      posPct: Vector2(0.73, 0.22),
       widthPx: 80,
      heightPx: 80,
      color: 'white',  
      Btname: 'sua'               // -> load nghiêng: tile0301_green.png
    ));
    add(Bottle(
      assetName: 'tile090.png',        // ảnh thẳng
      posPct: Vector2(0.79, 0.22),
      widthPx: 80,
      heightPx: 80,
      color: 'purple',   
      Btname: 'nho'              // -> load nghiêng: tile0301_green.png
    ));
     add(Bottle(
      assetName: 'tile099.png',        // ảnh thẳng
      posPct: Vector2(0.12, 0.42),
      widthPx: 80,
      heightPx: 80,
      color: 'black',   
      Btname: 'tra'              // -> load nghiêng: tile0301_green.png
    ));
    add(BookButton(
      assetName: 'book.png',   // icon nút
      bookBase: 'book1.png',  // ảnh popup// đổi theo tên asset của bạn
      posXPct: 0.93,
      posYPct: 0.40,
      widthPx: 96,
      heightPx: 80,
      maxWidthPct: 1,        // tuỳ chỉnh kích thước
      maxHeightPct: 1,
    ));
    //reset ly
    // 🔁 Poll nhẹ: chờ Cup mount xong rồi reset nếu có cờ
    late TimerComponent poll;
    poll = TimerComponent(
      period: 0.016,      // ~60 FPS
      repeat: true,
      removeOnFinish: false,
      onTick: () {
        final cups = children.whereType<Cup>().toList();
        final flag = GameFlags.resetCupsOnBarEnter;
        // DEBUG
        // ignore: avoid_print
        print('[BarScene] poll: flag=$flag | cups=${cups.length}');

        if (!flag) return;         // chưa cần reset
        if (cups.isEmpty) return;  // đợi Cup mount xong

        // ✅ thực sự reset
        final consumed = GameFlags.consumeResetOnBarEnter();
        // DEBUG
        // ignore: avoid_print
        print('[BarScene] consume flag => $consumed');

        if (consumed) {
          int count = 0;
          for (final c in cups) {
            c.setFillLevel(0);
            count++;
          }
          GameFlags.resetDrink();
          // DEBUG
          // ignore: avoid_print
          print('[BarScene] ✅ reset $count cup(s) & cleared drink');
        }
      },
    );

    add(poll);
  }

  // ESC để quay lại map
  @override
  bool onKeyEvent(KeyEvent e, Set<LogicalKeyboardKey> keys) {
    if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
       gameRef.overlays.add('joystick');
      final router = gameRef.children.whereType<RouterComponent>().first;
      router.pop();
    }
    return true;
  }


}
