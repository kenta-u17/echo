import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../echo_game.dart';

/// ゴールコンポーネント
/// 波紋で照らされた時だけ、かすかな光として姿を現す
///
/// ホラー演出意図：
/// - 暗闇の中で目的地も「見えない」ことで緊張感を維持
/// - 波紋を使って初めて出口を発見できる
/// - 脈動する光が「そこに何かある」という不安を演出する
class GoalComponent extends PositionComponent with HasGameReference<EchoGame> {
  static const double radius = 80.0;

  /// 脈動アニメーション用タイマー
  double _pulseTime = 0.0;

  /// 可視性（波紋によるフェードイン/アウト）
  double visibilityAlpha = 0.0;
  static const double fadeSpeed = 1.2;

  // render()内でPaint()を生成しない（パフォーマンス規約）
  final Paint _glowPaint = Paint()..style = PaintingStyle.fill;
  final Paint _ringPaint = Paint()..style = PaintingStyle.stroke;

  GoalComponent({required Vector2 position})
      : super(
          position: position,
          anchor: Anchor.center,
          size: Vector2.all(radius * 2),
        );

  /// 状態更新：脈動アニメーションと可視性の更新
  /// update()には描画ロジックを書かない（規約）
  @override
  void update(double dt) {
    super.update(dt);

    _pulseTime += dt;

    // 波紋がゴール位置を照らしているか判定してフェードイン/アウト
    if (game.isInAnyRipple(position)) {
      visibilityAlpha = (visibilityAlpha + fadeSpeed * dt).clamp(0.0, 1.0);
    } else {
      visibilityAlpha = (visibilityAlpha - fadeSpeed * dt).clamp(0.0, 1.0);
    }
  }

  /// 描画処理：脈動する淡い光の円
  /// render()には状態変更を書かない（規約）
  /// 注意：anchor=center のため render() での原点はバウンディングボックス左上。
  ///       中心に描くには Offset(size.x/2, size.y/2) を使う。
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (visibilityAlpha <= 0.0) return;

    // anchor=center のため描画原点はバウンディングボックス左上
    // 中心座標を明示的に計算する
    final center = Offset(size.x / 2, size.y / 2);

    // 脈動効果（sin波で半径を微妙に揺らす）
    final pulse = sin(_pulseTime * 2.5) * 0.12 + 0.88; // 0.76〜1.0
    final currentRadius = radius * pulse;

    // 中心の淡いグロー（出口の存在をほのかに示す）
    _glowPaint.color = Colors.greenAccent.withValues(
      alpha: visibilityAlpha * 0.18,
    );
    canvas.drawCircle(center, currentRadius, _glowPaint);

    // 外側リング（波紋のように広がる輪）
    for (int i = 0; i < 2; i++) {
      final ringRadius = currentRadius * (0.6 + i * 0.4);
      _ringPaint.color = Colors.greenAccent.withValues(
        alpha: visibilityAlpha * (0.5 - i * 0.15),
      );
      _ringPaint.strokeWidth = 1.5;
      canvas.drawCircle(center, ringRadius, _ringPaint);
    }
  }

  /// プレイヤーがゴールに触れているか判定
  /// プレイヤー半径（15px）も加味して判定する
  bool containsPlayer(Vector2 playerPosition) {
    const playerRadius = 15.0;
    return position.distanceTo(playerPosition) <= radius + playerRadius;
  }
}
