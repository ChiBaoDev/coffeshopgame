import 'dart:ui' as ui;
import 'dart:ui';
import 'package:flame/components.dart';

class Label extends PositionComponent {
  Label({
    Vector2? pos,
    this.text = 'hello',
    this.fontSize = 22,
    this.color = const ui.Color(0xFFFFFFFF),
    this.showShadow = false,        // <- mặc định tắt
    this.debugBg = false,           // <- mặc định tắt
  }) : super(
          position: pos ?? Vector2.zero(),
          anchor: Anchor.center,
          priority: 10000,
        );

  String text;
  double fontSize;
  ui.Color color;
  bool showShadow;
  bool debugBg;

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (debugBg) {
      final bg = ui.Paint()..color = const ui.Color(0x55000000);
      canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 140, 34), bg);
    }

    final style = ui.TextStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: ui.FontWeight.w600,
      // 👇 Chỉ thêm shadow nếu bật
      shadows: showShadow
          ? const [
              ui.Shadow(blurRadius: 4, color: ui.Color(0x66000000), offset: ui.Offset(0, 1)),
            ]
          : null,
    );

    final pb = ui.ParagraphBuilder(
      ui.ParagraphStyle(fontSize: fontSize, textAlign: TextAlign.left, maxLines: 1),
    )
      ..pushStyle(style)
      ..addText(text);

    final paragraph = pb.build();
    paragraph.layout(const ui.ParagraphConstraints(width: double.infinity));
    canvas.drawParagraph(paragraph, const ui.Offset(0, 0));
  }
}
