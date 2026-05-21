// main.dart
import 'dart:io';
import 'package:coffeeshopgame/map/start_scene.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/my_game.dart';
import 'controller/joystick.dart';


import 'package:window_size/window_size.dart' as ws;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    const fixedSize = Size(1045, 575);
    ws.setWindowTitle('Coffee Shop Game');
    ws.setWindowMinSize(fixedSize);
    ws.setWindowMaxSize(fixedSize);
    ws.setWindowFrame(Rect.fromLTWH(100, 80, fixedSize.width, fixedSize.height));
  }

  final myGame = MyGame();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: GameWidget(
          game: myGame,
          overlayBuilderMap: {
            // ✅ ĐĂNG KÝ StartOverlay
            StartScene.overlayId: StartScene.overlayBuilder(),

            // Giữ joystick
            'joystick': (context, game) => Align(
              alignment: Alignment.bottomLeft,
              child: HudJoystick(
                bind: myGame.joyDir,
                pad: 24,
                bgRadius: 72,
                knobRadius: 26,
              ),
            ),
          },
          initialActiveOverlays: const [],
          // nếu bạn muốn auto bật joystick khi vào overworld, StartScene sẽ thêm lại.
        ),
      ),
    ),
  );
}
