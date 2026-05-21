// lib/character/customer.dart
import 'package:coffeeshopgame/character/player.dart';
import 'package:coffeeshopgame/object/chat_bubble.dart';
import 'package:coffeeshopgame/state/game_flags.dart';
import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';
import 'package:coffeeshopgame/debug/move.dart';

enum CustomerState { idleDown, idleRight, idleUp, walkDown, walkRight, walkUp }

class Customer extends SpriteAnimationGroupComponent<CustomerState>
    with HasGameRef, CollisionCallbacks {
  // === DEBUG: giữ tham chiếu hitbox để in thông tin ===
  late final RectangleHitbox _hb;

  // ĐƠN HÀNG
  String? orderKey;       // ví dụ: 'tra_sua'
  String? orderNameVi;    // ví dụ: 'Trà sữa'
  bool served = false;    // tránh xử lý nhiều lần

  // ĐIỂM ĐẾN
  final Vector2 doorPos;
  final Vector2 seatPos;

  // RỜI ĐI
  bool _leaveTriggered = false;
  bool _reachedSeat = false;
  bool _leaving = false;

  // CALLBACKS
  final VoidCallback? onLeaveStart;
  final VoidCallback? onDespawned;
  final VoidCallback? onArrived;

  // THUỘC TÍNH DI CHUYỂN
  final double speed;
  final double arriveEps;

  // NHÌN HƯỚNG
  final String? lookOverride;

  // NGỒI CHỜ
  final double seatWait;
  double _seatWaitLeft = 0;

  // FADE OUT
  final bool fadeOutOnDespawn;
  final double fadeDuration;

  // THANH TOÁN
  int rewardMoney = 10;            // số tiền thưởng khi giao đúng
  double happySeconds = 2;         // thời gian hiện 😊 trước khi hiện 💵
  bool paymentReady = false;       // đã show 💵 và chờ player nhận
  bool paymentCollected = false;   // đã nhận tiền

  // LỘ TRÌNH
  final List<WP> _route = [];
  final List<WP> _forwardSnapshot = [];
  int _current = 0;
  double _waitLeft = 0;

  // LOAD ANIM CHẬM → TRÌ HOÃN ÁP DỤNG NHÌN HƯỚNG
  String? _pendingLook;
  bool get _animsReady => animations != null && animations!.isNotEmpty;

  // 🎨 SKIN START: 0 cho bộ 000–005, 100 cho bộ 100–105, v.v.
  final int skinStart;

  Customer({
    required this.doorPos,
    required this.seatPos,
    this.speed = 160,
    this.arriveEps = 6.0,
    this.onArrived,
    Vector2? sizePx,
    this.lookOverride,
    this.seatWait = 6.0,
    this.fadeOutOnDespawn = true,
    this.fadeDuration = 0.25,
    this.onLeaveStart,
    this.onDespawned,
    this.skinStart = 0, // 👈 mặc định bộ cũ customer000–005
  }) : super(
          position: doorPos.clone(),
          size: sizePx ?? Vector2(160, 160),
          anchor: Anchor.bottomCenter,
        );

  // === ROUTE API ===
  void addWaypoint(Vector2 p, {String? look, double wait = 0}) {
    final wp = WP(p.x, p.y, look: look, wait: wait);
    _route.add(wp);
    _forwardSnapshot.add(wp);
  }

  void setPlanFromMoveBook(String seatId) {
    _route..clear()..addAll(MoveBook.forSeat(seatId));
    _forwardSnapshot..clear()..addAll(_route);
  }

  // === ORDER API ===
  void setOrder({required String key, required String nameVi}) {
    orderKey = key;
    orderNameVi = nameVi;
  }

  // === LEAVE NOW ===
  // gọi rời đi ngay (an toàn, chỉ 1 lần)
  void _triggerLeaveNow() {
    if (_leaveTriggered) return;
    _leaveTriggered = true;
    _startLeaveRoute(); // sẽ set _leaving=true và gọi onLeaveStart()
  }

  /// Gọi khi đóng cửa: hủy trạng thái thanh toán, tắt bubble, rời đi ngay
  void leaveNow({bool sayBye = false}) {
    // hủy bất kỳ trạng thái chờ trả tiền nào
    paymentReady = false;
    paymentCollected = true;
    served = true; // coi như đã xử lý xong lượt này

    // dọn UI (tuỳ thích)
    if (sayBye) {
      _say('Tạm biệt!', autoHide: 0.8);
    } else {
      // gỡ mọi ChatBubble
      for (final b in children.whereType<ChatBubble>().toList()) {
        b.removeNow();
      }
    }

    _triggerLeaveNow();
  }

  // === UI BUBBLE ===
  void _say(String msg, {double autoHide = 5}) {
    // 1) gỡ mọi ChatBubble cũ
    final olds = children.whereType<ChatBubble>().toList();
    for (final b in olds) {
      b.removeNow();
    }
    // 2) thêm bubble mới
    add(ChatBubble(
      message: msg,
      autoHideSeconds: autoHide,
      yOffset: 10,
      maxWidth: 320,
      bubbleScale: 1.5,
    ));
  }

  String _norm(String? s) =>
      (s ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  // === FACTORY ===
  factory Customer.fromSeatPlan({
    required String seatId,
    required Vector2 doorPos,
    required Vector2 seatPos,
    double speed = 160,
    double arriveEps = 6.0,
    VoidCallback? onArrived,
    Vector2? sizePx,
    String? lookOverride,
    double seatWait = 6.0,
    bool fadeOutOnDespawn = true,
    double fadeDuration = 0.25,
    VoidCallback? onLeaveStart,   // 👈 thêm
    VoidCallback? onDespawned,    // 👈 thêm
    int skinStart = 0,            // 👈 thêm: đổi bộ sprite
  }) {
    final c = Customer(
      doorPos: doorPos,
      seatPos: seatPos,
      speed: speed,
      arriveEps: arriveEps,
      onArrived: onArrived,
      sizePx: sizePx,
      lookOverride: lookOverride,
      seatWait: seatWait,
      fadeOutOnDespawn: fadeOutOnDespawn,
      fadeDuration: fadeDuration,
      onLeaveStart: onLeaveStart,
      onDespawned: onDespawned,
      skinStart: skinStart,
    );
    c.setPlanFromMoveBook(seatId);
    return c;
  }

  // === LOAD ANIM HELPER (theo chỉ số file) ===
  Future<SpriteAnimation> _loadAnim(int index, double step) async {
    final name = 'customer${index.toString().padLeft(3, '0')}.png';
    return gameRef.loadSpriteAnimation(
      name,
      SpriteAnimationData.sequenced(
        amount: 6,
        stepTime: step,
        textureSize: Vector2(48, 48),
      ),
    );
  }

  @override
  Future<void> onLoad() async {
    // --- HITBOX & DEBUG ---
    _hb = RectangleHitbox.relative(
      Vector2(0.36, 0.38), // kích cỡ tương đối so với sprite
      parentSize: size,
      anchor: Anchor.center, // neo theo center
      position: Vector2(size.x * 0.50, size.y * 0.78), // dịch xuống gần chân
    )
      ..collisionType = CollisionType.passive
      ..debugMode = false
      ..debugColor = Colors.limeAccent;
    add(_hb);

    // --- ANIMATIONS (dựa trên skinStart) ---
    final i0 = skinStart + 0; // idleDown
    final i1 = skinStart + 1; // idleRight
    final i2 = skinStart + 2; // idleUp
    final i3 = skinStart + 3; // walkDown
    final i4 = skinStart + 4; // walkRight
    final i5 = skinStart + 5; // walkUp

    // Nếu bạn chỉ có 101–105 (thiếu 100), ta fallback idleDown = i1
    SpriteAnimation idleDown;
    try {
      idleDown = await _loadAnim(i0, 0.2);
    } catch (_) {
      idleDown = await _loadAnim(i1, 0.2);
    }

    final idleRight = await _loadAnim(i1, 0.2);
    final idleUp    = await _loadAnim(i2, 0.2);
    final walkDown  = await _loadAnim(i3, 0.12);
    final walkRight = await _loadAnim(i4, 0.12);
    final walkUp    = await _loadAnim(i5, 0.12);

    animations = {
      CustomerState.idleDown: idleDown,
      CustomerState.idleRight: idleRight,
      CustomerState.idleUp: idleUp,
      CustomerState.walkDown: walkDown,
      CustomerState.walkRight: walkRight,
      CustomerState.walkUp: walkUp,
    };
    current = CustomerState.idleDown;

    if (_pendingLook != null) {
      final tmp = _pendingLook;
      _pendingLook = null;
      _applyLook(tmp);
    }

    // Route fallback nếu chưa set
    if (_route.isEmpty) {
      final mid = Vector2(seatPos.x, doorPos.y);
      final fallback = [
        WP(mid.x, mid.y),
        WP(seatPos.x, seatPos.y, look: lookOverride),
      ];
      _route..clear()..addAll(fallback);
      _forwardSnapshot..clear()..addAll(fallback);
    }
  }

  // === COLLISION ===
  @override
  void onCollisionStart(Set<Vector2> points, PositionComponent other) {
    super.onCollisionStart(points, other);
    final isPlayer =
        other is Player || other.runtimeType.toString().contains('Player');
    if (!isPlayer) return;

    // 1) Nếu đang chờ trả tiền: cho player nhận tiền ngay
    if (paymentReady && !paymentCollected) {
      GameFlags.addMoney(rewardMoney);
      paymentCollected = true;
      paymentReady = false;

      // Thời gian hiển thị feedback cộng tiền
      const double payFeedbackSeconds = 1.0;

      // Hiện +tiền
      _say('+$rewardMoney 💵', autoHide: payFeedbackSeconds);

      // Đợi feedback xong mới rời đi
      add(TimerComponent(
        period: payFeedbackSeconds,
        removeOnFinish: true,
        onTick: () {
          _triggerLeaveNow(); // an toàn: có guard bên trong
        },
      ));

      return;
    }

    // 2) Chưa tới bước trả tiền -> cần đã bấm Done mới chấm
    if (!GameFlags.donePressed) return;

    // 3) Tránh xử lý nhiều lần
    if (served) return;

    // 4) Chấm món
    final made = _norm(GameFlags.lastRecipeNameVi);
    final want = _norm(orderNameVi);
    if (made.isEmpty || want.isEmpty) {
      _say('Thiếu thông tin món', autoHide: 2);
      return;
    }

    final match = made == want;
    if (match && GameFlags.isValidRecipe) {
      served = true;

      // an gian để reset ly
      GameFlags.markResetOnBarEnter();

      // Done cho lượt này (phải bấm lại ở lượt sau)
      GameFlags.resetDone();

      // Bước A: hiện mặt vui
      _say('😊', autoHide: happySeconds);

      // Bước B: sau happySeconds => hiện 💵 và bật paymentReady
      add(TimerComponent(
        period: happySeconds,
        removeOnFinish: true,
        onTick: () {
          // giữ 💵 cho tới khi player chạm để nhận tiền
          _say('💵', autoHide: 0); // 0 = không auto hide
          paymentReady = true;
          paymentCollected = false;
        },
      ));
    } else {
      served = true;
      GameFlags.resetDone();
      // Thời gian hiển thị feedback
      const double payFeedbackSeconds = 2.0;
      _say('🤢', autoHide: 2);
      // Đợi feedback xong mới rời đi
      add(TimerComponent(
        period: payFeedbackSeconds,
        removeOnFinish: true,
        onTick: () {
          _triggerLeaveNow();
        },
      ));
    }
  }

  @override
  void onCollisionEnd(PositionComponent other) {
    super.onCollisionEnd(other);
    final isPlayer =
        other is Player || other.runtimeType.toString().contains('Player');
    if (isPlayer) {
      // ignore: avoid_print
      print('[Customer.debug] COLLISION END with Player');
    } else {
      // ignore: avoid_print
      print('[Customer.debug] COLLISION END with ${other.runtimeType}');
    }
  }

  // === UPDATE ===
  @override
  void update(double dt) {
    if (!_animsReady) return;
    super.update(dt);

    if (_current >= _route.length) {
      _applyIdleFromLastDir();

      if (!_leaving && !_seatCountdownStarted && _route.isNotEmpty) {
        _reachedSeat = true;
        _seatWaitLeft = seatWait;
      }
      if (_seatCountdownStarted) {
        _seatWaitLeft -= dt;
        if (_seatWaitLeft <= 0) {
          _startLeaveRoute();
        }
      }
      return;
    }

    if (_waitLeft > 0) {
      _waitLeft -= dt;
      if (_waitLeft <= 0) _current++;
      return;
    }

    final wp = _route[_current];
    final target = wp.v();
    final toTarget = target - position;

    if (toTarget.length2 <= arriveEps * arriveEps) {
      _applyLook(wp.look);
      if (wp.wait > 0) {
        _waitLeft = wp.wait;
        current = _idleFromCurrentFacing();
        return;
      }
      _current++;
      if (_current >= _route.length) {
        _applyIdleFromLastDir();
        if (!_leaving) onArrived?.call();
      }
      return;
    }

    final dir = toTarget.normalized();
    position += dir * speed * dt;

    final ax = dir.x.abs(), ay = dir.y.abs();
    if (ax > ay) {
      current = CustomerState.walkRight;
      if (dir.x < 0 && scale.x > 0) scale.x = -scale.x;
      if (dir.x > 0 && scale.x < 0) scale.x = -scale.x;
    } else {
      current =
          (dir.y < 0) ? CustomerState.walkUp : CustomerState.walkDown;
    }
  }

  bool get _seatCountdownStarted => _reachedSeat && !_leaving;

  void _startLeaveRoute() {
    if (_leaving) return; // đã rời thì thôi
    _leaving = true;
    _reachedSeat = false;
    _seatWaitLeft = 0;

    // 🔔 báo cho bên ngoài: ghế trống ngay lúc rời
    onLeaveStart?.call();

    final reversed = <WP>[];
    if (_forwardSnapshot.isNotEmpty) {
      for (int i = _forwardSnapshot.length - 1; i >= 0; i--) {
        final w = _forwardSnapshot[i];
        reversed.add(WP(w.x, w.y));
      }
    } else {
      final mid = Vector2(seatPos.x, doorPos.y);
      reversed.addAll([WP(mid.x, mid.y), WP(doorPos.x, doorPos.y)]);
    }
    if (reversed.isEmpty ||
        (reversed.last.x != doorPos.x || reversed.last.y != doorPos.y)) {
      reversed.add(WP(doorPos.x, doorPos.y));
    }

    _route..clear()..addAll(reversed);
    _current = 0;
    _waitLeft = 0;
  }

  void _despawn() {
    onDespawned?.call();
    if (!fadeOutOnDespawn) {
      removeFromParent();
      return;
    }
    add(OpacityEffect.to(0.0, EffectController(duration: fadeDuration),
        onComplete: () => removeFromParent()));
  }

  void _applyLook(String? look) {
    if (look == null) return;
    if (!_animsReady) {
      _pendingLook = look;
      return;
    }
    switch (look) {
      case 'left':
        current = CustomerState.idleRight;
        if (scale.x > 0) scale.x = -scale.x;
        break;
      case 'right':
        current = CustomerState.idleRight;
        if (scale.x < 0) scale.x = -scale.x;
        break;
      case 'up':
        current = CustomerState.idleUp;
        break;
      case 'down':
        current = CustomerState.idleDown;
        break;
    }
  }

  CustomerState _idleFromCurrentFacing() {
    if (current == CustomerState.walkUp || current == CustomerState.idleUp) {
      return CustomerState.idleUp;
    }
    if (current == CustomerState.walkDown ||
        current == CustomerState.idleDown) {
      return CustomerState.idleDown;
    }
    return CustomerState.idleRight;
  }

  void _applyIdleFromLastDir() {
    if (_leaving && _current >= _route.length) {
      _despawn();
      return;
    }
    if (lookOverride != null) {
      _applyLook(lookOverride);
      return;
    }
    current = _idleFromCurrentFacing();
  }
}
