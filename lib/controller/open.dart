// lib/controller/open.dart
import 'dart:ui' as ui;
import 'dart:ui';

import 'package:coffeeshopgame/object/label.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:coffeeshopgame/state/game_flags.dart';

/// =====================
/// NÚT OPEN (WORLD-SPACE)
/// =====================
class OpenButton extends SpriteComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  bool _locked = false;

  /// Vị trí world (đặt đúng chỗ cửa; đã nhân scale map nếu có)
  final Vector2 worldPos;

  /// Kích thước icon open (px)
  final Vector2 buttonSize;

  /// Thời lượng mở cửa (đếm ngược). Hết giờ -> hiện lại nút Open.
  /// Sẽ được cập nhật lại sau khi qua màn (theo GameFlags.openTime).
  Duration openDuration;

  /// Tên asset icon
  final String assetName;

  /// Callback khi bắt đầu mở cửa
  final VoidCallback? onOpenStart;

  /// Callback khi hết giờ (đóng cửa)
  final VoidCallback? onOpenEnd;

  OpenButton({
    required this.worldPos,
    required this.buttonSize,
    this.assetName = 'open.png',
    this.openDuration = const Duration(minutes: 5),
    this.onOpenStart,
    this.onOpenEnd,
    int priority = 5000,
  }) : super(anchor: Anchor.bottomCenter, priority: priority);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = Sprite(await gameRef.images.load(assetName));
    size = buttonSize.clone();
    position = worldPos.clone();
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_locked) return;

    // Mở panel xác nhận (HUD)
    parent?.add(_ConfirmPanel(
      onConfirm: () {
        // Bắt đầu mở: ẩn nút, hiện timer
        _locked = true;
        paint.color = paint.color.withOpacity(0.0); // ẨN nút

        onOpenStart?.call();

        // HUD đếm ngược
        parent?.add(
          _TimerHud(
            duration: openDuration,
            onFinished: () {
              _locked = false;
              paint.color = paint.color.withOpacity(1.0);
              onOpenEnd?.call();

              // gỡ HUD tiền khi ca kết thúc
              parent?.children
                  .whereType<_MoneyHud>()
                  .forEach((m) => m.removeFromParent());

              // gỡ HUD màn khi ca kết thúc
              parent?.children
                  .whereType<_StageHud>()
                  .forEach((s) => s.removeFromParent());

              // ====== KPI CHECK ======
              final total = GameFlags.money;
              final reached = GameFlags.isKpiReached(); // money >= kpi
              final currentKpi = GameFlags.kpi;

              // hiện panel kết thúc + KPI
              parent?.add(
                _ResultPanel(
                  totalMoney: total,
                  kpi: currentKpi,
                  passed: reached,
                 onClose: () {
                    if (reached) {
                      GameFlags.nextStage();
                      GameFlags.saveProgress();        // 👈 lưu lại, không cần await
                      openDuration = GameFlags.openTime;
                    } else {
                      // chơi lại: không lưu, giữ config hiện tại
                    }

                    GameFlags.resetMoney();
                  },

                ),
              );
            },
          ),
        );

        // HUD tiền
        parent?.add(_MoneyHud());

        // HUD màn (gần timer)
        parent?.add(_StageHud());
      },
      onCancel: () {
        // chỉ đóng panel
      },
    ));
  }
}

/// =====================
/// PANEL XÁC NHẬN (HUD)
/// =====================
class _ConfirmPanel extends PositionComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  _ConfirmPanel({
    required this.onConfirm,
    required this.onCancel,
  }) : super(priority: 20000, anchor: Anchor.topLeft);

  late final _Backdrop _backdrop;
  late final _Card _card;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _backdrop = _Backdrop(
      alpha: 0.35,
      onTapOutside: () {
        onCancel();
        removeFromParent();
      },
    );

    _card = _Card(
      size: Vector2(420, 160),
      text: 'Bạn muốn mở cửa tiệm chứ?',
      onCancel: () {
        onCancel();
        removeFromParent();
      },
      onConfirm: () {
        onConfirm();
        removeFromParent();
      },
    );

    addAll([_backdrop, _card]);
  }
}

class _Backdrop extends RectangleComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  final double alpha;
  final VoidCallback onTapOutside;

  _Backdrop({
    this.alpha = 0.35,
    required this.onTapOutside,
  }) : super(
          position: Vector2.zero(),
          size: Vector2.zero(),
          anchor: Anchor.topLeft,
          priority: 0,
          paint: ui.Paint()..color = const ui.Color(0xFF000000),
        );

  @override
  void onMount() {
    super.onMount();
    size = gameRef.size.clone();
    paint.color = paint.color.withOpacity(alpha);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size.clone();
  }

  @override
  void onTapDown(TapDownEvent event) => onTapOutside();
}

class _Card extends PositionComponent with HasGameRef<FlameGame> {
  final String text;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  _Card({
    required Vector2 size,
    required this.text,
    required this.onConfirm,
    required this.onCancel,
  }) : super(size: size, priority: 1, anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    position = gameRef.size / 2;

    // nền card bo góc
    add(_RoundedBox(
      size: size,
      radius: 16,
      color: const ui.Color.fromARGB(255, 200, 197, 197),
    ));

    // tiêu đề (câu hỏi)
    final title = Label(
      pos: Vector2(70, 20),
      text: text,
      fontSize: 20,
      color: const ui.Color(0xFF2E2A24),
      showShadow: false,
    )
      ..anchor = Anchor.topCenter
      ..priority = 2;
    add(title);

    // dòng KPI cần đạt
    add(
      Label(
        pos: Vector2(150, 55),
        text: 'KPI cần đạt: ${GameFlags.kpi} 💼',
        fontSize: 16,
        color: const ui.Color(0xFF2E2A24),
        showShadow: false,
      )
        ..anchor = Anchor.topCenter
        ..priority = 2,
    );

    // dòng số màn
    add(
      Label(
        pos: Vector2(150, 80),
        text: 'Màn hiện tại: ${GameFlags.level}',
        fontSize: 14,
        color: const ui.Color(0xFF2E2A24),
        showShadow: false,
      )
        ..anchor = Anchor.topCenter
        ..priority = 2,
    );

    // nút Hủy
    add(_UiButton(
      label: 'Hủy',
      position: Vector2(size.x - 300, size.y - 40),
      onPressed: onCancel,
    ));

    // nút Mở cửa
    add(_UiButton.primary(
      label: 'Mở cửa',
      position: Vector2(size.x - 70, size.y - 40),
      onPressed: onConfirm,
    ));
  }
}

class _RoundedBox extends PositionComponent {
  final double radius;
  final ui.Color color;

  _RoundedBox({
    required Vector2 size,
    required this.radius,
    required this.color,
  }) : super(size: size, anchor: Anchor.topLeft, priority: 1);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final r = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, 0, size.x, size.y),
      ui.Radius.circular(radius),
    );
    final p = ui.Paint()..color = color;
    canvas.drawRRect(r, p);
  }
}

class _UiButton extends PositionComponent with TapCallbacks {
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  _UiButton({
    required this.label,
    required Vector2 position,
    required this.onPressed,
  })  : filled = false,
        super(
          position: position - Vector2(72, 20), // anchor center -> topLeft
          size: Vector2(72, 40),
          anchor: Anchor.topLeft,
          priority: 3,
        );

  _UiButton.primary({
    required this.label,
    required Vector2 position,
    required this.onPressed,
  })  : filled = true,
        super(
          position: position - Vector2(72, 20),
          size: Vector2(72, 40),
          anchor: Anchor.topLeft,
          priority: 3,
        );

  bool _down = false;
  late final Label _textLbl;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // chữ giữa nút (dùng Label)
    _textLbl = Label(
      pos: size / 2 + Vector2(-20, -10),
      text: label,
      fontSize: 14,
      color: filled ? const ui.Color(0xFFFFFFFF) : const ui.Color(0xFF2E2A24),
    )
      ..anchor = Anchor.bottomLeft
      ..priority = 4;
    add(_textLbl);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final r = ui.RRect.fromRectAndRadius(
      ui.Rect.fromLTWH(0, 0, size.x, size.y),
      const ui.Radius.circular(10),
    );
    final bg = ui.Paint()
      ..color = filled
          ? const ui.Color(0xFF2E7D32) // xanh cho nút chính
          : const ui.Color(0xFFE0E0E0);

    // hiệu ứng nhấn: scale nhẹ
    final s = _down ? 0.96 : 1.0;
    canvas.save();
    canvas.translate(size.x * (1 - s) / 2, size.y * (1 - s) / 2);
    canvas.scale(s, s);

    canvas.drawRRect(r, bg);
    canvas.restore();
  }

  @override
  void onTapDown(TapDownEvent event) {
    _down = true;
  }

  @override
  void onTapUp(TapUpEvent event) {
    _down = false;
    onPressed();
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    _down = false;
  }
}

/// =====================
/// HUD ĐẾM NGƯỢC (GÓC PHẢI)
/// =====================
class _TimerHud extends PositionComponent with HasGameRef<FlameGame> {
  final Duration duration;
  final VoidCallback onFinished;

  _TimerHud({
    required this.duration,
    required this.onFinished,
  }) : super(priority: 15000, anchor: Anchor.topRight);

  double _remain = 0;
  late Label _lbl;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    position = Vector2(gameRef.size.x - 12, 12);
    size = Vector2.zero();

    _remain = duration.inMilliseconds / 1000.0;

    add(_HudChipBg());

    _lbl = Label(
      pos: Vector2(-70, 5),
      text: _format(),
      fontSize: 18,
      color: const ui.Color(0xFFFFFFFF),
    )
      ..anchor = Anchor.topRight
      ..priority = 2;
    add(_lbl);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    position = Vector2(size.x - 12, 12);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _remain -= dt;
    if (_remain <= 0) {
      onFinished();
      removeFromParent();
      return;
    }
    _lbl.text = _format();
  }

  String _format() {
    final sec = _remain.clamp(0, 359999).floor();
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

/// =====================
/// PANEL KẾT THÚC (HUD + KPI)
/// =====================
class _ResultPanel extends PositionComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  final int totalMoney;
  final int kpi;
  final bool passed;
  final VoidCallback? onClose;

  _ResultPanel({
    required this.totalMoney,
    required this.kpi,
    required this.passed,
    this.onClose,
  }) : super(priority: 20000, anchor: Anchor.topLeft);

  late final _Backdrop _backdrop;
  late final _ResultCard _card;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _backdrop = _Backdrop(
      alpha: 0.35,
      onTapOutside: () {
        onClose?.call();
        removeFromParent();
      },
    );

    _card = _ResultCard(
      boxSize: Vector2(420, 180),
      money: totalMoney,
      kpi: kpi,
      passed: passed,
      onClose: () {
        onClose?.call();
        removeFromParent();
      },
    );

    addAll([_backdrop, _card]);
  }
}

class _ResultCard extends PositionComponent with HasGameRef<FlameGame> {
  final Vector2 boxSize; // KHÔNG đụng PositionComponent.size
  final int money;
  final int kpi;
  final bool passed;
  final VoidCallback onClose;

  _ResultCard({
    required this.boxSize,
    required this.money,
    required this.kpi,
    required this.passed,
    required this.onClose,
  }) : super(size: boxSize, priority: 1, anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    position = gameRef.size / 2;

    add(_RoundedBox(
      size: boxSize,
      radius: 16,
      color: const ui.Color.fromARGB(255, 200, 197, 197),
    ));

    // Tiêu đề
    add(Label(
      pos: Vector2(boxSize.x / 3, 10),
      text: 'Kết thúc ca',
      fontSize: 30,
      color: const ui.Color(0xFF2E2A24),
      showShadow: false,
    )..anchor = Anchor.topCenter);

    // Tiền kiếm được
    add(Label(
      pos: Vector2(boxSize.x / 4, 50),
      text: 'Bạn kiếm được: $money 💵',
      fontSize: 18,
      color: const ui.Color(0xFF2E2A24),
      showShadow: false,
    )..anchor = Anchor.topCenter);

    // KPI cần đạt
    add(Label(
      pos: Vector2(boxSize.x / 4, 80),
      text: 'KPI cần đạt: $kpi 💼',
      fontSize: 16,
      color: const ui.Color(0xFF2E2A24),
      showShadow: false,
    )..anchor = Anchor.topCenter);

    // Kết quả
    final resultText = passed
        ? '✅ Đủ KPI! Qua màn tiếp theo.'
        : '❌ Chưa đủ KPI, hãy chơi lại màn này nhé.';

    add(Label(
      pos: Vector2(boxSize.x / 4, 110),
      text: resultText,
      fontSize: 14,
      color: const ui.Color(0xFF2E2A24),
      showShadow: false,
    )..anchor = Anchor.topCenter);

    final btnLabel = passed ? 'Tiếp tục' : 'Chơi lại';

    add(_UiButton.primary(
      label: btnLabel,
      position: Vector2(boxSize.x - 170, boxSize.y - 24),
      onPressed: onClose,
    ));
  }
}

class _HudChipBg extends PositionComponent {
  _HudChipBg() : super(anchor: Anchor.topRight, priority: 1);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    const w = 84.0, h = 36.0;
    final r = ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(-w, 0, w, h),
      const ui.Radius.circular(12),
    );
    final p = ui.Paint()..color = const ui.Color(0x99000000);
    canvas.drawRRect(r, p);
  }
}

/// =====================
/// HUD MÀN (GẦN TIMER)
/// =====================
class _StageHud extends PositionComponent with HasGameRef<FlameGame> {
  static const double _kTopPadding = 12.0;
  static const double _kRightPadding = 12.0;
  static const double _kOffsetX = 90.0; // đẩy sang trái so với timer

  late Label _lbl;
  int _lastLevel = -1;

  _StageHud() : super(priority: 14999, anchor: Anchor.topRight);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _place();

    // nền chip (dùng lại như timer)
    add(_HudChipBg());

    _lbl = Label(
      pos: Vector2(-70, 5),
      text: _text(),
      fontSize: 16,
      color: const ui.Color(0xFFFFFFFF),
    )
      ..anchor = Anchor.topRight
      ..priority = 2;
    add(_lbl);
  }

  void _place() {
    // đặt cùng hàng với timer nhưng lệch trái 90px
    position = Vector2(
      gameRef.size.x - _kRightPadding - _kOffsetX,
      _kTopPadding,
    );
    size = Vector2.zero();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _place();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_lastLevel != GameFlags.level) {
      _lastLevel = GameFlags.level;
      _lbl.text = _text();
    }
  }

  String _text() => 'Màn ${GameFlags.level}';
}

// =====================
// HUD TIỀN (DƯỚI TIMER)
// =====================
class _MoneyHud extends PositionComponent with HasGameRef<FlameGame> {
  // thông số của chip timer để canh cho khớp
  static const double _kChipHeight = 36.0; // giống _HudChipBg
  static const double _kTopPadding = 12.0; // timer y = 12
  static const double _kRightPadding = 12.0; // timer x = size.x - 12
  static const double _kGap = 6.0; // khoảng cách giữa 2 chip

  late Label _lbl;
  int _lastShown = -1;

  _MoneyHud() : super(priority: 15000, anchor: Anchor.topRight);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _place();

    // Dùng lại nền chip của timer để đảm bảo cùng kích thước
    add(_HudChipBg());

    // Căn label giống timer: vị trí (-70, 5), anchor topRight
    _lbl = Label(
      pos: Vector2(-70, 5),
      text: _text(),
      fontSize: 18,
      color: const ui.Color(0xFFFFFFFF),
    )
      ..anchor = Anchor.topRight
      ..priority = 2;
    add(_lbl);
  }

  void _place() {
    // TimerHud: (topRight) tại (size.x - 12, 12), cao 36
    // MoneyHud: đặt ngay dưới → y = 12 + 36 + gap
    position = Vector2(
      gameRef.size.x - _kRightPadding,
      _kTopPadding + _kChipHeight + _kGap,
    );
    size = Vector2.zero();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _place();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_lastShown != GameFlags.money) {
      _lastShown = GameFlags.money;
      _lbl.text = _text();
    }
  }

  // chỉ hiện tiền, không hiện KPI
  String _text() => '${GameFlags.money} 💵';
}
