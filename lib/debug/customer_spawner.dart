// lib/spawn/customer_spawner.dart
import 'dart:math';
import 'package:coffeeshopgame/object/chat_bubble.dart';
import 'package:coffeeshopgame/state/game_flags.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:coffeeshopgame/database/database.dart' as DB;
// ✅ Đúng path/tên file (lowercase)
import '../character/Customer.dart';
import '../debug/move.dart';

class SeatRegistry {
  final Set<String> _busy = {};
  bool occupy(String id) {
    if (_busy.contains(id)) return false;
    _busy.add(id);
    return true;
  }
  void free(String id) => _busy.remove(id);
  List<String> available(List<String> seats) =>
      seats.where((s) => !_busy.contains(s)).toList();
}

class CustomerSpawner extends Component with HasGameRef<FlameGame> {
  final int total;
  final Duration totalDuration;
  final bool spawnImmediately;
  final SeatRegistry seatReg;
  final double orderBubbleDuration;

  /// Nơi add khách (ví dụ: world/map layer)
  final Component addTo;

  /// ⏱ Thời gian khách ngồi tại ghế (phải khớp với Customer.seatWait)
  final double seatWaitSeconds;

  /// Tuỳ chọn hiệu ứng rời đi
  final bool fadeOutOnDespawn;
  final double fadeDuration;

  /// 🎨 Pool skinStart để random. 0 -> bộ 000–005, 100 -> bộ 100–105, ...
  /// Nếu bạn chỉ có bộ 101–105 (thiếu 100), vẫn dùng 100 vì lớp Customer có fallback.
  final List<int> skinPool;

  final Random _rng = Random();
  bool _active = false;
  int _spawned = 0;
  double _elapsed = 0;
  double _nextAt = 0;
  late final double _interval;

  CustomerSpawner({
    required this.total,
    required this.totalDuration,
    required this.addTo,
    this.spawnImmediately = false,
    this.seatWaitSeconds = 6.0,
    this.fadeOutOnDespawn = true,
    this.fadeDuration = 0.25,
    SeatRegistry? registry,
    this.orderBubbleDuration = 38.0,
    this.skinPool = const [0, 100,200], // 👈 mặc định random giữa bộ cũ & bộ mới
  }) : seatReg = registry ?? SeatRegistry() {
    _interval = (total > 0)
        ? totalDuration.inMilliseconds / 1000.0 / total
        : totalDuration.inMilliseconds / 1000.0;
  }

  void start() {
    if (_active) return;
    _active = true;
    _elapsed = 0;
    _spawned = 0;

    _nextAt = _interval;
    if (spawnImmediately && total > 0) {
      _spawnOne();
    }

    print(
        '▶️ Spawner START: total=$total, interval=${_interval.toStringAsFixed(2)}s, addTo=${addTo.runtimeType}');
  }

  void stop() {
    _active = false;
    print('⏹ Spawner STOP');
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_active || _spawned >= total) return;

    _elapsed += dt;
    if (_elapsed >= _nextAt) {
      _spawnOne();
      _nextAt += _interval;
    }
  }

  // Chọn skinStart ngẫu nhiên từ pool
  int _pickSkinStart() {
    if (skinPool.isEmpty) return 0;
    return skinPool[_rng.nextInt(skinPool.length)];
  }

  void _spawnOne() {
    final freeSeats = GameFlags.freeSeats();
    if (freeSeats.isEmpty) return; // Không có ghế → không spawn

    final seatId = freeSeats[_rng.nextInt(freeSeats.length)];
    GameFlags.occupySeat(seatId); // ✅ Ghi vào GameFlags toàn cục

    final door = MoveBook.spawnPos(seatId);
    final seat = MoveBook.seatPos(seatId);

    final chosenSkin = _pickSkinStart();

    Customer? c;
    c = Customer.fromSeatPlan(
      seatId: seatId,
      doorPos: door,
      seatPos: seat,
      seatWait: seatWaitSeconds,
      fadeOutOnDespawn: fadeOutOnDespawn,
      fadeDuration: fadeDuration,
      skinStart: chosenSkin, // 👈 RANDOM SKIN 0 hoặc 100 (mặc định)
      onArrived: () {
        final key = DB.randomRecipeKey();
        final vn = DB.displayNameFromRecipeKey(key);
        c!.setOrder(key: key, nameVi: vn);
        c.add(ChatBubble(
          message: vn,
          autoHideSeconds: orderBubbleDuration,
          yOffset: 18,
          maxWidth: 320,
        ));
      },
      // Khi rời ghế → ghế trống
      onLeaveStart: () => GameFlags.freeSeat(seatId),
    )..priority = 50;

    addTo.add(c);
    _spawned++;
    if (_spawned >= total) stop();
  }
}
