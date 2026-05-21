// lib/ui/chat_bubble.dart
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

// Dùng Label cũ của bạn
import '../object/label.dart';

/// Bóng trò chuyện hiển thị trên đầu nhân vật.
/// - Nền: chat.png (PNG trong suốt, có đuôi ở cạnh dưới)
/// - Text: dùng Label cũ để thống nhất style app
///// ... các import giữ nguyên

class ChatBubble extends PositionComponent
    with HasGameRef, ParentIsA<PositionComponent> {
  final String message;
  final EdgeInsets padding;
  final EdgeInsets bgContentInset;
  final double maxWidth;
  final double autoHideSeconds;
  final double appearScale;
  final double yOffset;
  final double xOffset;         // bạn có thể giữ xOffset nếu muốn
  final double textScale;
  final bool centerText;
  final TextStyle measureStyle;

  // ✅ hệ số scale riêng cho hình bong bóng
  final double bubbleScale;     // <--- THÊM

  SpriteComponent? _bg;
  Label? _label;

  ChatBubble({
    required this.message,
    this.padding = const EdgeInsets.fromLTRB(14, 10, 14, 12),
    this.bgContentInset = const EdgeInsets.fromLTRB(8, 6, 8, 14),
    this.maxWidth = 220,
    this.autoHideSeconds = 4.0,
    this.appearScale = 0.9,
    this.yOffset = 18.0,
    this.xOffset = 150.0,                 // bạn đang dùng 150
    this.textScale = 1.0,
    this.centerText = true,
    this.measureStyle = const TextStyle(
      fontSize: 14,
      color: Colors.black87,
      fontWeight: FontWeight.w300,
      height: 1.1,
    ),
    this.bubbleScale = 1.3,              // <--- THÊM: to hơn ảnh nền
  }) {
    anchor = Anchor.bottomCenter;
    priority = 999;
  }

  void setText(String text) {
    _label?.text = text;
    _relayout();
  }
 void dismiss({double fadeSeconds = 0.12}) {
    if (!isMounted) return;          // ⬅️ dùng isMounted
    if (fadeSeconds <= 0) {
      removeFromParent();
      return;
    }
    add(
      OpacityEffect.to(
        0.0,
        EffectController(duration: fadeSeconds, curve: Curves.easeOut),
        onComplete: () => removeFromParent(),
      ),
    );
  }

  void removeNow() {
    if (!isMounted) return;          // ⬅️ dùng isMounted
    removeFromParent();
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final sprite = await gameRef.loadSprite('chat.png');
    _bg = SpriteComponent(sprite: sprite, anchor: Anchor.center);

    // ✅ phóng to riêng ảnh bong bóng
    _bg!.scale = Vector2.all(bubbleScale);

    add(_bg!);

    _label = Label(
      text: message,
      color: Colors.black, 
      fontSize: 17
                   // <-- nếu Label hỗ trợ
      // hoặc: style: const TextStyle(color: Colors.black, fontSize: 14, fontWeight: FontWeight.w600),
    )..scale = Vector2.all(textScale);
    add(_label!);
    _relayout();

    // ✅ GIỮ Y NGUYÊN VỊ TRÍ BẠN ĐANG DÙNG
    final yPos = -(height * -2 + yOffset);
    position = Vector2(xOffset, yPos);

    // hiệu ứng vào (scale toàn bộ component)
    scale = Vector2.all(appearScale);
    add(ScaleEffect.to(
      Vector2.all(1),
      EffectController(duration: 0.12, curve: Curves.easeOutBack),
    ));

    if (autoHideSeconds > 0) {
      add(TimerComponent(
        period: autoHideSeconds,
        removeOnFinish: true,
        onTick: () => removeFromParent(),
      ));
    }
  }

  void _relayout() {
    if (_label == null || _bg == null) return;

    final text = (_label!.text).trim();
    final innerMaxW = (maxWidth - padding.horizontal - bgContentInset.horizontal)
        .clamp(20.0, double.infinity);

    final painter = TextPainter(
      text: TextSpan(text: text, style: measureStyle),
      maxLines: 3,
      textDirection: ui.TextDirection.ltr,
    )..layout(maxWidth: innerMaxW);

    final contentW = painter.size.width * textScale;
    final contentH = painter.size.height * textScale;

    final bubbleW = contentW + padding.horizontal + bgContentInset.horizontal;
    final bubbleH = contentH + padding.vertical + bgContentInset.vertical;

    size = Vector2(bubbleW, bubbleH);

    // nền đặt giữa theo size “logic” (ảnh đã được scale riêng)
    _bg!
      ..size = size
      ..position = size / 2;
     // vùng nội dung thật bên trong khung
      final innerLeft = padding.left + bgContentInset.left;
      final innerTop  = padding.top  + bgContentInset.top;
      final innerW    = size.x - padding.horizontal - bgContentInset.horizontal;

      // 👉 Tính toạ độ trái để text LUÔN ở giữa, bất kể dài ngắn
      final textLeft = innerLeft + (innerW - contentW) / 2 -10; // đẩy phải 2px
      final textTop  = innerTop - 7.0;   

      _label!..position = Vector2(textLeft, textTop);

  }
}
