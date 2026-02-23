import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../echo_game.dart';

/// プレイヤーコンポーネント
/// プレイヤーは白い点として表示され、ユーザーの操作で移動する
class PlayerComponent extends PositionComponent with HasGameReference<EchoGame> {
  static const double radius = 15.0;
  static const double moveSpeed = 200.0;

  Vector2? targetPosition;
  Vector2 velocity = Vector2.zero(); // ジョイスティック用の速度ベクトル

  // render()内でPaint()を生成しない（パフォーマンス規約）
  final Paint _paint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill;

  PlayerComponent({required Vector2 position}) : super(
    position: position,
    size: Vector2.all(radius * 2),
    anchor: Anchor.center,
  );

  /// 状態更新：ターゲット位置への移動処理 or 速度ベースの移動
  /// update()には描画ロジックを書かない（規約）
  @override
  void update(double dt) {
    super.update(dt);

    // 速度ベースの移動（ジョイスティック使用時）
    if (velocity.length > 0) {
      _updateVelocityMovement(dt);
    }
    // ターゲット位置への移動（タップ移動時）
    else if (targetPosition != null) {
      _updateMovement(dt);
    }
  }

  /// 移動処理の内部実装
  void _updateMovement(double dt) {
    final direction = targetPosition! - position;
    final distance = direction.length;

    if (distance > 5) {
      final movement = direction.normalized() * moveSpeed * dt;
      final newPosition = position + movement;

      // 壁との衝突判定（GameMap経由、Component間の直接参照は禁止）
      if (!game.gameMap.isCollidingWithWalls(newPosition, radius)) {
        if (movement.length < distance) {
          position = newPosition;
        } else {
          // ターゲット位置が壁でなければ移動
          if (!game.gameMap.isCollidingWithWalls(targetPosition!, radius)) {
            position = targetPosition!.clone();
          }
          targetPosition = null;
        }
      } else {
        // 壁にぶつかったので移動をキャンセル
        targetPosition = null;
      }
    } else {
      targetPosition = null;
    }
  }

  /// 描画処理：白い円を描画
  /// render()には状態変更を書かない（規約）
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    canvas.drawCircle(
      Offset(size.x / 2, size.y / 2),
      radius,
      _paint,
    );
  }

  /// 速度ベースの移動処理（ジョイスティック用）
  void _updateVelocityMovement(double dt) {
    final movement = velocity * moveSpeed * dt;
    final newPosition = position + movement;

    // 壁との衝突判定
    if (!game.gameMap.isCollidingWithWalls(newPosition, radius)) {
      position = newPosition;
    } else {
      // 壁にぶつかった場合、スライド移動を試みる
      // X軸方向のみの移動を試す
      final xOnlyPosition = position + Vector2(movement.x, 0);
      if (!game.gameMap.isCollidingWithWalls(xOnlyPosition, radius)) {
        position = xOnlyPosition;
      } else {
        // Y軸方向のみの移動を試す
        final yOnlyPosition = position + Vector2(0, movement.y);
        if (!game.gameMap.isCollidingWithWalls(yOnlyPosition, radius)) {
          position = yOnlyPosition;
        }
      }
    }
  }

  /// 移動先を設定（タップ移動用）
  /// 外部から直接positionを書き換えない（規約）
  void moveTo(Vector2 newPosition) {
    targetPosition = newPosition.clone();
    velocity = Vector2.zero(); // タップ移動時は速度をリセット
  }

  /// 速度を設定（ジョイスティック移動用）
  /// direction: 正規化された方向ベクトル（-1.0 〜 1.0）
  void setVelocity(Vector2 direction) {
    velocity = direction;
    targetPosition = null; // ジョイスティック移動時はターゲットをリセット
  }

  /// 移動を停止
  void stop() {
    velocity = Vector2.zero();
    targetPosition = null;
  }
}
