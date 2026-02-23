import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../echo_game.dart';

/// 波紋コンポーネント
/// ダブルタップで発生し、一時的に周囲を可視化する
///
/// ホラー演出意図：
/// - 波紋が完全な円にならないことでプレイヤーに空間の歪みを錯覚させる
/// - 見えた情報は常に「もう古い」可能性がある
class RippleComponent extends PositionComponent with HasGameReference<EchoGame> {
  static const double maxRadius = 400.0;
  static const double expansionSpeed = 250.0; // 拡大速度
  static const double duration = 2.5; // 持続時間（秒）

  double currentRadius = 0.0;
  double elapsedTime = 0.0;
  bool isExpired = false;

  RippleComponent({
    required Vector2 position,
  }) : super(
    position: position,
    anchor: Anchor.center,
  );

  /// 状態更新：波紋の拡大と寿命管理
  /// update()には描画ロジックを書かない（規約）
  @override
  void update(double dt) {
    super.update(dt);

    elapsedTime += dt;

    // 波紋を拡大（時間ベースで管理）
    currentRadius += expansionSpeed * dt;

    // 持続時間を超えたら削除マーク
    if (elapsedTime >= duration || currentRadius >= maxRadius) {
      isExpired = true;
      removeFromParent();
    }
  }

  /// 描画処理：波紋と可視化エリアの描画
  /// render()には状態変更を書かない（規約）
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (isExpired) return;

    // 透明度を時間経過で減少（opacity = 1 - (elapsed / maxDuration)）
    final opacity = (1.0 - (elapsedTime / duration)).clamp(0.0, 1.0);

    // 可視化エリアの円（半透明の塗りつぶし）
    final visibilityPaint = Paint()
      ..color = Colors.white.withValues(alpha: opacity * 0.08)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset.zero, currentRadius, visibilityPaint);

    // 波紋の円を描画（複数の円で波紋効果）
    for (int i = 0; i < 3; i++) {
      final radius = currentRadius - (i * 20);
      if (radius > 0) {
        final paint = Paint()
          ..color = Colors.white.withValues(alpha: opacity * 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;

        canvas.drawCircle(Offset.zero, radius, paint);
      }
    }
  }

  /// 指定された位置が波紋の範囲内かどうか（円同士の距離判定）
  @override
  bool containsPoint(Vector2 point) {
    if (isExpired) return false;
    final distance = position.distanceTo(point);
    return distance <= currentRadius;
  }

  /// 現在の透明度（0.0〜1.0）を返す（敵のフェードアウト演出に使用）
  double get currentOpacity {
    if (isExpired) return 0.0;
    return (1.0 - (elapsedTime / duration)).clamp(0.0, 1.0);
  }
}
