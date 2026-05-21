import 'package:flutter/material.dart';
import 'package:flame/components.dart' show Vector2;

/// Gọi bằng cách truyền vào một Vector2 (joyDir) để joystick cập nhật trực tiếp.
class HudJoystick extends StatefulWidget {
  final double pad;
  final double bgRadius;   // bán kính vùng tương tác (trong suốt)
  final double knobRadius; // bán kính núm
  final Color knobColor;
  final bool debugOutline;

  /// JOY DIR BIND: joystick sẽ ghi giá trị [-1..1, -1..1] vào biến này
  final Vector2 bind;

  const HudJoystick({
    super.key,
    required this.bind,        // <— BẮT BUỘC
    this.pad = 24,
    this.bgRadius = 64,
    this.knobRadius = 22,
    this.knobColor = const Color(0xCCFFFFFF), // trắng mờ
    this.debugOutline = false,
  });

  @override
  State<HudJoystick> createState() => _HudJoystickState();
}

class _HudJoystickState extends State<HudJoystick> {
  late Offset _center;   // tâm vùng
  late Offset _knobPos;  // vị trí núm
  late double _maxDist;  // bán kính di chuyển tối đa

  @override
  void initState() {
    super.initState();
    _center = Offset(widget.bgRadius, widget.bgRadius);
    _maxDist = (widget.bgRadius - widget.knobRadius).clamp(0, double.infinity);
    _knobPos = _center;            // bắt đầu ở giữa
    widget.bind.setValues(0, 0);   // reset hướng
  }

  void _emitDir(Offset localPos) {
    final v = localPos - _center;
    final len = v.distance;
    if (len == 0) {
      widget.bind.setValues(0, 0);
      return;
    }
    final clamped = len > _maxDist ? _maxDist : len;
    final nx = (v.dx / len) * (clamped / _maxDist);
    final ny = (v.dy / len) * (clamped / _maxDist);
    widget.bind.setValues(nx, ny); // ghi trực tiếp vào joyDir của game
  }

  void _updateKnob(Offset localPos) {
    final v = localPos - _center;
    final len = v.distance;
    if (len <= _maxDist || len == 0) {
      setState(() => _knobPos = localPos);
    } else {
      final k = _maxDist / len;
      setState(() => _knobPos = _center + Offset(v.dx * k, v.dy * k));
    }
    _emitDir(localPos);
  }

  void _reset() {
    setState(() => _knobPos = _center);
    widget.bind.setValues(0, 0);
  }
 @override
  void dispose() {
    // QUAN TRỌNG: luôn trả joystick về 0 khi overlay bị gỡ
    widget.bind.setValues(0, 0);
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final size = widget.bgRadius * 2;

    return Padding(
      padding: EdgeInsets.all(widget.pad),
      child: SizedBox(
        width: size,
        height: size,
        child: GestureDetector(
          onPanStart: (d) => _updateKnob(d.localPosition),
          onPanUpdate: (d) => _updateKnob(d.localPosition),
          onPanEnd: (_) => _reset(),
          onPanCancel: _reset,
          child: Stack(
            children: [
              if (widget.debugOutline)
                CustomPaint(size: Size(size, size), painter: _CircleOutlinePainter()),
              // Núm trắng duy nhất hiển thị
              Positioned(
                left: _knobPos.dx - widget.knobRadius,
                top:  _knobPos.dy - widget.knobRadius,
                child: Container(
                  width: widget.knobRadius * 2,
                  height: widget.knobRadius * 2,
                  decoration: BoxDecoration(
                    color: widget.knobColor,
                    shape: BoxShape.circle,
                    boxShadow: const [BoxShadow(blurRadius: 6, offset: Offset(0, 1))],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleOutlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x22000000);
    canvas.drawCircle(Offset(r, r), r, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
