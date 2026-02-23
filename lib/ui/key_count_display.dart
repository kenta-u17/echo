import 'dart:async';
import 'package:flutter/material.dart';
import '../echo_game.dart';

/// 鍵収集カウント表示ウィジェット
///
/// ステージ2以降で右上に表示される。
/// Timer で定期的にゲーム状態をポーリングして再描画する。
///
/// ホラー演出意図：
/// - 「あと何個…」という焦りを与えるミニマルな表示
/// - 全収集時はシアン色に変わりゴールへ向かうことを示す
class KeyCountDisplay extends StatefulWidget {
  final EchoGame game;

  const KeyCountDisplay({super.key, required this.game});

  @override
  State<KeyCountDisplay> createState() => _KeyCountDisplayState();
}

class _KeyCountDisplayState extends State<KeyCountDisplay>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;
  late Timer _pollTimer;

  int _displayedCount = 0;

  @override
  void initState() {
    super.initState();

    // 鍵収集時のパルスアニメーション
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutBack),
    );

    // 100ms ごとにゲーム状態をポーリング
    _pollTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted) return;
      final current = widget.game.keysCollected;
      if (current != _displayedCount) {
        setState(() => _displayedCount = current);
        // 収集した瞬間にパルス演出
        _pulseController.forward(from: 0.0);
      }
    });
  }

  @override
  void dispose() {
    _pollTimer.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final required = widget.game.currentStage >= 2 ? 3 : 0;

    // ステージ2以降のみ表示
    if (required == 0) return const SizedBox.shrink();

    final allCollected = _displayedCount >= required;

    return ScaleTransition(
      scale: _pulseAnim,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.60),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            // 全収集：シアン（ゴールへ）/ 未収集：黄色（まだ探せ）
            color: allCollected
                ? const Color(0xFF00FFFF).withValues(alpha: 0.8)
                : const Color(0xFFFFD700).withValues(alpha: 0.4),
            width: 1.0,
          ),
          boxShadow: allCollected
              ? [
                  BoxShadow(
                    color: const Color(0xFF00FFFF).withValues(alpha: 0.3),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(required, (i) {
            final isObtained = i < _displayedCount;
            return Padding(
              padding: EdgeInsets.only(right: i < required - 1 ? 6 : 0),
              child: _KeySlot(obtained: isObtained),
            );
          }),
        ),
      ),
    );
  }
}

/// 個別の鍵スロットアイコン
class _KeySlot extends StatelessWidget {
  final bool obtained;

  const _KeySlot({required this.obtained});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: obtained
            ? const Color(0xFFFFD700).withValues(alpha: 0.20)
            : Colors.transparent,
        border: Border.all(
          color: obtained
              ? const Color(0xFFFFD700).withValues(alpha: 0.9)
              : const Color(0xFF374151),
          width: 1.5,
        ),
        boxShadow: obtained
            ? [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.45),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      child: Center(
        child: Text(
          obtained ? '🗝' : '',
          style: const TextStyle(fontSize: 10, height: 1.0),
        ),
      ),
    );
  }
}
