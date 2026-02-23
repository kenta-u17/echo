import 'package:flutter/material.dart';

/// ゲームオーバー画面の統計カード
///
/// クリア画面の StatCard と同構造だが、赤系カラーで統一。
/// ホラー演出意図:
/// - 暗い背景 + 赤い値でゲームオーバーの絶望感を強調
/// - 遅延表示で結果を「告知」する演出
class GameOverStatCard extends StatefulWidget {
  final String icon;
  final String label;
  final String value;
  final Duration revealDelay;

  const GameOverStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.revealDelay = Duration.zero,
  });

  @override
  State<GameOverStatCard> createState() => _GameOverStatCardState();
}

class _GameOverStatCardState extends State<GameOverStatCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<double> _slideY;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideY = Tween<double>(begin: 16.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    Future.delayed(widget.revealDelay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: Offset(0, _slideY.value),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          // より暗い背景（仕様書: #111827/30%）
          color: const Color(0x4D111827),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            // 暗めのグレーボーダー（仕様書: #1F2937）
            color: const Color(0xFF1F2937),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            // アイコン
            Text(widget.icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 12),
            // ラベル
            Expanded(
              child: Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  // セカンダリテキスト（仕様書: #9CA3AF）
                  color: Color(0xFF9CA3AF),
                ),
              ),
            ),
            // 値（赤）
            Text(
              widget.value,
              style: const TextStyle(
                fontFamily: 'Courier',
                fontSize: 28,
                fontWeight: FontWeight.bold,
                // 赤い値（仕様書: #EF4444）
                color: Color(0xFFEF4444),
                shadows: [
                  Shadow(
                    color: Color(0x99EF4444), // 赤いグロー
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
