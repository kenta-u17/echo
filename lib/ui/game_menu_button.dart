import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ゲーム中のメニューボタン（左上・円形ハンバーガー）
/// ホーム画面へ戻るためのUI
///
/// ホラー演出：半透明・極細の線でゲーム画面に溶け込ませる
class GameMenuButton extends StatefulWidget {
  final VoidCallback onTap;

  const GameMenuButton({super.key, required this.onTap});

  @override
  State<GameMenuButton> createState() => _GameMenuButtonState();
}

class _GameMenuButtonState extends State<GameMenuButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    setState(() => _pressed = true);
    _controller.forward();
    HapticFeedback.lightImpact();
  }

  void _onTapUp(TapUpDetails _) {
    setState(() => _pressed = false);
    _controller.reverse();
    widget.onTap();
  }

  void _onTapCancel() {
    setState(() => _pressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: _pressed ? 0.75 : 0.55),
            border: Border.all(
              // ホラー演出：シアン系の極細ボーダーでゲームUIに統一感を出す
              color: const Color(0xFF00FFFF).withValues(alpha: 0.25),
              width: 1.0,
            ),
          ),
          child: Center(
            child: _HamburgerIcon(
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ),
      ),
    );
  }
}

/// ハンバーガーアイコン（3本線）
class _HamburgerIcon extends StatelessWidget {
  final Color color;

  const _HamburgerIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Line(color: color, width: 18),
        const SizedBox(height: 4),
        _Line(color: color, width: 13), // 中段は短めでアクセント
        const SizedBox(height: 4),
        _Line(color: color, width: 18),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  final Color color;
  final double width;

  const _Line({required this.color, required this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 1.5,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }
}
