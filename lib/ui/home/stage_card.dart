import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../constants/echo_colors.dart';
import '../../constants/echo_text_styles.dart';
import '../widgets/floating_widget.dart';
import '../widgets/scan_line.dart';

/// ステージカードのデータモデル
class StageData {
  final int id;
  final String name;
  final String subtitle;

  const StageData({
    required this.id,
    required this.name,
    required this.subtitle,
  });
}

/// ステージカード
/// アンロック済み / ロック中 / クリア済みの状態に応じて外観が変わる
/// 浮遊アニメーション・スキャンライン・ホバーエフェクト付き
class StageCard extends StatefulWidget {
  final StageData stage;
  final bool isUnlocked;
  final bool isCleared;
  final int index; // 浮遊アニメーションのディレイ計算用
  final VoidCallback? onTap;

  const StageCard({
    super.key,
    required this.stage,
    required this.isUnlocked,
    required this.isCleared,
    required this.index,
    this.onTap,
  });

  @override
  State<StageCard> createState() => _StageCardState();
}

class _StageCardState extends State<StageCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return FloatingWidget(
      duration: Duration(
        milliseconds: (3000 + widget.index * 500),
      ),
      delay: Duration(milliseconds: widget.index * 200),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTap: () {
            if (!widget.isUnlocked) {
              HapticFeedback.lightImpact();
              return;
            }
            widget.onTap?.call();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              color: widget.isUnlocked
                  ? EchoColors.cardBackground
                  : EchoColors.cardBackgroundLocked,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _borderColor(),
                width: 1,
              ),
              boxShadow: (_isHovered && widget.isUnlocked)
                  ? [
                      BoxShadow(
                        color: EchoColors.primaryGlow,
                        blurRadius: 20,
                      ),
                    ]
                  : [],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                children: [
                  // スキャンライン（アンロック時のみ）
                  // Positioned.fill: SizedBox.expand()がListView内で無限高さになるのを防ぐ
                  // → Stackのサイズ計算から除外しPaddingコンテンツが高さを決定する
                  if (widget.isUnlocked) const Positioned.fill(child: ScanLine()),
                  // カードコンテンツ
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    child: Row(
                      children: [
                        // ステージ番号
                        SizedBox(
                          width: 64,
                          child: Text(
                            widget.stage.id.toString().padLeft(2, '0'),
                            style: widget.isUnlocked
                                ? EchoTextStyles.stageNumber
                                : EchoTextStyles.stageNumberLocked,
                          ),
                        ),
                        const SizedBox(width: 16),
                        // ステージ名・サブタイトル
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.isUnlocked
                                    ? widget.stage.name
                                    : '???',
                                style: widget.isUnlocked
                                    ? EchoTextStyles.stageName
                                    : EchoTextStyles.stageNameLocked,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.isUnlocked
                                    ? widget.stage.subtitle
                                    : '--- locked ---',
                                style: widget.isUnlocked
                                    ? EchoTextStyles.stageSubtitle
                                    : EchoTextStyles.stageSubtitleLocked,
                              ),
                            ],
                          ),
                        ),
                        // クリア済みバッジ
                        if (widget.isCleared)
                          const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Icon(
                              Icons.check_circle_outline,
                              color: EchoColors.success,
                              size: 20,
                            ),
                          ),
                        // ロックアイコン
                        if (!widget.isUnlocked)
                          const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Icon(
                              Icons.lock_outline,
                              color: EchoColors.locked,
                              size: 20,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _borderColor() {
    if (!widget.isUnlocked) return EchoColors.cardBorderLocked;
    if (_isHovered) return EchoColors.cardBorderHover;
    return EchoColors.cardBorder;
  }
}
