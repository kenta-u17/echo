import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// リトライボタン（ゲームオーバー画面）
///
/// ホラー演出意図:
/// - 赤い発光ボーダーで「危険」を想起させながらも再挑戦を促す
/// - タップ時にリフレッシュアイコンが 180度回転し「やり直し」を表現
class RetryButton extends StatefulWidget {
  final VoidCallback onPressed;

  const RetryButton({super.key, required this.onPressed});

  @override
  State<RetryButton> createState() => _RetryButtonState();
}

class _RetryButtonState extends State<RetryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotate;
  late Animation<Color?> _borderColor;
  late Animation<Color?> _textColor;

  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    // ボーダー色: ダークレッド → 明るい赤
    _borderColor = ColorTween(
      begin: const Color(0xFF7F1D1D),
      end: const Color(0xFFEF4444),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    // テキスト色: 赤 → 明るい赤
    _textColor = ColorTween(
      begin: const Color(0xFFEF4444),
      end: const Color(0xFFFCA5A5),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    // アイコン回転: 0 → π（180度）
    _rotate = Tween<double>(begin: 0, end: pi).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    HapticFeedback.lightImpact();
    setState(() => _pressed = true);
    _controller.forward();
  }

  void _onTapUp(TapUpDetails _) {
    setState(() => _pressed = false);
    _controller.reverse();
    widget.onPressed();
  }

  void _onTapCancel() {
    setState(() => _pressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return GestureDetector(
          onTapDown: _onTapDown,
          onTapUp: _onTapUp,
          onTapCancel: _onTapCancel,
          child: Container(
            height: 64,
            margin: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              // 赤い暗いグラデーション背景
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x337F0A0A), // #7F0A0A / 20%
                  Color(0x1A450A0A), // #450A0A / 10%
                ],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _borderColor.value ?? const Color(0xFF7F1D1D),
                width: 2.0,
              ),
              boxShadow: _pressed
                  ? [
                      BoxShadow(
                        color: const Color(0x337F1D1D),
                        blurRadius: 20,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 回転するリフレッシュアイコン
                Transform.rotate(
                  angle: _rotate.value,
                  child: Icon(
                    Icons.refresh,
                    color: _textColor.value ?? const Color(0xFFEF4444),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'もう一度挑戦する',
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2.0,
                    color: _textColor.value ?? const Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// ステージ選択ボタン（中サイズ）
class StageSelectButton extends StatelessWidget {
  final VoidCallback onPressed;

  const StageSelectButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: 48,
        margin: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFF374151),
            width: 1.0,
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.grid_view, color: Color(0xFF6B7280), size: 18),
            SizedBox(width: 8),
            Text(
              'ステージ選択へ戻る',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF6B7280),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ホーム画面へ戻るテキストボタン
class HomeTextButton extends StatelessWidget {
  final VoidCallback onPressed;

  const HomeTextButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'ホーム画面へ戻る',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF374151),
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }
}
