import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../constants/echo_colors.dart';

/// ホーム画面用波紋コンポーネント
/// タップ位置から拡大し、2秒で消える
///
/// ホラー演出意図：
/// - タップするたびに「何かに触れた」感覚を与える
/// - 暗闇の中で自分の存在を知らせることの恐ろしさを暗示
class HomeRippleComponent extends PositionComponent {
  final double maxRadius;
  final double borderWidth;
  static const double duration = 2.0;

  double _elapsed = 0.0;
  double _currentRadius = 0.0;

  // render()内でPaint生成しない（パフォーマンス規約）
  final Paint _paint = Paint()..style = PaintingStyle.stroke;

  HomeRippleComponent({
    required Vector2 position,
    this.maxRadius = 150.0,
    this.borderWidth = 2.0,
  }) : super(position: position, anchor: Anchor.center);

  /// 状態更新：波紋の拡大と寿命管理
  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;

    if (_elapsed >= duration) {
      removeFromParent();
      return;
    }

    // easeOut カーブで拡大（初速は速く、末尾は緩やかに）
    final progress = _elapsed / duration;
    final eased = 1.0 - (1.0 - progress) * (1.0 - progress);
    _currentRadius = maxRadius * eased;
  }

  /// 描画処理：透明度付きシアンのリング
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_currentRadius <= 0) return;

    final opacity = (1.0 - (_elapsed / duration)).clamp(0.0, 1.0);
    _paint.color = EchoColors.ripple.withValues(alpha: opacity * 0.8);
    _paint.strokeWidth = borderWidth;
    canvas.drawCircle(Offset.zero, _currentRadius, _paint);
  }
}
