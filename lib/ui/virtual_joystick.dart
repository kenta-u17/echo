import 'package:flutter/material.dart';
import 'dart:math' as math;

/// 仮想ジョイスティック（ぷにコン風）
/// タッチした位置に表示され、ドラッグで方向を指定
class VirtualJoystick extends StatelessWidget {
  final Offset center; // パッドの中心位置
  final Offset? dragPosition; // 現在のドラッグ位置
  final double outerRadius; // 外側の円の半径
  final double innerRadius; // 内側の円の半径

  const VirtualJoystick({
    super.key,
    required this.center,
    this.dragPosition,
    this.outerRadius = 80.0,
    this.innerRadius = 30.0,
  });

  @override
  Widget build(BuildContext context) {
    // ドラッグ位置を中心からの相対位置として計算
    Offset stickPosition = center;
    if (dragPosition != null) {
      final dx = dragPosition!.dx - center.dx;
      final dy = dragPosition!.dy - center.dy;
      final distance = math.sqrt(dx * dx + dy * dy);

      // 外側の円の範囲内に制限
      if (distance > outerRadius) {
        final angle = math.atan2(dy, dx);
        stickPosition = Offset(
          center.dx + math.cos(angle) * outerRadius,
          center.dy + math.sin(angle) * outerRadius,
        );
      } else {
        stickPosition = dragPosition!;
      }
    }

    return Stack(
      children: [
        // 外側の円（パッドの範囲）
        Positioned(
          left: center.dx - outerRadius,
          top: center.dy - outerRadius,
          child: Container(
            width: outerRadius * 2,
            height: outerRadius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.1),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
          ),
        ),
        // 内側の円（スティック）
        Positioned(
          left: stickPosition.dx - innerRadius,
          top: stickPosition.dy - innerRadius,
          child: Container(
            width: innerRadius * 2,
            height: innerRadius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.5),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.7),
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 現在のジョイスティックの方向を正規化されたベクトルとして取得
  /// 戻り値: (x, y) の方向ベクトル（長さは0〜1）
  static Offset? getDirection(Offset center, Offset? dragPosition, double outerRadius) {
    if (dragPosition == null) return null;

    final dx = dragPosition.dx - center.dx;
    final dy = dragPosition.dy - center.dy;
    final distance = math.sqrt(dx * dx + dy * dy);

    if (distance < 5) return null; // デッドゾーン

    // 正規化（距離を0〜1に）
    final normalizedDistance = math.min(distance / outerRadius, 1.0);
    final angle = math.atan2(dy, dx);

    return Offset(
      math.cos(angle) * normalizedDistance,
      math.sin(angle) * normalizedDistance,
    );
  }
}
