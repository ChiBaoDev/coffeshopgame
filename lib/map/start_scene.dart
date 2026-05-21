// lib/scenes/start_scene.dart
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'package:coffeeshopgame/state/game_flags.dart'; // 👈 dùng GameFlags
import 'instruct_screen.dart'; // 👈 màn hướng dẫn

class StartScene extends Component with HasGameRef<FlameGame> {
  static const overlayId = 'StartOverlay';

  static OverlayWidgetBuilder<FlameGame> overlayBuilder() {
    return (context, game) => _StartOverlay(game: game);
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();
    if (gameRef.overlays.isActive('joystick')) {
      gameRef.overlays.remove('joystick');
    }
    gameRef.overlays.add(overlayId);
  }

  @override
  void onRemove() {
    gameRef.overlays.remove(overlayId);
    super.onRemove();
  }
}

class _StartOverlay extends StatefulWidget {
  final FlameGame game;
  const _StartOverlay({required this.game});

  @override
  State<_StartOverlay> createState() => _StartOverlayState();
}

enum _Stage { splash, intro, loading }

class _StartOverlayState extends State<_StartOverlay>
    with TickerProviderStateMixin {
  static const String kBgPath = 'assets/tiles/intro.png';
  static const String kLogoPath = 'assets/tiles/logo.png';
  static const String kLogoPath2 = 'assets/tiles/logo2.png';

  late final AnimationController _introAnim;
  late final AnimationController _splashCtrl;
  late final Animation<double> _splashOpacity;
  late final Animation<double> _splashScale;

  bool _hasSave = false; // có save hay không
  bool _loadingSave = true; // đang kiểm tra save

  _Stage _stage = _Stage.splash;
  double _progress = 0.0;
  String? _error;

  @override
  void initState() {
    super.initState();

    _splashCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _splashOpacity =
        CurvedAnimation(parent: _splashCtrl, curve: Curves.easeOut);
    _splashScale = Tween<double>(begin: 0.98, end: 1.0).animate(
      CurvedAnimation(parent: _splashCtrl, curve: Curves.easeOut),
    );

    _introAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    )..repeat();

    _checkSavedProgress(); // kiểm tra save
    _runSplashSequence();
  }

  Future<void> _checkSavedProgress() async {
    // thử load, nếu không có thì reset về màn 1
    final has = await GameFlags.loadProgress();
    if (!has) {
      GameFlags.resetStageConfig();
    }
    if (!mounted) return;
    setState(() {
      _hasSave = has;
      _loadingSave = false;
    });
  }

  Future<void> _runSplashSequence() async {
    try {
      // ignore: use_build_context_synchronously
      await precacheImage(const AssetImage(kLogoPath), context);
    } catch (_) {}
    if (!mounted) return;
    _splashCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 2000));
    if (!mounted) return;
    setState(() => _stage = _Stage.intro);
  }

  @override
  void dispose() {
    _introAnim.dispose();
    _splashCtrl.dispose();
    super.dispose();
  }

  Future<void> _fakeLoad({
    Duration duration = const Duration(milliseconds: 2000),
  }) async {
    const tick = Duration(milliseconds: 16);
    final steps = (duration.inMilliseconds / tick.inMilliseconds).round();
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final eased =
          t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;
      if (!mounted) return;
      setState(() => _progress = eased.toDouble());
      await Future.delayed(tick);
    }
  }

  /// Logic chung khi thực sự vào game
  Future<void> _startGameCommon() async {
    setState(() {
      _stage = _Stage.loading;
      _progress = 0;
      _error = null;
    });

    try {
      await _fakeLoad(duration: const Duration(milliseconds: 2000));

      if (!Platform.isWindows) {
        widget.game.overlays.add('joystick');
      }

      widget.game.overlays.remove(StartScene.overlayId);
      // ignore: invalid_use_of_protected_member
      (widget.game.children.query<RouterComponent>().first)
          .pushReplacementNamed('overworld');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Lỗi: $e';
        _stage = _Stage.intro;
      });
    }
  }

  /// Chơi mới: xoá save + reset cấu hình
  Future<void> _onNewGame() async {
    await GameFlags.clearProgress();
    GameFlags.resetStageConfig();
    GameFlags.resetMoney();
    await _startGameCommon();
  }

  /// Tiếp tục: dùng config đã load
  Future<void> _onContinue() async {
    if (!_hasSave) {
      // phòng hờ, nếu không có save thì coi như chơi mới
      return _onNewGame();
    }
    GameFlags.resetMoney();
    await _startGameCommon();
  }

  // 👉 MỞ MÀN HƯỚNG DẪN (tap ngoài để thoát do barrierDismissible)
  void _showHowTo() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'HowTo',
      barrierColor: Colors.black.withOpacity(0.55),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (ctx, _, __) {
        return InstructScreen(
          onClose: () => Navigator.of(ctx).maybePop(),
          imagePaths: const [
            'assets/tiles/huongdan1.png',
            'assets/tiles/huongdan2.png',
            'assets/tiles/huongdan3.png',
            'assets/tiles/huongdan4.png',
            'assets/tiles/huongdan5.png',
          ],
        );
      },
      transitionBuilder: (_, anim, __, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOut);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.98, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.splash:
        return _buildSplash();
      case _Stage.intro:
        return _buildIntro();
      case _Stage.loading:
        return Stack(
          fit: StackFit.expand,
          children: [
            _buildIntroBackground(),
            _buildDim(),
            _buildLoaderCenter(),
          ],
        );
    }
  }

  Widget _buildSplash() {
    return Container(
      color: Colors.black,
      child: Center(
        child: AnimatedBuilder(
          animation: _splashCtrl,
          builder: (context, _) {
            return Opacity(
              opacity: _splashOpacity.value,
              child: Transform.scale(
                scale: _splashScale.value,
                child: Image.asset(
                  kLogoPath,
                  width: 300,
                  errorBuilder: (_, __, ___) => const Text(
                    'LOGO',
                    style: TextStyle(color: Colors.white, fontSize: 24),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return AnimatedBuilder(
      animation: _introAnim,
      builder: (context, _) {
        final size = MediaQuery.of(context).size;
        final isShort = size.height < 700; // màn thấp (đt nhỏ / nằm ngang)
        final alignY = isShort ? -0.35 : -0.22; // kéo cụm lên cao hơn
        final logoW = math.min(size.width * 0.4, 250.0); // logo responsive

        return Stack(
          fit: StackFit.expand,
          children: [
            _buildIntroBackground(),
            _buildDim(),

            // ⬆️ Kéo cụm lên gần logo
            Align(
              alignment: Alignment(0, alignY),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo
                    Image.asset(
                      kLogoPath2,
                      width: logoW,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Text(
                        'LOGO',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),

                    SizedBox(height: isShort ? 12 : 16),

                    // Cụm nút (Tiếp tục / Chơi mới / Hướng dẫn)
                    if (_loadingSave)
                      Column(
                        children: [
                          ElevatedButton(
                            onPressed: null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6C4E37),
                              foregroundColor: Colors.white70,
                              padding: EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: isShort ? 12 : 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 3,
                              minimumSize: const Size(220, 0),
                            ),
                            child: const Text(
                              'Đang kiểm tra...',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        children: [
                         if (_hasSave) ...[
  // 👉 Có save: Tiếp tục + Chơi mới (cùng style nút to)
  ElevatedButton(
    onPressed: _onContinue,
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF6C4E37),
      foregroundColor: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: 32,
        vertical: isShort ? 12 : 16,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 6,
      minimumSize: const Size(220, 0),
    ),
    child: Text(
      'Tiếp tục (Màn ${GameFlags.level})',
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),

  const SizedBox(height: 10),

  ElevatedButton(
    onPressed: _onNewGame,
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFF6C4E37),
      foregroundColor: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: 32,
        vertical: isShort ? 12 : 16,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 6,
      minimumSize: const Size(220, 0),
    ),
    child: const Text(
      'Chơi mới',
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
]
 else ...[
                            // 👉 Không có save: chỉ có "Chơi mới"
                            ElevatedButton(
                              onPressed: _onNewGame,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6C4E37),
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: isShort ? 12 : 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 6,
                                minimumSize: const Size(220, 0),
                              ),
                              child: const Text(
                                'Chơi mới',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 10),

                          // Nút Hướng dẫn
                          ElevatedButton.icon(
                            onPressed: _showHowTo,
                            icon: const Icon(Icons.help_outline),
                            label: const Text(
                              'Hướng dẫn',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6C4E37),
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: isShort ? 12 : 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 6,
                              minimumSize: const Size(220, 0),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            // Hint ở góc
            Positioned(
              bottom: 16,
              left: 16,
              child: Opacity(
                opacity: (0.55 +
                        0.45 *
                            (0.5 +
                                0.5 * math.sin(_phaseT(1.1)))) // 0..1
                    .clamp(0.0, 1.0),
                child: const Text(
                  'Nhấn nút để vào game',
                  style: TextStyle(
                    color: Colors.white70,
                    shadows: [
                      Shadow(blurRadius: 4, color: Colors.black54)
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildIntroBackground() {
    final v = _introAnim.value;
    final t = v * 2 * math.pi;
    final scale = 1.015 + 0.015 * math.sin(t);
    final dx = 12 * math.sin(t * 0.9);
    final dy = 6 * math.sin(t * 0.7 + math.pi / 3);
    final blur = 1.7 + 0.5 * math.sin(t + math.pi / 4);

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.scale(
        scale: scale,
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Image.asset(
            kBgPath,
            fit: BoxFit.cover,
            errorBuilder: (ctx, err, st) =>
                const ColoredBox(color: Colors.black),
          ),
        ),
      ),
    );
  }

  Widget _buildDim() => Container(color: Colors.black.withOpacity(0.35));

  double _phaseT(double mul) => _introAnim.value * 2 * math.pi * mul;

  Widget _buildLoaderCenter() {
    return Center(
      child: Container(
        width: 420,
        padding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Đang tải...',
                style: TextStyle(color: Colors.white)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 12,
                value: _progress.clamp(0.0, 1.0),
                backgroundColor: Colors.white12,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFFCE9E74)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(_progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
