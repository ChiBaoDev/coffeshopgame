// lib/controller/book.dart
import 'dart:ui';
import 'package:coffeeshopgame/database/database.dart';
import 'package:coffeeshopgame/database/database.dart' as Util;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import '../object/label.dart';
/// Nền mờ full-screen: tap để đóng panel & CHẶN sự kiện rơi xuống dưới
class _Backdrop extends RectangleComponent
    with TapCallbacks, HasGameRef<FlameGame> {
  final double alpha;
  final void Function() onClose;

  _Backdrop({required this.onClose, this.alpha = 0.15})
      : super(
          position: Vector2.zero(),
          size: Vector2.zero(),
          anchor: Anchor.topLeft,
          paint: Paint()..color = const Color(0xFF000000),
          priority: 0,
        ) ;
  @override
  Future<void> onLoad() async {
    await super.onLoad();
    size = gameRef.size.clone();
    position = Vector2.zero();
    paint.color = paint.color.withOpacity(alpha);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size.clone();
    position = Vector2.zero();
  }

  @override
  void onTapDown(TapDownEvent event) {
    // CHẶN lan truyền & đóng panel
    event.handled = true;
    onClose();
  }
}

/// Ảnh sách ở giữa (book1)
class _BookImage extends SpriteComponent {
  _BookImage({
    required Sprite sprite,
    required Vector2 size,
    required Vector2 position,
  }) : super(
          sprite: sprite,
          size: size,
          position: position,
          anchor: Anchor.center,
          priority: 1,
        );
}
class _NextArrowButton extends PositionComponent with TapCallbacks {
  final VoidCallback onPressed;

  // Constructor mặc định: truyền position top-left trực tiếp
  _NextArrowButton({
    required Vector2 position,
    required this.onPressed,
  }) : super(
          position: position,
          size: Vector2(52, 36),
          anchor: Anchor.topLeft,
          priority: 3,
        ) ;

  // 🔥 Constructor Cách B: đặt theo lề phải/dưới của ảnh sách
  // ignore: unused_element
  _NextArrowButton.byBottomRight({
    required Vector2 bookTopLeft,   // top-left của ảnh sách (đã scale)
    required Vector2 bookSize,      // kích thước ảnh sách (đã scale)
    required this.onPressed,
    double marginRightPx = 50,      // lề phải
    double marginBottomPx = 16,     // lề dưới
  }) : super(
          // Tính top-left của nút theo lề phải/dưới
          position: Vector2(
            bookTopLeft.x + bookSize.x - marginRightPx - 52, // 52 = width nút
            bookTopLeft.y + bookSize.y - marginBottomPx - 36, // 36 = height nút
          ),
          size: Vector2(52, 36),
          anchor: Anchor.topLeft,
          priority: 3,
        ){
            debugMode = true; 
        }

  bool _pressed = false;

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    // nền bo góc khớp đúng hitbox 0..size
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.x, size.y),
      const Radius.circular(10),
    );
    final bg = Paint()..color = const Color(0xFFEDE7DC);
    canvas.drawRRect(r, bg);

    // mũi tên canh giữa theo size
    final cx = size.x / 2, cy = size.y / 2;
    final p = Path()
      ..moveTo(cx - 10, cy - 10)
      ..lineTo(cx + 12, cy)
      ..lineTo(cx - 10, cy + 10)
      ..close();
    final arrowPaint = Paint()
      ..color = const Color(0xFF2E2A24)
      ..style = PaintingStyle.fill;
    canvas.drawPath(p, arrowPaint);
  }

  @override
  void onTapDown(TapDownEvent event) {
    _pressed = true;
    scale = Vector2.all(0.92);
  }

  @override
  void onTapUp(TapUpEvent event) {
    scale = Vector2.all(1.0);
    if (_pressed) onPressed();
    _pressed = false;
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    scale = Vector2.all(1.0);
    _pressed = false;
  }
}


 // ======= Kiểu dữ liệu: mỗi công thức 2 dòng =======
  class RecipeEntry {
    final String title; // "Tên công thức:" (đã có dấu :)
    final String items; // "Nguyên liệu xSố phần + ..."
    const RecipeEntry(this.title, this.items);
  }
class _BookPanel extends PositionComponent with HasGameRef<FlameGame> {
  // Ảnh nền sách & animation lật
  final String bookBase;       // ví dụ 'book1.png'
  final List<String> flipSeq;  // ['book2.png'..'book7.png']
  final double maxWidthPct;    // kích thước hiển thị ảnh sách theo màn hình
  final double maxHeightPct;
  final double flipStep;       // thời lượng mỗi frame (giây), vd 0.1
  double gutterPx = 50;
  _BookPanel({
    this.bookBase = 'book1.png',
    // ignore: unused_element_parameter
    this.flipSeq = const [
      'book2.png','book3.png','book4.png',
      'book5.png','book6.png','book7.png',
    ],
    this.maxWidthPct = 0.75,
    this.maxHeightPct = 0.8,
    // ignore: unused_element_parameter
    this.flipStep = 0.1,
  }) : super(priority: 20000, anchor: Anchor.topLeft);

  // ======= Layout ảnh sách =======
  late Vector2 _display; // kích thước ảnh sách sau khi scale
  late Vector2 _center;  // tâm màn hình
  late _BookImage _bookImage;

  // ======= Cấu hình lề/vi-chỉnh label bên trong ảnh =======
  // Lề theo tỉ lệ kích thước ảnh (dễ chỉnh để khớp nền 'book1.png')
  double pagePadXFactor = 0.10; // lề trái/phải trong mỗi trang
  double pagePadYFactor = 0.15; // lề trên/dưới

  // Vi-chỉnh thêm theo pixel (nếu cần khớp gáy/tràn mép)
  double fineLeftDx  = 0.0;   // dịch trang trái theo trục X
  double fineRightDx = 0.0;   // dịch trang phải theo trục X
  double fineDy      = 0.0;   // dịch cả hai trang theo trục Y

  // ======= Phân trang dữ liệu =======
  static const int _itemsPerPage = 7;  // 7 công thức / trang
  late final List<RecipeEntry> _allEntries;                   // toàn bộ công thức (đã format 2 dòng)
  late final List<List<RecipeEntry>> _pages;                  // mỗi page 7 entry
  late final List<List<List<RecipeEntry>>> _spreads;          // mỗi spread gồm [leftPage, rightPage]
  int _spreadIndex = 0;                                       // spread hiện tại (0..n-1)

  // ======= Text style =======
  final double _fontSize = 9.0;
  final double _lineGap  = 10.0;
  double get _lineHeight => _fontSize + _lineGap;

  // Mỗi công thức gồm 2 label → entryHeight = 2 dòng
  double get _entryHeight => _lineHeight * 2;

  // Labels hiện tại để tiện remove khi đổi trang
  final List<Label> _labels = [];

  // Cờ animation đang chạy (chặn spam)
  bool _animating = false;

  // Format 1 công thức (key + parts) thành 1 entry (2 dòng)
    RecipeEntry _formatRecipeEntry(String key, List<Part> parts) {
      // ✅ tên công thức tiếng Việt có dấu
      final titleVN = Util.displayNameFromRecipeKey(key);
      // ✅ tên nguyên liệu tiếng Việt + số phần
      final items = parts
          .map((p) => '${Util.displayNameFromBtname(p.ingredient)} x${p.weight}')
          .join(' + ');

      return RecipeEntry('$titleVN:', items);
    }

  // Chia list entry thành các page (7 entry/page)
  List<List<RecipeEntry>> _chunkEntries(List<RecipeEntry> src, int size) {
    final out = <List<RecipeEntry>>[];
    for (int i = 0; i < src.length; i += size) {
      out.add(src.sublist(i, (i + size > src.length) ? src.length : i + size));
    }
    return out;
  }

  // Ghép 2 page thành 1 spread (trang trái + trang phải)
  List<List<List<RecipeEntry>>> _makeSpreads(List<List<RecipeEntry>> pages) {
    final spreads = <List<List<RecipeEntry>>>[];
    for (int i = 0; i < pages.length; i += 2) {
      final left  = pages[i];
      final right = (i + 1 < pages.length) ? pages[i + 1] : <RecipeEntry>[];
      spreads.add([left, right]);
    }
    return spreads;
  }

  // Xoá các label cũ trước khi vẽ spread mới
  void _clearLabels() {
    for (final l in _labels) { l.removeFromParent(); }
    _labels.clear();
  }

  // Vẽ 1 công thức (2 dòng) tại vị trí (top-left) + index (0..6) trong trang
  void _addRecipe(Vector2 topLeft, int index, RecipeEntry e) {
    final y0 = topLeft.y + index * _entryHeight;

    // Dòng 1: • Tên công thức:
    final titleLbl = Label(
      pos: Vector2(topLeft.x, y0),
      text: '• ${e.title}',
      fontSize: _fontSize,
      color: const Color(0xFF2E2A24),
    )..anchor = Anchor.topLeft
     ..priority = 2;
    add(titleLbl);
    _labels.add(titleLbl);

    // Dòng 2: nguyên liệu (thụt vào 1 chút)
    final itemsLbl = Label(
      pos: Vector2(topLeft.x + 18, y0 + _lineHeight),
      text: e.items,
      fontSize: _fontSize,
      color: const Color(0xFF4A423A),
    )..anchor = Anchor.topLeft
     ..priority = 2;
    add(itemsLbl);
    _labels.add(itemsLbl);
  }

  // Vẽ cả spread (2 trang)
  void _renderSpread(int spreadIdx) {
    _clearLabels();

    // Tính lề & các toạ độ cần thiết
    final pagePaddingX = _display.x * pagePadXFactor;
    final pagePaddingY = _display.y * pagePadYFactor;

    final bookTopLeft = _center - _display / 2;

    final leftTop  = Vector2(
      bookTopLeft.x + pagePaddingX + fineLeftDx + gutterPx,          // đẩy TRÁI vào giữa
      bookTopLeft.y + pagePaddingY + fineDy,
    );
    final rightTop = Vector2(
      bookTopLeft.x + _display.x / 2 + pagePaddingX + fineRightDx - gutterPx, // kéo PHẢI vào giữa
      bookTopLeft.y + pagePaddingY + fineDy,
    );


    // Lấy trang trái/phải
    final spread = _spreads[spreadIdx];
    final left  = spread[0];
    final right = spread[1];

    // Mỗi trang tối đa 7 entry
    for (var i = 0; i < left.length && i < _itemsPerPage; i++) {
      _addRecipe(leftTop, i, left[i]);
    }
    for (var i = 0; i < right.length && i < _itemsPerPage; i++) {
      _addRecipe(rightTop, i, right[i]);
    }
  }

  // Chạy animation lật, xong rồi gọi after()
  Future<void> _playFlipThen(void Function() after) async {
    if (_animating) return;
    _animating = true;

    // Tạo animation (KHÔNG loop)
    final frames = <SpriteAnimationFrame>[];
    for (final name in flipSeq) {
      final img = await gameRef.images.load(name);
      frames.add(SpriteAnimationFrame(Sprite(img), flipStep));
    }
    final anim = SpriteAnimation(frames, loop: false);

    final animComp = SpriteAnimationComponent(
      animation: anim,
      size: _display,
      position: _center,
      anchor: Anchor.center,
      priority: 2,           // trên book1
      removeOnFinish: true,
    );
    add(animComp);

    // đợi animation xong (flipSeq.length * flipStep)
    final totalMs = (flipSeq.length * flipStep * 1000).round();
    await Future.delayed(Duration(milliseconds: totalMs));

    after();            // đổi trang sau khi lật xong
    _animating = false;
  }

  // Sang cặp 2 trang kế tiếp (vòng lại đầu khi hết)
  void _nextSpread() {
    if (_spreads.isEmpty) return;
    _playFlipThen(() {
      _spreadIndex = (_spreadIndex + 1) % _spreads.length;
      _renderSpread(_spreadIndex);
    });
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // 1) Backdrop (tap để đóng) – class đã có sẵn trong file
    add(_Backdrop(
      onClose: () => removeFromParent(),
      alpha: 0.15,
    )..priority = 0);

    // 2) Ảnh nền book1 ở giữa
    final img = await gameRef.images.load(bookBase);
    final sp  = Sprite(img);
    final src = sp.srcSize;

    final maxW = gameRef.size.x * maxWidthPct;
    final maxH = gameRef.size.y * maxHeightPct;
    final sW = maxW / src.x;
    final sH = maxH / src.y;
    final scale = sW < sH ? sW : sH;

    _display = Vector2(src.x * scale, src.y * scale);
    _center  = gameRef.size / 2;

    _bookImage = _BookImage(sprite: sp, size: _display, position: _center);
    add(_bookImage);

    // 3) Chuẩn bị dữ liệu từ drinkRecipes
    _allEntries = [
      for (final e in drinkRecipes.entries) _formatRecipeEntry(e.key, e.value),
    ];
    _pages   = _chunkEntries(_allEntries, _itemsPerPage); // 7 công thức/trang
    _spreads = _makeSpreads(_pages);                      // 2 trang/spread

    // 4) Vẽ spread đầu (2 trang đầu = 14 công thức)
    _spreadIndex = 0;
    if (_spreads.isNotEmpty) _renderSpread(_spreadIndex);

    // 5) Nút mũi tên ở góc phải-dưới của quyển sách
    final arrowOffsetX = _display.x * 0.5 - 90; // lùi vào 1 chút
    final arrowOffsetY = _display.y * 0.5 - 100;
    final arrowPos = Vector2(_center.x + arrowOffsetX, _center.y + arrowOffsetY);

    add(_NextArrowButton(
      position: arrowPos,
      onPressed: _nextSpread,
    ));
  }
}

/// Nút Book (HUD) – bấm để mở panel
class BookButton extends SpriteComponent
    with HasGameRef<FlameGame>, TapCallbacks {
  final double posXPct;
  final double posYPct;
  final double widthPx;
  final double heightPx;
  final String assetName; // icon nút
  final String bookBase;  // 'book1.png'
  final double maxWidthPct;
  final double maxHeightPct;

  bool _pressed = false;
  bool _opened = false;

  BookButton({
    this.assetName = 'book.png',
    this.bookBase = 'book1.png',
    this.posXPct = 0.90,
    this.posYPct = 0.06,
    this.widthPx = 96,
    this.heightPx = 80,
    this.maxWidthPct = 0.75,
    this.maxHeightPct = 0.8,
  }) : super(priority: 10000, anchor: Anchor.topRight);

  @override
  Future<void> onLoad() async {
    size = Vector2(widthPx, heightPx);
    sprite = Sprite(await gameRef.images.load(assetName));
    position = Vector2(gameRef.size.x * posXPct, gameRef.size.y * posYPct);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    position = Vector2(size.x * posXPct, size.y * posYPct);
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_pressed) return;
    _pressed = true;
    scale = Vector2.all(0.95);
  }

  @override
  void onTapUp(TapUpEvent event) {
    scale = Vector2.all(1.0);
    _pressed = false;
    if (_opened) return;
    _opened = true;

    parent?.add(_BookPanel(
      bookBase: bookBase,
      maxWidthPct: maxWidthPct,
      maxHeightPct: maxHeightPct,
    ));

    Future.microtask(() => _opened = false);
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    scale = Vector2.all(1.0);
    _pressed = false;
  }
}
