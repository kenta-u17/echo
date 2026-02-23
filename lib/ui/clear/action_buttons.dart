import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// クリア画面のアクションボタン群
///
/// - NEXT STAGE ボタン（64px、次のステージ名表示、タップでグロー）
/// - リトライボタン（48px、このステージをやり直す）
/// - ホームボタン（テキストボタン）
class ActionButtons extends StatelessWidget {
  final String nextStageName;
  final bool hasNextStage;
  final VoidCallback onNextStage;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  const ActionButtons({
    super.key,
    required this.nextStageName,
    required this.hasNextStage,
    required this.onNextStage,
    required this.onRetry,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // NEXT STAGE ボタン
          if (hasNextStage)
            _NextStageButton(
              nextStageName: nextStageName,
              onTap: onNextStage,
            )
          else
            // 最終ステージの場合はホーム誘導
            _NextStageButton(
              nextStageName: 'ホーム画面へ',
              onTap: onHome,
            ),

          const SizedBox(height: 12),

          // リトライボタン
          _RetryButton(onTap: onRetry),

          const SizedBox(height: 8),

          // ホームボタン（テキスト）
          _HomeTextButton(onTap: onHome),
        ],
      ),
    );
  }
}

/// NEXT STAGE ボタン
///
/// ホラー演出：暗闇のグラデーション背景、タップ時にシアングロー
class _NextStageButton extends StatefulWidget {
  final String nextStageName;
  final VoidCallback onTap;

  const _NextStageButton({
    required this.nextStageName,
    required this.onTap,
  });

  @override
  State<_NextStageButton> createState() => _NextStageButtonState();
}

class _NextStageButtonState extends State<_NextStageButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;
  late Animation<double> _arrowSlide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _arrowSlide = Tween<double>(begin: 0.0, end: 4.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    _controller.forward();
    HapticFeedback.lightImpact();
  }

  void _onTapUp(TapUpDetails _) {
    _controller.reverse();
    widget.onTap();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final glow = _glowAnimation.value;
          return Container(
            height: 64,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0x33164E4E), // 20%
                  Color(0x1A0D3A3A), // 10%
                ],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                // 通常: #0D4F4F、ホバー: #00FFFF
                color: Color.lerp(
                  const Color(0xFF0D4F4F),
                  const Color(0xFF00FFFF),
                  glow,
                )!,
                width: 2.0,
              ),
              boxShadow: glow > 0
                  ? [
                      BoxShadow(
                        color: const Color(0xFF00FFFF)
                            .withValues(alpha: glow * 0.25),
                        blurRadius: glow * 16,
                        spreadRadius: glow * 1,
                      ),
                    ]
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  // 左側テキスト
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NEXT STAGE',
                          style: TextStyle(
                            fontFamily: 'Courier',
                            fontSize: 10,
                            letterSpacing: 2.5,
                            color: Color.lerp(
                              const Color(0xFF00FFFF).withValues(alpha: 0.6),
                              const Color(0xFF00FFFF),
                              glow,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.nextStageName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Color.lerp(
                              const Color(0xFF00FFFF),
                              const Color(0xFFFFFFFF),
                              glow,
                            ),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),

                  // 矢印（タップ時にスライド）
                  Transform.translate(
                    offset: Offset(_arrowSlide.value, 0),
                    child: Text(
                      '→',
                      style: TextStyle(
                        fontSize: 20,
                        color: Color.lerp(
                          const Color(0xFF00FFFF).withValues(alpha: 0.7),
                          const Color(0xFF00FFFF),
                          glow,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// リトライボタン
///
/// 高さ48px、グレーボーダー
class _RetryButton extends StatefulWidget {
  final VoidCallback onTap;

  const _RetryButton({required this.onTap});

  @override
  State<_RetryButton> createState() => _RetryButtonState();
}

class _RetryButtonState extends State<_RetryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        HapticFeedback.lightImpact();
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 48,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _pressed
                ? const Color(0xFF374151)
                : const Color(0xFF1F2937),
            width: 1.0,
          ),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🔄', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Text(
                'このステージをやり直す',
                style: TextStyle(
                  fontSize: 13,
                  letterSpacing: 0.5,
                  color: _pressed
                      ? const Color(0xFFD1D5DB)
                      : const Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ホームボタン（テキストのみ）
class _HomeTextButton extends StatefulWidget {
  final VoidCallback onTap;

  const _HomeTextButton({required this.onTap});

  @override
  State<_HomeTextButton> createState() => _HomeTextButtonState();
}

class _HomeTextButtonState extends State<_HomeTextButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'ホーム画面へ戻る',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 1.5,
            color: _isPressed
                ? const Color(0xFF9CA3AF)
                : const Color(0xFF4B5563),
          ),
        ),
      ),
    );
  }
}
