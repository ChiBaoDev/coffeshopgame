// lib/scenes/instruct_screen.dart
import 'package:flutter/material.dart';

class InstructScreen extends StatefulWidget {
  final List<String> imagePaths;
  final VoidCallback? onClose;

  const InstructScreen({
    super.key,
    required this.imagePaths,
    this.onClose,
  });

  @override
  State<InstructScreen> createState() => _InstructScreenState();
}

class _InstructScreenState extends State<InstructScreen> {
  late final PageController _page;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _page = PageController();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _goPrev() {
    if (_index > 0) {
      _page.previousPage(duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  void _goNext() {
    if (_index < widget.imagePaths.length - 1) {
      _page.nextPage(duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lưu ý: nền tối + tap bên ngoài để thoát do showGeneralDialog cung cấp (barrierDismissible)
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: LayoutBuilder(
          builder: (ctx, c) {
            final maxW = c.maxWidth * 0.9;
            final maxH = c.maxHeight * 0.85;

            return Container(
              constraints: BoxConstraints(maxWidth: maxW, maxHeight: maxH),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white24, width: 1),
                boxShadow: const [BoxShadow(blurRadius: 18, color: Colors.black54, spreadRadius: 2)],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _page,
                    itemCount: widget.imagePaths.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) {
                      return InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 2.5,
                        child: Container(
                          color: Colors.black,
                          alignment: Alignment.center,
                          child: Image.asset(
                            widget.imagePaths[i],
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Không tìm thấy ảnh hướng dẫn',
                                style: TextStyle(color: Colors.white70, fontSize: 16),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  // Mũi tên trái
                  Positioned(
                    left: 8, top: 0, bottom: 0,
                    child: IgnorePointer(
                      ignoring: _index == 0,
                      child: Center(
                        child: AnimatedOpacity(
                          opacity: _index == 0 ? 0.25 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: _ArrowButton(icon: Icons.chevron_left, onTap: _goPrev),
                        ),
                      ),
                    ),
                  ),

                  // Mũi tên phải
                  Positioned(
                    right: 8, top: 0, bottom: 0,
                    child: IgnorePointer(
                      ignoring: _index == widget.imagePaths.length - 1,
                      child: Center(
                        child: AnimatedOpacity(
                          opacity: _index == widget.imagePaths.length - 1 ? 0.25 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: _ArrowButton(icon: Icons.chevron_right, onTap: _goNext),
                        ),
                      ),
                    ),
                  ),

                  // Chỉ số trang (1/5)
                  Positioned(
                    right: 12, bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white24, width: 1),
                      ),
                      child: Text(
                        '${_index + 1}/${widget.imagePaths.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _ArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.35),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Icon(icon, size: 40, color: Colors.white),
        ),
      ),
    );
  }
}
