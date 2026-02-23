import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'gameover/eye_icon.dart';
import 'gameover/gameover_stat_card.dart';
import 'gameover/retry_button.dart';

/// エンドレスモード ゲームオーバーオーバーレイ
///
/// アニメーションタイムライン:
///   0.0s  赤フラッシュ → 暗転（0.3秒）
///   0.3s  画面フェードイン開始
///   0.8s  フェードイン完了
///   0.8s  目のアイコン表示（パルス + 瞬き開始）
///   1.0s  GAME OVER テキスト表示
///   1.2s  統計カード1（生存時間）フェードイン
///   1.6s  統計カード2（スコア）フェードイン
///   2.0s  統計カード3（Echo使用回数）フェードイン
///   2.4s  統計カード4（移動距離）フェードイン
///   2.4s〜 グリッチ継続（3〜6秒間隔）
class EndlessGameOverOverlay extends StatefulWidget {
  final Duration survivedTime;
  final int score;
  final int echoesUsed;
  final double distanceInMeters;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  const EndlessGameOverOverlay({
    super.key,
    required this.survivedTime,
    required this.score,
    required this.echoesUsed,
    required this.distanceInMeters,
    required this.onRestart,
    required this.onHome,
  });

  @override
  State<EndlessGameOverOverlay> createState() => _EndlessGameOverOverlayState();
}

class _EndlessGameOverOverlayState extends State<EndlessGameOverOverlay>
    with TickerProviderStateMixin {
  // 画面フェードイン
  late AnimationController _fadeController;
  late Animation<double> _fadeOpacity;

  // グリッチエフェクト
  bool _isGlitching = false;
  Timer? _glitchTimer;
  final _random = Random();

  @override
  void initState() {
    super.initState();

    // 0.5秒でフェードイン（0.3秒のフラッシュ後に開始）
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeOpacity = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    // 0.3秒後にフェードイン開始
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _fadeController.forward();
    });

    _scheduleGlitch();
  }

  /// 3〜6秒間隔でグリッチをスケジュール
  void _scheduleGlitch() {
    final intervalSec = 3 + _random.nextInt(4); // 3〜6秒
    _glitchTimer = Timer(Duration(seconds: intervalSec), () {
      if (!mounted) return;
      setState(() => _isGlitching = true);
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          setState(() => _isGlitching = false);
          _scheduleGlitch();
        }
      });
    });
  }

  @override
  void dispose() {
    _glitchTimer?.cancel();
    _fadeController.dispose();
    super.dispose();
  }

  /// 生存時間を mm:ss 形式にフォーマット
  String _formatTime(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// スコアを3桁カンマ区切りでフォーマット
  String _formatScore(int score) {
    final str = score.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  /// 移動距離を「XXm」形式にフォーマット
  String _formatDistance(double meters) => '${meters.toInt()}m';

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ─── グリッチオーバーレイ（赤 + ダークレッド）───
        // ホラー演出: 3〜6秒間隔で発生し、不安定さを演出
        if (_isGlitching) ...[
          Positioned.fill(
            child: Transform.translate(
              offset: const Offset(2, 0),
              child: Container(color: const Color(0x1AEF4444)),
            ),
          ),
          Positioned.fill(
            child: Transform.translate(
              offset: const Offset(-2, 0),
              child: Container(color: const Color(0x1A7F1D1D)),
            ),
          ),
        ],

        // ─── 暗いビネット（80%）───
        IgnorePointer(
          child: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.0,
                colors: [Colors.transparent, Color(0xCC000000)],
                stops: [0.2, 1.0],
              ),
            ),
          ),
        ),

        // ─── メインコンテンツ（フェードイン） ───
        FadeTransition(
          opacity: _fadeOpacity,
          child: Container(
            color: Colors.black.withValues(alpha: 0.92),
            child: SafeArea(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height -
                        MediaQuery.of(context).padding.top -
                        MediaQuery.of(context).padding.bottom,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),

                      // ─── 目のアイコン ───
                      const EyeIcon(),

                      const SizedBox(height: 24),

                      // ─── GAME OVER テキスト ───
                      Text(
                        'GAME OVER',
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 12.0,
                          // グリッチ時は白に変色
                          color: _isGlitching
                              ? Colors.white
                              : const Color(0xFFEF4444),
                          shadows: const [
                            Shadow(
                              color: Color(0x99EF4444),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // ─── 死因 ───
                      // ホラー演出: 短い文でプレイヤーの死を突きつける
                      const Text(
                        '追跡者に捕捉',
                        style: TextStyle(
                          fontSize: 12,
                          letterSpacing: 3.0,
                          color: Color(0xFFEF4444),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // ─── モード情報 ───
                      const Text(
                        'ENDLESS MODE',
                        style: TextStyle(
                          fontFamily: 'Courier',
                          fontSize: 12,
                          letterSpacing: 3.0,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '終わりなき深淵',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF6B7280),
                        ),
                      ),

                      const SizedBox(height: 36),

                      // ─── 統計カード ───
                      // ホラー演出: 遅延で順次表示し、「記録」として告知する
                      GameOverStatCard(
                        icon: '⏱',
                        label: '生存時間',
                        value: _formatTime(widget.survivedTime),
                        revealDelay: const Duration(milliseconds: 1200),
                      ),
                      GameOverStatCard(
                        icon: '⭐',
                        label: 'スコア',
                        value: _formatScore(widget.score),
                        revealDelay: const Duration(milliseconds: 1600),
                      ),
                      GameOverStatCard(
                        icon: '〰',
                        label: '波紋使用回数',
                        value: widget.echoesUsed.toString(),
                        revealDelay: const Duration(milliseconds: 2000),
                      ),
                      GameOverStatCard(
                        icon: '📍',
                        label: '移動距離',
                        value: _formatDistance(widget.distanceInMeters),
                        revealDelay: const Duration(milliseconds: 2400),
                      ),

                      const SizedBox(height: 36),

                      // ─── アクションボタン ───
                      RetryButton(onPressed: widget.onRestart),
                      const SizedBox(height: 12),
                      _EndlessModeSelectButton(onPressed: widget.onHome),
                      const SizedBox(height: 4),
                      _HomeTextButton(onPressed: widget.onHome),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// モード選択へ戻るボタン（エンドレス用）
class _EndlessModeSelectButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _EndlessModeSelectButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 280,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: const Color(0xFF374151),
            width: 1,
          ),
        ),
        child: const Text(
          'モード選択へ戻る',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 2.0,
            color: Color(0xFF9CA3AF),
          ),
        ),
      ),
    );
  }
}

/// ホームへ戻るテキストボタン（エンドレス用）
class _HomeTextButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _HomeTextButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      child: const Text(
        'モード選択へ',
        style: TextStyle(
          fontSize: 12,
          color: Color(0xFF6B7280),
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}
