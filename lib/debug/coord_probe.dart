// lib/debug/coord_probe.dart
import 'package:flame/components.dart';
import 'package:flame/input.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../character/player.dart';

class CoordProbe extends Component with KeyboardHandler, HasGameRef {
  final Player player;

  late final HudMarginComponent _hudRoot;
  late final RectangleComponent _bg;
  late final TextComponent _hudText;

  Vector2? doorPos;
  Vector2? seatPos;

  CoordProbe(this.player);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Gốc HUD cố định theo màn hình (viewport), không cần positionType
    _hudRoot = HudMarginComponent(
      margin: const EdgeInsets.all(8),
      anchor: Anchor.topLeft,
      priority: 10000,
    );

    // Nền mờ
    _bg = RectangleComponent(
      position: Vector2.zero(),
      size: Vector2(330, 70),
      anchor: Anchor.topLeft,
      paint: Paint()..color = const Color(0x88000000),
      priority: 0,
    );

    // Text
    _hudText = TextComponent(
      text: '',
      anchor: Anchor.topLeft,
      position: Vector2(6, 6),
      priority: 1,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          height: 1.2,
          fontFamily: 'monospace',
        ),
      ),
    );

    _hudRoot.addAll([_bg, _hudText]);
    add(_hudRoot);
  }

  @override
  void update(double dt) {
    super.update(dt);
    final p = _playerBottomCenterWorld();
    final door = doorPos != null
        ? '(${doorPos!.x.toStringAsFixed(1)}, ${doorPos!.y.toStringAsFixed(1)})'
        : 'null';
    final seat = seatPos != null
        ? '(${seatPos!.x.toStringAsFixed(1)}, ${seatPos!.y.toStringAsFixed(1)})'
        : 'null';

    _hudText.text =
        'CoordProbe [F6 copy, F7 set door, F8 set seat, F9 export]\n'
        'Player @ bottomCenter: (${p.x.toStringAsFixed(1)}, ${p.y.toStringAsFixed(1)})\n'
        'doorPos: $door   |   seatPos: $seat';
  }

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is! KeyDownEvent) return false;

    if (event.logicalKey == LogicalKeyboardKey.f6) {
      final p = _playerBottomCenterWorld();
      final text = 'Vector2(${p.x.toStringAsFixed(1)}, ${p.y.toStringAsFixed(1)})';
      _copy(text);
      print('[F6] Copied current pos: $text');
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.f7) {
      doorPos = _playerBottomCenterWorld();
      print('[F7] doorPos = Vector2(${doorPos!.x.toStringAsFixed(1)}, ${doorPos!.y.toStringAsFixed(1)})');
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.f8) {
      seatPos = _playerBottomCenterWorld();
      print('[F8] seatPos = Vector2(${seatPos!.x.toStringAsFixed(1)}, ${seatPos!.y.toStringAsFixed(1)})');
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.f9) {
      final code = exportCustomerSnippet();
      _copy(code);
      print('\n==== Customer snippet ====\n$code\n==========================\n');
      return true;
    }
    return false;
  }
Vector2 _playerBottomCenterWorld() {
  // Player.anchor = Anchor.bottomCenter nên absolutePosition chính là “chân”
  return player.absolutePosition;
}

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
  }

  String exportCustomerSnippet() {
    final d = doorPos ?? _playerBottomCenterWorld();
    final s = seatPos ?? _playerBottomCenterWorld();
    return '''
// === Customer: door -> seat (được tạo bởi CoordProbe) ===
import '../npc/customer.dart';

final customer = Customer(
  doorPos: Vector2(${d.x.toStringAsFixed(1)}, ${d.y.toStringAsFixed(1)}),
  seatPos: Vector2(${s.x.toStringAsFixed(1)}, ${s.y.toStringAsFixed(1)}),
  speed: 160,
  onArrived: () {
    // TODO: đánh dấu ghế bận / mở UI order...
  },
)..size = Vector2.all(${player.size.x.toStringAsFixed(0)});

add(customer);
''';
  }
}
