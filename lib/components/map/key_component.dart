import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:math';
import '../../echo_game.dart';

/// 鍵アイテムコンポーネント
///
/// ステージ2で3つ配置される収集アイテム。
/// 波紋の範囲内でのみ黄色く光って姿を現す。
/// プレイヤーが近づくと自動で収集される。
///
/// ホラー演出意図：
/// - 暗闇の中に隠された「希望の光」だが、探しに行くほど敵に見つかりやすくなる
/// - 鍵を集めずにゴールには辿り着けない＝探索を強制する緊張感
class KeyComponent extends PositionComponent with HasGameReference<EchoGame> {
  static const double radius = 18.0;
  static const double collectRadius = 40.0; // 収集判定範囲
  static const double fadeSpeed = 2.5;

  final int keyId; // 鍵のID（1〜3）
  bool isCollected = false;
  double visibilityAlpha = 0.0;

  // 脈動アニメーション（収集前のみ）
  double _pulseTime = 0.0;

  // render()内でPaint生成しない（パフォーマンス規約）
  final Paint _glowPaint = Paint()..style = PaintingStyle.fill;
  final Paint _ringPaint = Paint()..style = PaintingStyle.stroke;
  final Paint _symbolPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5
    ..strokeCap = StrokeCap.round;

  KeyComponent({
    required Vector2 position,
    required this.keyId,
  }) : super(
          position: position,
          size: Vector2.all(radius * 2),
          anchor: Anchor.center,
        );

  /// 状態更新：可視性と脈動アニメーション
  /// update()には描画ロジックを書かない（規約）
  @override
  void update(double dt) {
    super.update(dt);

    if (isCollected) return;

    _pulseTime += dt;

    // 波紋内にあるかチェック
    final isInRipple = game.isInAnyRipple(position);

    if (isInRipple) {
      visibilityAlpha = (visibilityAlpha + fadeSpeed * dt).clamp(0.0, 1.0);
    } else {
      visibilityAlpha = (visibilityAlpha - fadeSpeed * dt).clamp(0.0, 1.0);
    }

    // プレイヤーとの距離チェック → 収集判定
    final dist = position.distanceTo(game.player.position);
    if (dist < collectRadius) {
      game.collectKey(keyId);
    }
  }

  /// 描画処理：波紋範囲内でのみ表示（規約）
  /// render()には状態変更を書かない（規約）
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (isCollected || visibilityAlpha <= 0.0) return;

    final center = Offset(size.x / 2, size.y / 2);

    // 脈動：0.8秒周期
    final pulse = 0.6 + 0.4 * sin(_pulseTime * pi * 2 / 0.8);
    final effectiveAlpha = visibilityAlpha * pulse;

    // 外側グロー（黄色）
    _glowPaint.color = const Color(0xFFFFD700)
        .withValues(alpha: 0.15 * effectiveAlpha);
    canvas.drawCircle(center, radius * 2.2, _glowPaint);

    // 内側グロー
    _glowPaint.color = const Color(0xFFFFD700)
        .withValues(alpha: 0.25 * effectiveAlpha);
    canvas.drawCircle(center, radius * 1.4, _glowPaint);

    // 外リング
    _ringPaint
      ..color = const Color(0xFFFFD700).withValues(alpha: 0.8 * effectiveAlpha)
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, _ringPaint);

    // 鍵シンボル（シンプルな十字 + 丸）
    _symbolPaint.color = const Color(0xFFFFD700)
        .withValues(alpha: 0.9 * effectiveAlpha);

    // 丸部分（上半分）
    final keyCircleRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy - 4),
      width: 8,
      height: 8,
    );
    canvas.drawOval(keyCircleRect, _symbolPaint);

    // 縦棒
    canvas.drawLine(
      Offset(center.dx, center.dy + 0),
      Offset(center.dx, center.dy + 8),
      _symbolPaint,
    );

    // 横棒（歯の部分）
    canvas.drawLine(
      Offset(center.dx - 3, center.dy + 4),
      Offset(center.dx + 3, center.dy + 4),
      _symbolPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy + 7),
      Offset(center.dx + 3, center.dy + 7),
      _symbolPaint,
    );
  }
}
