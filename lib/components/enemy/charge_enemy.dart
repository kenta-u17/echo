import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'dart:math';
import '../../echo_game.dart';
import 'package:flame/flame.dart';

/// 突進型敵の行動状態
enum ChargeEnemyState {
  preparing,  // 準備中（警告ライン表示、次の方向を決定）
  charging,   // 突進中（壁に当たるまで止まらない）
  stunned,    // スタン中（壁にぶつかった後の硬直）
}

/// 突進型敵コンポーネント
///
/// 世界観：
/// - 直線的な動きしかできない捕食生物
/// - 一度動き出すと壁に当たるまで止まれない
/// - 突進前に微かな予兆を見せる
///
/// ホラー演出意図：
/// - 予測可能だが避けるのが難しい恐怖
/// - 警告ラインにより「来るとわかっているのに逃げられない」緊張感
/// - 壁にぶつかる音と硬直により、一時的な安堵と次への恐怖
class ChargeEnemyComponent extends PositionComponent with HasGameReference<EchoGame> {
  static const double radius = 35.0;
  static const double chargeSpeed = 850.0;  // 超高速突進
  static const double prepareDuration = 2.0; // 準備時間（秒）
  static const double stunnedDuration = 1.0; // スタン時間（秒）

  ChargeEnemyState state = ChargeEnemyState.preparing;
  double stateTimer = 0.0;

  /// 突進方向（正規化されたベクトル）
  Vector2? chargeDirection;

  /// 警告ライン用の目標位置（壁に当たる予測位置）
  Vector2? warningLineEnd;

  /// 警告ラインの透明度（アニメーション用）
  double warningAlpha = 0.0;

  // 敵の画像（既存の enemy.png を再利用）
  ui.Image? enemyImage;

  ChargeEnemyComponent({
    required Vector2 position,
  }) : super(
    position: position,
    size: Vector2.all(radius * 2),
    anchor: Anchor.center,
  );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await _loadEnemyImage();
    _startPreparing();
  }

  /// 敵の画像をロード
  Future<void> _loadEnemyImage() async {
    enemyImage = await Flame.images.load('enemy.png');
  }

  /// 準備状態を開始
  void _startPreparing() {
    state = ChargeEnemyState.preparing;
    stateTimer = 0.0;

    // プレイヤーに向かって直進する方向を決定
    final toPlayer = game.player.position - position;
    if (toPlayer.length > 50) {
      // プレイヤーの方向に直接向かう
      chargeDirection = toPlayer.normalized();
    } else {
      // プレイヤーが近すぎる場合は完全ランダム
      final angle = Random().nextDouble() * 2 * pi;
      chargeDirection = Vector2(cos(angle), sin(angle)).normalized();
    }

    // 警告ラインの終点を計算（壁に当たるまでレイキャスト）
    _calculateWarningLine();
  }

  /// 警告ラインの終点を計算（壁との交点を探す）
  void _calculateWarningLine() {
    if (chargeDirection == null) return;

    // レイキャストで壁に当たる位置を探す
    Vector2 currentPos = position.clone();
    const double step = 20.0;
    const int maxSteps = 200; // 最大4000px

    for (int i = 0; i < maxSteps; i++) {
      currentPos += chargeDirection! * step;

      // 壁に当たったか、マップ外に出たかチェック
      if (game.gameMap.isCollidingWithWalls(currentPos, radius) ||
          currentPos.x < 0 || currentPos.x > 2000 ||
          currentPos.y < 0 || currentPos.y > 2000) {
        warningLineEnd = currentPos;
        return;
      }
    }

    // 壁に当たらなかった場合は最遠点
    warningLineEnd = currentPos;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (game.isGameOver) return;

    stateTimer += dt;

    switch (state) {
      case ChargeEnemyState.preparing:
        _updatePreparing(dt);
        break;
      case ChargeEnemyState.charging:
        _updateCharging(dt);
        break;
      case ChargeEnemyState.stunned:
        _updateStunned(dt);
        break;
    }
  }

  /// 準備状態の更新
  void _updatePreparing(double dt) {
    // 警告ラインの透明度をアニメーション（点滅効果）
    final progress = stateTimer / prepareDuration;
    warningAlpha = 0.3 + 0.4 * sin(stateTimer * 4); // 0.3-0.7の範囲で点滅

    if (stateTimer >= prepareDuration) {
      // 突進開始
      state = ChargeEnemyState.charging;
      stateTimer = 0.0;
      warningAlpha = 0.0;
    }
  }

  /// 突進状態の更新
  void _updateCharging(double dt) {
    if (chargeDirection == null) return;

    final movement = chargeDirection! * chargeSpeed * dt;
    final newPosition = position + movement;

    // 壁との衝突チェック（ステージ3は3000x3000マップ）
    final mapSize = game.currentStage == 3 ? 3000.0 : 2000.0;
    if (game.gameMap.isCollidingWithWalls(newPosition, radius) ||
        newPosition.x < 20 || newPosition.x > mapSize - 20 ||
        newPosition.y < 20 || newPosition.y > mapSize - 20) {
      // 壁にぶつかった → スタン状態へ
      state = ChargeEnemyState.stunned;
      stateTimer = 0.0;
      // ホラー演出意図：衝突音を追加可能（将来の拡張）
    } else {
      position = newPosition;
    }
  }

  /// スタン状態の更新
  void _updateStunned(double dt) {
    if (stateTimer >= stunnedDuration) {
      // 次の準備フェーズへ
      _startPreparing();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // 警告ラインの描画（preparing状態のみ）
    if (state == ChargeEnemyState.preparing && warningLineEnd != null && warningAlpha > 0) {
      _renderWarningLine(canvas);
    }

    // 敵本体の描画
    _renderEnemy(canvas);
  }

  /// 警告ラインの描画
  void _renderWarningLine(Canvas canvas) {
    if (warningLineEnd == null) return;

    // 警告ラインは常に表示（ホラー演出：予兆は見えるが敵本体は波紋内でのみ見える）
    final rippleOpacity = game.getMaxRippleOpacity(position);
    // 波紋内ならより明るく、波紋外でも薄く表示
    final baseAlpha = rippleOpacity > 0 ? 1.0 : 0.4;

    final paint = Paint()
      ..color = const Color(0xFFFF4444).withValues(alpha: warningAlpha * baseAlpha)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // 点線効果
    final dashPaint = Paint()
      ..color = const Color(0xFFFF4444).withValues(alpha: warningAlpha * baseAlpha * 0.6)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // メインライン
    canvas.drawLine(
      Offset(size.x / 2, size.y / 2),
      Offset(
        warningLineEnd!.x - position.x + size.x / 2,
        warningLineEnd!.y - position.y + size.y / 2,
      ),
      paint,
    );

    // 矢印（方向を示す）
    if (chargeDirection != null) {
      final arrowTip = warningLineEnd! - position + Vector2(size.x / 2, size.y / 2);
      final arrowSize = 15.0;
      final perpendicular = Vector2(-chargeDirection!.y, chargeDirection!.x) * arrowSize;

      final arrowPath = Path()
        ..moveTo(arrowTip.x, arrowTip.y)
        ..lineTo(arrowTip.x - chargeDirection!.x * arrowSize + perpendicular.x * 0.5,
                 arrowTip.y - chargeDirection!.y * arrowSize + perpendicular.y * 0.5)
        ..lineTo(arrowTip.x - chargeDirection!.x * arrowSize - perpendicular.x * 0.5,
                 arrowTip.y - chargeDirection!.y * arrowSize - perpendicular.y * 0.5)
        ..close();

      canvas.drawPath(arrowPath, paint);
    }
  }

  /// 敵本体の描画
  void _renderEnemy(Canvas canvas) {
    if (enemyImage == null) return;

    final opacity = game.getMaxRippleOpacity(position);
    if (opacity <= 0.0) return;

    // スタン中は点滅
    double alpha = opacity;
    if (state == ChargeEnemyState.stunned) {
      alpha *= 0.5 + 0.5 * sin(stateTimer * 10);
    }

    final image = enemyImage!;
    final srcRect = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final dstRect = Rect.fromCenter(
      center: Offset(size.x / 2, size.y / 2),
      width: size.x,
      height: size.y,
    );

    final paint = Paint()
      ..color = Colors.red.withValues(alpha: alpha); // 赤みを帯びた色で区別

    canvas.drawImageRect(image, srcRect, dstRect, paint);
  }
}
