import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../echo_game.dart';

/// スコアオブジェクト（Dot）種別
enum DotType {
  normal,    // 通常：+10点
  narrow,    // 狭路：+30点
  dangerous, // 危険エリア：+50点
}

/// スコアオブジェクト（Dot）コンポーネント
///
/// 仕様：docs/workfile/1-6エンドレスモード敵AIモード仕様書.md
/// - マップの通路上に配置
/// - プレイヤーが取得するとスコア加算
/// - 全て回収するとクリア
class DotComponent extends PositionComponent with HasGameReference<EchoGame> {
  final DotType type;
  bool isCollected = false;

  static const double normalRadius = 4.0;
  static const double narrowRadius = 6.0;
  static const double dangerousRadius = 8.0;

  DotComponent({
    required Vector2 position,
    this.type = DotType.normal,
  }) : super(
    position: position,
    size: Vector2.all(_getRadius(type) * 2),
    anchor: Anchor.center,
  );

  static double _getRadius(DotType type) {
    switch (type) {
      case DotType.normal:
        return normalRadius;
      case DotType.narrow:
        return narrowRadius;
      case DotType.dangerous:
        return dangerousRadius;
    }
  }

  int get scoreValue {
    switch (type) {
      case DotType.normal:
        return 10;
      case DotType.narrow:
        return 30;
      case DotType.dangerous:
        return 50;
    }
  }

  Color get dotColor {
    switch (type) {
      case DotType.normal:
        return const Color(0xFFFFD700); // ゴールド
      case DotType.narrow:
        return const Color(0xFFFF8C00); // オレンジ
      case DotType.dangerous:
        return const Color(0xFFFF4500); // 赤オレンジ
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (isCollected) return; // 回収済みなら描画しない

    // 波紋内でのみ表示
    if (game.isInAnyRipple(position)) {
      final paint = Paint()
        ..color = dotColor
        ..style = PaintingStyle.fill;

      final radius = _getRadius(type);
      canvas.drawCircle(
        Offset(radius, radius),
        radius,
        paint,
      );

      // 光の効果（グロー）
      final glowPaint = Paint()
        ..color = dotColor.withValues(alpha: 0.3)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

      canvas.drawCircle(
        Offset(radius, radius),
        radius * 1.5,
        glowPaint,
      );
    }
  }

  /// プレイヤーとの衝突判定
  bool checkPlayerCollision(Vector2 playerPosition, double playerRadius) {
    if (isCollected) return false;

    final distance = position.distanceTo(playerPosition);
    final collisionRadius = _getRadius(type) + playerRadius;

    return distance < collisionRadius;
  }

  /// Dot回収
  void collect() {
    isCollected = true;
  }
}
