// lib/state/game_flags.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
class GameFlags {
  // Nút Done
  static bool donePressed = false;
  static void setDone(bool v) {
    donePressed = v;
    debugPrint('[GameFlags] donePressed=$donePressed');
  }

  static void resetDone() => setDone(false);

  // Trạng thái đồ uống đã pha (dù đúng/sai)
  static String? lastRecipeKey; // 'tra_sua' | 'thuoc doc' (khi sai)
  static String? lastRecipeNameVi; // 'Trà sữa' | 'Thuốc độc' (khi sai)
  static List<String> lastPouredSeq = const [];
  static bool isValidRecipe = false; // ✅ lưu luôn hợp lệ hay không
  static bool resetCupsOnBarEnter = false;

  static void setCompletedDrink({
    required bool valid,
    required String recipeKey,
    required String recipeNameVi,
    required List<String> pouredSeq,
  }) {
    isValidRecipe = valid;
    lastRecipeKey = recipeKey;
    lastRecipeNameVi = recipeNameVi;
    lastPouredSeq = List.unmodifiable(pouredSeq);
    debugPrint('[GameFlags] ✅ Drink completed | valid=$valid | '
        'name=$recipeNameVi (key=$recipeKey) | poured=$lastPouredSeq');
  }

  static void resetDrink() {
    isValidRecipe = false;
    lastRecipeKey = null;
    lastRecipeNameVi = null;
    lastPouredSeq = const [];
    debugPrint('[GameFlags] ⛔ Drink cleared');
  }

  // ===== So sánh tên món đã pha với tên order (VN có dấu) =====
  static bool compareOrderByName(
    String? orderNameVi, {
    bool ignoreDiacritics = true,
  }) {
    if (orderNameVi == null || lastRecipeNameVi == null) return false;
    final a = _norm(lastRecipeNameVi!, ignoreDiacritics);
    final b = _norm(orderNameVi, ignoreDiacritics);
    return a == b;
  }

  // Kết quả phục vụ gói gọn
  static ServeResult serveResultFor(String? orderNameVi,
      {bool ignoreDiacritics = true}) {
    if (lastRecipeNameVi == null) return ServeResult.noDrink;
    final ok =
        compareOrderByName(orderNameVi, ignoreDiacritics: ignoreDiacritics);
    return ok
        ? (isValidRecipe ? ServeResult.match : ServeResult.mismatchInvalidRecipe)
        : ServeResult.mismatch;
  }

  // ===== Helpers chuẩn hóa chuỗi =====
  static String _norm(String s, bool stripDia) {
    s = s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return stripDia ? _stripDiacritics(s) : s;
  }

  // Bỏ dấu tiếng Việt đơn giản (đủ dùng cho so khớp tên món)
  static String _stripDiacritics(String s) {
    const Map<String, String> m = {
      'à': 'a',
      'á': 'a',
      'ả': 'a',
      'ã': 'a',
      'ạ': 'a',
      'ă': 'a',
      'ằ': 'a',
      'ắ': 'a',
      'ẳ': 'a',
      'ẵ': 'a',
      'ặ': 'a',
      'â': 'a',
      'ầ': 'a',
      'ấ': 'a',
      'ẩ': 'a',
      'ẫ': 'a',
      'ậ': 'a',
      'è': 'e',
      'é': 'e',
      'ẻ': 'e',
      'ẽ': 'e',
      'ẹ': 'e',
      'ê': 'e',
      'ề': 'e',
      'ế': 'e',
      'ể': 'e',
      'ễ': 'e',
      'ệ': 'e',
      'ì': 'i',
      'í': 'i',
      'ỉ': 'i',
      'ĩ': 'i',
      'ị': 'i',
      'ò': 'o',
      'ó': 'o',
      'ỏ': 'o',
      'õ': 'o',
      'ọ': 'o',
      'ô': 'o',
      'ồ': 'o',
      'ố': 'o',
      'ổ': 'o',
      'ỗ': 'o',
      'ộ': 'o',
      'ơ': 'o',
      'ờ': 'o',
      'ớ': 'o',
      'ở': 'o',
      'ỡ': 'o',
      'ợ': 'o',
      'ù': 'u',
      'ú': 'u',
      'ủ': 'u',
      'ũ': 'u',
      'ụ': 'u',
      'ư': 'u',
      'ừ': 'u',
      'ứ': 'u',
      'ử': 'u',
      'ữ': 'u',
      'ự': 'u',
      'ỳ': 'y',
      'ý': 'y',
      'ỷ': 'y',
      'ỹ': 'y',
      'ỵ': 'y',
      'đ': 'd'
    };
    final sb = StringBuffer();
    for (final ch in s.characters) {
      sb.write(m[ch] ?? ch);
    }
    return sb.toString();
  }

  // ======================
  // 💵 TIỀN
  // ======================
  static int money = 0;

  static void addMoney(int amount) {
    money += amount;
    debugPrint('[GameFlags] 💵 +$amount => total=$money');
  }

  /// Đặt tiền về một giá trị cụ thể (mặc định = 0)
  static void resetMoney({int to = 0}) {
    money = to;
    debugPrint('[GameFlags] 💵 reset => total=$money');
  }

  static void markResetOnBarEnter() {
    resetCupsOnBarEnter = true;
  }

  // Lấy cờ và xóa ngay (consume)
  static bool consumeResetOnBarEnter() {
    final v = resetCupsOnBarEnter;
    resetCupsOnBarEnter = false;
    return v;
  }

  // ======================
  // 🪑 QUẢN LÝ GHẾ
  // ======================
  static final Map<String, bool> _seatBusy = {}; // true = đang có khách

  /// Đăng ký toàn bộ ghế (ví dụ gọi một lần khi load map)
  static void registerSeats(List<String> seatIds) {
    for (final id in seatIds) {
      _seatBusy.putIfAbsent(id, () => false);
    }
    debugPrint('[GameFlags] 🪑 Registered seats: $_seatBusy');
  }

  /// Kiểm tra ghế trống
  static List<String> freeSeats() =>
      _seatBusy.entries.where((e) => !e.value).map((e) => e.key).toList();

  /// Đánh dấu ghế đang bận
  static void occupySeat(String id) {
    _seatBusy[id] = true;
    debugPrint('[GameFlags] 🪑 occupy $id');
  }

  /// Giải phóng ghế
  static void freeSeat(String id) {
    if (_seatBusy[id] == false) return; // đã trống rồi thì thôi
    _seatBusy[id] = false;
    debugPrint('[GameFlags] 🪑 free $id');
  }

  /// Reset toàn bộ ghế về trạng thái trống
  static void resetSeats() {
    for (final k in _seatBusy.keys) {
      _seatBusy[k] = false;
    }
    debugPrint('[GameFlags] 🪑 all seats cleared');
  }

  // ======================
  // 🎯 KPI & CẤU HÌNH MÀN
  // ======================

  /// Màn hiện tại (level 1, 2, 3,...)
  static int level = 1;

  /// Số tiền tối thiểu để qua màn
  static int kpi = 20;

  /// Số khách sẽ spawn trong 1 ca (dùng cho CustomerSpawner.total)
  static int customersPerShift = 3;

  /// Thời gian mở cửa (dùng cho OpenButton.openDuration)
  static Duration openTime = const Duration(seconds: 70);

  /// Tổng thời gian sinh khách (CustomerSpawner.totalDuration)
  static Duration spawnTotalTime = const Duration(seconds: 30);

  /// Thời gian khách ngồi chờ (Customer.seatWait)
  static double seatWaitSeconds = 50.0;

  /// Thời gian bong bóng order hiển thị
  static double orderBubbleDuration = 49.0;

  /// Check đủ KPI màn hiện tại hay chưa
  static bool isKpiReached() => money >= kpi;

  /// Reset cấu hình màn về trạng thái mặc định (màn 1)
  static void resetStageConfig() {
    level = 1;
    kpi = 20;
    customersPerShift = 3;
    openTime = const Duration(seconds: 70);
    spawnTotalTime = const Duration(seconds: 30);
    seatWaitSeconds = 50.0;
    orderBubbleDuration = 49.0;
    debugPrint(
        '[GameFlags] 🔁 Stage RESET -> level=$level, kpi=$kpi, customers=$customersPerShift, '
        'open=${openTime.inSeconds}s, spawn=${spawnTotalTime.inSeconds}s, '
        'wait=$seatWaitSeconds, bubble=$orderBubbleDuration');
  }

  /// Qua màn:
///  - +2 khách
///  - Thời gian mở cửa & sinh khách TĂNG 5s
///  - Thời gian chờ & bong bóng GIẢM 5s
static void nextStage() {
  level += 1;
  kpi += 20;
  customersPerShift += 3;

  // ⬆️ Tăng thời gian mở cửa & thời gian sinh khách
  openTime = _incDuration(openTime, 30);
  spawnTotalTime = _incDuration(spawnTotalTime, 15);

  // ⬇️ Giảm thời gian chờ & bong bóng (khó hơn)
  seatWaitSeconds = (seatWaitSeconds - 2).clamp(5.0, 9999.0);
  orderBubbleDuration = (orderBubbleDuration - 2).clamp(5.0, 9999.0);

  debugPrint(
    '[GameFlags] 🔁 Next stage -> level=$level, kpi=$kpi, customers=$customersPerShift, '
    'open=${openTime.inSeconds}s, spawn=${spawnTotalTime.inSeconds}s, '
    'wait=$seatWaitSeconds, bubble=$orderBubbleDuration',
  );
}

/// Tăng Duration nhưng không vượt quá maxSeconds (tuỳ bạn chỉnh)
static Duration _incDuration(Duration d, int stepSeconds,
    {int maxSeconds = 600}) {
  final s = d.inSeconds + stepSeconds;
  final clamped = s > maxSeconds ? maxSeconds : s;
  return Duration(seconds: clamped);
}
  // ======================
  // 🔒 LƯU / TẢI TIẾN ĐỘ
  // ======================

  static const _prefLevel   = 'cs_level';
  static const _prefKpi     = 'cs_kpi';
  static const _prefCust    = 'cs_customers';
  static const _prefOpen    = 'cs_openTime';
  static const _prefSpawn   = 'cs_spawnTime';
  static const _prefWait    = 'cs_waitSeconds';
  static const _prefBubble  = 'cs_bubbleSeconds';

  /// Lưu tiến độ hiện tại
  static Future<void> saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefLevel, level);
    await prefs.setInt(_prefKpi, kpi);
    await prefs.setInt(_prefCust, customersPerShift);
    await prefs.setInt(_prefOpen, openTime.inSeconds);
    await prefs.setInt(_prefSpawn, spawnTotalTime.inSeconds);
    await prefs.setDouble(_prefWait, seatWaitSeconds);
    await prefs.setDouble(_prefBubble, orderBubbleDuration);
    debugPrint('[GameFlags] 💾 Saved progress: level=$level, kpi=$kpi');
  }

  /// Tải tiến độ, trả về true nếu có save
  static Future<bool> loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_prefLevel)) {
      debugPrint('[GameFlags] ❌ No saved progress');
      return false;
    }

    level              = prefs.getInt(_prefLevel) ?? 1;
    kpi                = prefs.getInt(_prefKpi) ?? 20;
    customersPerShift  = prefs.getInt(_prefCust) ?? 3;
    openTime           = Duration(seconds: prefs.getInt(_prefOpen) ?? 70);
    spawnTotalTime     = Duration(seconds: prefs.getInt(_prefSpawn) ?? 30);
    seatWaitSeconds    = prefs.getDouble(_prefWait) ?? 50.0;
    orderBubbleDuration= prefs.getDouble(_prefBubble) ?? 49.0;

    debugPrint(
      '[GameFlags] 📥 Loaded progress -> level=$level, kpi=$kpi, customers=$customersPerShift, '
      'open=${openTime.inSeconds}s, spawn=${spawnTotalTime.inSeconds}s, '
      'wait=$seatWaitSeconds, bubble=$orderBubbleDuration',
    );
    return true;
  }

  /// Xoá tiến độ (cho trường hợp "Chơi mới")
  static Future<void> clearProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefLevel);
    await prefs.remove(_prefKpi);
    await prefs.remove(_prefCust);
    await prefs.remove(_prefOpen);
    await prefs.remove(_prefSpawn);
    await prefs.remove(_prefWait);
    await prefs.remove(_prefBubble);
    debugPrint('[GameFlags] 🗑 Cleared progress');
  }

}

enum ServeResult {
  noDrink, // chưa có đồ uống lưu trong GameFlags
  match, // đúng tên món & là công thức hợp lệ
  mismatch, // tên món KHÁC order
  mismatchInvalidRecipe, // tên món trùng nhưng công thức bị đánh dấu sai (thuốc độc)
}
