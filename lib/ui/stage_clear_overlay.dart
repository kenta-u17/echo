import 'package:flutter/material.dart';
import '../systems/stage_data.dart';
import 'clear/checkmark_icon.dart';
import 'clear/stat_card.dart';
import 'clear/action_buttons.dart';

/// ステージクリアオーバーレイ
///
/// アニメーションタイムライン:
///   0.0s  画面フェードイン開始
///   0.5s  フェードイン完了
///   0.6s  チェックマーク（CheckmarkIcon内で自動開始）
///   1.2s  統計カード1（クリアタイム）フェードイン
///   1.6s  統計カード2（波紋使用回数）フェードイン
///   2.0s  統計カード3（遭遇回数）フェードイン
///   2.0s〜 待機状態（パルスグロー継続）
class StageClearOverlay extends StatefulWidget {
  final int clearedStage;
  final Duration clearTime;
  final int echoesUsed;
  final int encounterCount;
  final VoidCallback onNextStage;
  final VoidCallback onRetry;
  final VoidCallback onHome;

  const StageClearOverlay({
    super.key,
    required this.clearedStage,
    required this.clearTime,
    required this.echoesUsed,
    required this.encounterCount,
    required this.onNextStage,
    required this.onRetry,
    required this.onHome,
  });

  @override
  State<StageClearOverlay> createState() => _StageClearOverlayState();
}

class _StageClearOverlayState extends State<StageClearOverlay>
    with SingleTickerProviderStateMixin {
  // 画面フェードイン
  late AnimationController _fadeController;
  late Animation<double> _fadeOpacity;

  @override
  void initState() {
    super.initState();

    // 0.5秒でフェードイン
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeOpacity = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  /// クリアタイムを mm:ss 形式にフォーマット
  String _formatTime(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final stageData = getStageData(widget.clearedStage);
    final nextStageData = widget.clearedStage < kStageDataList.length
        ? getStageData(widget.clearedStage + 1)
        : null;

    // 遭遇回数 > 2 で警告
    final isEncounterWarning = widget.encounterCount > 2;

    return FadeTransition(
      opacity: _fadeOpacity,
      child: Container(
        // 全画面を暗い背景で覆う
        color: Colors.black.withValues(alpha: 0.95),
        child: SafeArea(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              // スクロールが不要な場合は画面高さ以上を確保
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height -
                    MediaQuery.of(context).padding.top -
                    MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),

                  // ─── チェックマークアイコン ───
                  // ホラー演出：チェックマークが描かれることで「生存」を確認させる
                  const CheckmarkIcon(),

                  const SizedBox(height: 24),

                  // ─── CLEARED テキスト ───
                  const Text(
                    'CLEARED',
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 12.0,
                      color: Color(0xFF00FFFF),
                      shadows: [
                        Shadow(
                          color: Color(0x8000FFFF),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ─── ステージ情報 ───
                  Text(
                    'STAGE ${widget.clearedStage.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 12,
                      letterSpacing: 3.0,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stageData.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFD1D5DB),
                    ),
                  ),

                  const SizedBox(height: 36),

                  // ─── 統計カード ───
                  // ホラー演出：遅延で順次表示し、結果を「発覚」させる
                  StatCard(
                    icon: '⏱',
                    label: 'クリアタイム',
                    value: _formatTime(widget.clearTime),
                    revealDelay: const Duration(milliseconds: 1200),
                  ),
                  StatCard(
                    icon: '〰',
                    label: '波紋使用回数',
                    value: widget.echoesUsed.toString(),
                    revealDelay: const Duration(milliseconds: 1600),
                  ),
                  StatCard(
                    icon: '👁',
                    label: '遭遇回数',
                    value: widget.encounterCount.toString(),
                    isWarning: isEncounterWarning,
                    revealDelay: const Duration(milliseconds: 2000),
                  ),

                  const SizedBox(height: 36),

                  // ─── アクションボタン ───
                  ActionButtons(
                    nextStageName: nextStageData?.name ?? 'ホーム画面へ',
                    hasNextStage: nextStageData != null,
                    onNextStage: widget.onNextStage,
                    onRetry: widget.onRetry,
                    onHome: widget.onHome,
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
