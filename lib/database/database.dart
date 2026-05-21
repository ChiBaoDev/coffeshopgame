// lib/utils/color_utils.dart
import 'dart:math' as Math;
import 'package:flutter/material.dart';

/// Lấy Color từ tên (giữ nguyên bảng màu như bạn đang dùng)
Color colorFromName(String name) {
  switch (name.toLowerCase()) {
    case 'red':    return const Color(0xFFE53935);
    case 'orange': return const Color(0xFFFFA000);
    case 'yellow': return const Color(0xFFFFEB3B);
    case 'green':  return const Color.fromARGB(255, 140, 250, 146);
    case 'blue':   return const Color.fromARGB(255, 141, 196, 244);
    case 'purple': return const Color(0xFF8E24AA);
    case 'pink':   return const Color.fromARGB(255, 239, 173, 195);
    case 'brown':  return const Color(0xFFF7C74A);
    case 'black':  return const Color.fromARGB(255, 161, 115, 100);
    case 'white':  return const Color.fromARGB(255, 246, 247, 248);
    default:       return const Color(0xFF00AEEF);
  }
}

// ---- sRGB <-> Linear helpers ----
double _srgbToLinear(double u) {
  // u = 0..1
  if (u <= 0.04045) return u / 12.92;
  return Math.pow((u + 0.055) / 1.055, 2.4) as double;
}

double _linearToSrgb(double u) {
  if (u <= 0.0031308) return 12.92 * u;
  return 1.055 * Math.pow(u, 1 / 2.4) - 0.055;
}

int _clamp255(double x) => (x.clamp(0.0, 1.0) * 255).round();

/// Pha màu tuyến tính (gamma-correct) theo trọng số wa, wb
Color mixColor(Color a, double wa, Color b, double wb) {
  final total = (wa + wb).clamp(0.0001, 1e9);
  final ar = _srgbToLinear(a.red / 255.0);
  final ag = _srgbToLinear(a.green / 255.0);
  final ab = _srgbToLinear(a.blue / 255.0);

  final br = _srgbToLinear(b.red / 255.0);
  final bg = _srgbToLinear(b.green / 255.0);
  final bb = _srgbToLinear(b.blue / 255.0);

  final r = _linearToSrgb((ar * wa + br * wb) / total);
  final g = _linearToSrgb((ag * wa + bg * wb) / total);
  final bl = _linearToSrgb((ab * wa + bb * wb) / total);

  return Color.fromARGB(255, _clamp255(r), _clamp255(g), _clamp255(bl));
}

// ================== CÔNG THỨC ĐƠN GIẢN (Btname + trọng số nguyên) ==================

class Part {
  final String ingredient; // Btname: 'cafe', 'sua', 'cam', ...
  final int weight;        // số "phần" (nguyên)
  const Part(this.ingredient, this.weight);
}

/// Mỗi công thức là danh sách Part (trọng số nguyên, ~3 phần/ly)
final Map<String, List<Part>> drinkRecipes = {
  // --- Cà phê & sữa ---
  'ca_phe_sua'          : [Part('cafe', 2), Part('sua', 1)],
  'bac_xiu'             : [Part('sua', 2), Part('cafe', 1)],
  'black_coffee_loang'  : [Part('cafe', 2), Part('nuocloc', 1)],

  // --- Sữa hương vị ---
  'latte_hoa_hong'      : [Part('hoahong', 1), Part('sua', 2)],
  'latte_bac_ha'        : [Part('bacha', 1), Part('sua', 2)],
  'sua_nho'             : [Part('nho', 1), Part('sua', 2)],

  // --- Trái cây & soda/nước ---
  'phucbontu_soda'      : [Part('phucbontu', 1), Part('nuocloc', 2)],
  'vang_soda'           : [Part('vang', 2), Part('nuocloc', 1)],
  'tao_le_soda'         : [Part('tao', 1), Part('le', 1), Part('nuocloc', 1)],
  // 'tao_le'           : trùng với tao_le_soda → XOÁ
  'tao_cam_soda'        : [Part('tao', 1), Part('cam', 1), Part('nuocloc', 1)],
  'trai_cay_tong_hop'   : [Part('tao', 1), Part('le', 1), Part('nho', 1)],
  'cam_bac_ha'          : [Part('cam', 2), Part('bacha', 1)],

  // --- Kết hợp với volka (vodka) ---
  'cam_volka'           : [Part('cam', 2), Part('volka', 1)],
  'nho_volka'           : [Part('nho', 2), Part('volka', 1)],
  'cafe_volka_nhe'      : [Part('cafe', 1), Part('volka', 1), Part('nuocloc', 1)],

  // --- Vang biến tấu nhẹ ---
  'vang_cam_sangria_gon': [Part('vang', 1), Part('cam', 1), Part('nuocloc', 1)],

  // --- Mix hương ---
  'sua_hoa_hong_bac_ha' : [Part('hoahong', 1), Part('bacha', 1), Part('sua', 1)],
  'cam_nho'             : [Part('cam', 1), Part('nho', 1), Part('nuocloc', 1)],
  'white_russian_lite'  : [Part('volka', 1), Part('cafe', 1), Part('sua', 1)],

  // --- Trà cơ bản & trà sữa ---
  'tra_sua'             : [Part('tra', 2), Part('sua', 1)],
  // 'hong_tra_sua'      : trùng với tra_sua → XOÁ

  // --- Trà trái cây / thảo mộc ---
  'tra_chanh_gon'       : [Part('tra', 2), Part('cam', 1)],
  // 'tra_tac_gon'       : trùng với tra_chanh_gon → XOÁ
  'tra_dao_gon'         : [Part('tra', 2), Part('le', 1)],
  'tra_tao'             : [Part('tra', 2), Part('tao', 1)],
  'tra_nho'             : [Part('tra', 2), Part('nho', 1)],
  'tra_hoa_hong'        : [Part('tra', 2), Part('hoahong', 1)],
  'tra_bac_ha'          : [Part('tra', 2), Part('bacha', 1)],
  'tra_phucbontu'       : [Part('tra', 2), Part('phucbontu', 1)],

  // --- Biến tấu thêm sữa / soda ---
  'tra_cam_sua'         : [Part('tra', 1), Part('cam', 1), Part('sua', 1)],
  'tra_sua_bac_ha'      : [Part('tra', 1), Part('sua', 1), Part('bacha', 1)],
  'tra_soda_gon'        : [Part('tra', 1), Part('nuocloc', 2)],

  // --- Biến tấu có vang / nhẹ cồn ---
  'tra_vang_nhe'        : [Part('tra', 1), Part('vang', 1), Part('nuocloc', 1)],
};

/// So sánh “đa tập” (không quan tâm thứ tự), true nếu counts giống nhau
bool _multisetEquals(Map<String, int> a, Map<String, int> b) {
  if (a.length != b.length) return false;
  for (final k in a.keys) {
    if (a[k] != b[k]) return false;
  }
  return true;
}

/// Biến danh sách Btname (đã rót) thành đếm số phần theo tên
Map<String, int> _countMapFromSequence(List<String> seq) {
  final m = <String, int>{};
  for (final s in seq) {
    final key = s.toLowerCase();
    m[key] = (m[key] ?? 0) + 1;
  }
  return m;
}

/// Expand recipe (Part với weight) thành count map
Map<String, int> _countMapFromRecipe(List<Part> parts) {
  final m = <String, int>{};
  for (final p in parts) {
    final key = p.ingredient.toLowerCase();
    m[key] = (m[key] ?? 0) + p.weight;
  }
  return m;
}

/// Nhận diện công thức theo chuỗi Btname đã rót (không quan tâm thứ tự)
/// Trả về tên công thức hoặc 'thuoc doc' nếu chưa khớp công thức nào.
String? detectRecipeByIngredients(List<String> poured) {
  final cur = _countMapFromSequence(poured);
  for (final entry in drinkRecipes.entries) {
    final need = _countMapFromRecipe(entry.value);
    if (_multisetEquals(cur, need)) {
      return entry.key; // ví dụ: 'ca_phe_sua'
    }
  }
  return 'thuoc doc';
}

// ================== BTNAME → TÊN TIẾNG VIỆT ==================

/// Bảng tên tiếng Việt theo Btname (không dấu, viết liền thường)
const Map<String, String> kBtnameVN = {
  'vang': 'Rượu vang',
  'tao': 'Nước táo',
  'nuocloc': 'Nước lọc',
  'cafe': 'Cà phê',
  'volka': 'Vodka',
  'le': 'Nước lê',
  'cam': 'Nước cam',
  'hoahong': 'Hoa hồng',
  'phucbontu': 'Phúc bồn tử',
  'bacha': 'Bạc hà',
  'sua': 'Sữa',
  'nho': 'Nước nho',
  'tra': 'Nước trà',
};

/// Chuẩn hoá key tra cứu (trim + lower-case)
String normalizeBtname(String s) => s.trim().toLowerCase();

/// Đổi Btname sang tên hiển thị tiếng Việt (fallback: TitleCase bản gốc)
String displayNameFromBtname(String btname) {
  final k = normalizeBtname(btname);
  return kBtnameVN[k] ?? _titleCase(btname);
}

/// Helper TitleCase đơn giản
String _titleCase(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}

// ================== RECIPE NAME (VIỆT CÓ DẤU) ==================

/// Bảng tên tiếng Việt (có dấu) cho công thức
const Map<String, String> kRecipeNameVN = {
  // --- Cà phê & sữa ---
  'ca_phe_sua'           : 'Cà phê sữa',
  'bac_xiu'              : 'Bạc xỉu',
  'black_coffee_loang'   : 'Cà phê đen loãng',

  // --- Sữa hương vị ---
  'latte_hoa_hong'       : 'Latte hoa hồng',
  'latte_bac_ha'         : 'Latte bạc hà',
  'sua_nho'              : 'Sữa nho',

  // --- Trái cây & soda/nước ---
  'phucbontu_soda'       : 'Phúc bồn tử soda',
  'vang_soda'            : 'Vang soda',
  'tao_le_soda'          : 'Táo lê soda',
  'tao_cam_soda'         : 'Táo cam soda',
  'trai_cay_tong_hop'    : 'Trái cây tổng hợp',
  'cam_bac_ha'           : 'Cam bạc hà',

  // --- Kết hợp với volka (vodka) ---
  'cam_volka'            : 'Cam vodka',
  'nho_volka'            : 'Nho vodka',
  'cafe_volka_nhe'       : 'Cà phê vodka nhẹ',

  // --- Vang biến tấu nhẹ ---
  'vang_cam_sangria_gon' : 'Sangria gọn (vang cam)',

  // --- Mix hương ---
  'sua_hoa_hong_bac_ha'  : 'Sữa hoa hồng bạc hà',
  'tao_le'               : 'Táo lê',
  'cam_nho'              : 'Cam nho',

  // --- “Cocktail sữa” đơn giản ---
  'white_russian_lite'   : 'White Russian (nhẹ)',

  // --- Trà cơ bản & trà sữa ---
  'tra_sua'              : 'Trà sữa',
  'hong_tra_sua'         : 'Hồng trà sữa',

  // --- Trà trái cây / thảo mộc ---
  'tra_chanh_gon'        : 'Trà chanh (gọn)',
  'tra_tac_gon'          : 'Trà tắc (gọn)',
  'tra_dao_gon'          : 'Trà đào (gọn)',
  'tra_tao'              : 'Trà táo',
  'tra_nho'              : 'Trà nho',
  'tra_hoa_hong'         : 'Trà hoa hồng',
  'tra_bac_ha'           : 'Trà bạc hà',
  'tra_phucbontu'        : 'Trà phúc bồn tử',

  // --- Biến tấu thêm sữa / soda ---
  'tra_cam_sua'          : 'Trà cam sữa',
  'tra_sua_bac_ha'       : 'Trà sữa bạc hà',
  'tra_soda_gon'         : 'Trà soda (gọn)',

  // --- Biến tấu có vang / nhẹ cồn ---
  'tra_vang_nhe'         : 'Trà vang (nhẹ)',
};

/// Đổi key công thức sang tên hiển thị tiếng Việt (có dấu)
String displayNameFromRecipeKey(String recipeKey) {
  final key = recipeKey.trim().toLowerCase();
  final vn = kRecipeNameVN[key];
  if (vn != null) return vn;
  // Fallback: thay '_' bằng ' ' + TitleCase
  return _titleCase(key.replaceAll('_', ' '));
}

// ================== RANDOM HELPERS ==================

T pick<T>(List<T> list, [Math.Random? rng]) {
  rng ??= Math.Random();
  if (list.isEmpty) {
    throw StateError('Cannot pick from an empty list');
  }
  return list[rng.nextInt(list.length)];
}

/// Random 1 Btname (nguyên liệu đơn lẻ), ví dụ: 'cam', 'tra', 'cafe'...
String randomBtname([Math.Random? rng]) {
  rng ??= Math.Random();
  final keys = kBtnameVN.keys.toList();
  return pick(keys, rng);
}

/// Random 1 key công thức trong drinkRecipes, ví dụ: 'tra_dao_gon', 'ca_phe_sua'...
String randomRecipeKey([Math.Random? rng]) {
  rng ??= Math.Random();
  final keys = drinkRecipes.keys.toList();
  return pick(keys, rng);
}

/// Random 1 công thức và trả về danh sách Part của công thức đó
List<Part> randomRecipeParts([Math.Random? rng]) {
  final key = randomRecipeKey(rng);
  return drinkRecipes[key]!;
}
