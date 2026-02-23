import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// 壁コンポーネント
/// マップ上の障害物として機能し、波紋内でのみ可視化される
class WallComponent extends RectangleComponent {
  // フェードアウト用のプロパティ
  double visibilityAlpha = 0.0; // 0.0 = 完全に透明, 1.0 = 完全に表示
  static const double fadeSpeed = 3.5; // フェードの速度（速く）

  WallComponent({
    required Vector2 position,
    required Vector2 size,
  }) : super(
    position: position,
    size: size,
    anchor: Anchor.topLeft,
  );

  @override
  void render(Canvas canvas) {
    // 壁は波紋の範囲内でのみ描画される（GameMapで管理）
  }

  /// 壁との衝突判定（円同士の距離判定を使用）
  bool intersectsWithPoint(Vector2 point, double radius) {
    // 点が壁の矩形内にあるかチェック（余裕を持たせる）
    return point.x + radius > position.x &&
        point.x - radius < position.x + size.x &&
        point.y + radius > position.y &&
        point.y - radius < position.y + size.y;
  }

  /// 線分との交差判定（移動時のチェック用）
  bool intersectsWithLine(Vector2 start, Vector2 end, double radius) {
    // 簡易的な実装：移動後の位置が壁と重なるかチェック
    return intersectsWithPoint(end, radius);
  }
}
