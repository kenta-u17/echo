import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'dart:math';
import '../../echo_game.dart';
import 'package:flame/flame.dart';
import 'enemy_type.dart';

/// 敵の行動状態（AIステート）
enum EnemyState {
  idle,        // 待機（音を待っている）
  investigate, // 調査（最後に聞いた位置へ移動中）
  search,      // 探索（到達後、周囲を探索）
  chase,       // 追跡（プレイヤーが近くにいる）
}

/// 敵コンポーネント
/// Echoの音を頼りに獲物を追う生物
///
/// 世界観：
/// - 暗闇に完全適応した捕食生物
/// - 視覚はほぼ存在しない
/// - 音・振動（Echo）を頼りに獲物を追う
/// - プレイヤーを直接追わない、Echoの位置を追う
///
/// ホラー演出意図：
/// - 常に存在し常に移動している（見えないだけ）
/// - 表示/非表示はrender()側で制御（規約）
/// - Echoを使うほど危険になる（音に導かれる）
class EnemyComponent extends PositionComponent with HasGameReference<EchoGame> {
  static const double radius = 40.0;
  static const double detectionRadius = 150.0; // プレイヤー検知範囲

  // ─── ステージ別速度パラメータ ───
  // ステージ1（基本）
  static const double _s1BaseSpeed        = 70.0;
  static const double _s1InvestigateSpeed = 60.0;
  static const double _s1ChaseSpeed       = 90.0;

  // ステージ2（高速・凶悪）
  // ホラー演出意図：ステージが進むほど敵が進化していることを体感させる
  static const double _s2BaseSpeed        = 110.0;
  static const double _s2InvestigateSpeed = 95.0;
  static const double _s2ChaseSpeed       = 140.0;

  // 実行時の速度（ステージに応じて初期化）
  late double baseSpeed;
  late double investigateSpeed;
  late double chaseSpeed;

  // AI状態
  EnemyState state = EnemyState.idle;
  Vector2? lastHeardEchoPosition; // 最後に感知したEchoの中心座標
  double aggroLevel = 0.0; // 興奮度（0.0 - 1.0）
  double timeSinceLastEcho = 0.0; // 最後のEcho発生からの経過時間
  bool hasReachedLastEcho = false; // 最後のEcho位置に到達したか

  // エンドレスモード専用：性格タイプ
  EnemyType personalityType;

  // エンドレスモード専用：難易度レベル（外部から参照）
  int get difficultyLevel => (game as dynamic).difficultyLevel ?? 0;

  // Search状態用
  Vector2? searchTarget; // 探索中の移動先
  double searchTime = 0.0; // 探索時間
  static const double searchDuration = 5.0; // 探索の継続時間（秒）
  static const double searchRadius = 100.0; // 探索範囲の半径

  // ─── ステージ2専用：巡回AI ───
  // ホラー演出意図：音がなくてもマップを徘徊し、鍵エリアを脅かす
  List<Vector2> _patrolPoints = [];
  int _patrolIndex = 0;
  double _patrolWaitTime = 0.0;
  static const double _patrolWaitDuration = 2.0; // 各ポイントで停止する秒数

  // ─── ステージ2専用：予測AI ───
  // プレイヤーの直前の位置を記憶し、移動方向を予測して先回りする
  Vector2? _playerPrevPosition;
  double _playerPredictionTimer = 0.0;
  static const double _predictionInterval = 1.5; // 秒ごとに予測更新

  // 敵の画像
  ui.Image? enemyImage;

  EnemyComponent({
    required Vector2 position,
    this.personalityType = EnemyType.straight, // デフォルトは追跡型
  }) : super(
    position: position,
    size: Vector2.all(radius * 2),
    anchor: Anchor.center,
  );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await _loadEnemyImage();
    _initStageParams();
  }

  /// ステージ番号に応じたパラメータを初期化
  void _initStageParams() {
    if (game.currentStage >= 2) {
      baseSpeed        = _s2BaseSpeed;
      investigateSpeed = _s2InvestigateSpeed;
      chaseSpeed       = _s2ChaseSpeed;
      // ステージ2：鍵エリアを巡回するパトロールポイントを設定
      // ホラー演出意図：プレイヤーが鍵を取りに行く場所を敵が徘徊する
      _patrolPoints = [
        Vector2(550,  350),   // 左ルート（KEY1付近）
        Vector2(1000, 300),   // 中央上
        Vector2(1450, 350),   // 右ルート（KEY2付近）
        Vector2(1400, 700),   // 右中段
        Vector2(1000, 1100),  // 下部中央（KEY3付近）
        Vector2(600,  700),   // 左中段
      ];
      _patrolIndex = 0;
      _playerPrevPosition = game.player.position.clone();
    } else {
      baseSpeed        = _s1BaseSpeed;
      investigateSpeed = _s1InvestigateSpeed;
      chaseSpeed       = _s1ChaseSpeed;
    }
  }

  /// 敵の画像をロード
  Future<void> _loadEnemyImage() async {
    enemyImage = await Flame.images.load('enemy.png');
  }

  /// 状態更新：AI行動
  /// Enemyは常に存在し、常に更新（規約）
  /// update()には描画ロジックを書かない（規約）
  @override
  void update(double dt) {
    super.update(dt);

    // ゲームオーバーでない場合のみ移動
    if (!game.isGameOver) {
      _updateAI(dt);
      _updateAggro(dt);
    }
  }

  /// AI行動の更新
  void _updateAI(double dt) {
    timeSinceLastEcho += dt;

    // プレイヤーとの距離をチェック
    final playerDistance = position.distanceTo(game.player.position);

    // 状態遷移（仕様書ver2準拠）
    if (playerDistance < detectionRadius) {
      // プレイヤーが近い場合は追跡モード
      state = EnemyState.chase;
      lastHeardEchoPosition = game.player.position.clone();
      hasReachedLastEcho = false;
    } else if (lastHeardEchoPosition != null && !hasReachedLastEcho) {
      // Echoの位置が記憶されており、まだ到達していない場合は調査モード
      state = EnemyState.investigate;
    } else if (hasReachedLastEcho && searchTime < searchDuration) {
      // Echo位置に到達後、周囲を探索
      state = EnemyState.search;
    } else {
      // 何も情報がない場合、または探索終了後は待機
      state = EnemyState.idle;
      hasReachedLastEcho = false;
      lastHeardEchoPosition = null;
    }

    // 状態に応じた行動
    switch (state) {
      case EnemyState.idle:
        // ステージ2以降：idle中もマップを巡回して鍵エリアを脅かす
        // ホラー演出意図：音がない瞬間も敵が動いている恐怖
        if (game.currentStage >= 2 && _patrolPoints.isNotEmpty) {
          _patrolKeyAreas(dt);
        }
        break;
      case EnemyState.investigate:
        _investigateLastEcho(dt);
        break;
      case EnemyState.search:
        _searchAround(dt);
        break;
      case EnemyState.chase:
        _chaseTarget(dt);
        break;
    }

    // ステージ2以降：プレイヤーの移動予測タイマー更新
    if (game.currentStage >= 2) {
      _updatePrediction(dt);
    }
  }

  /// Aggro（興奮度）の更新
  /// Echoを短時間に連続発生させると上昇
  void _updateAggro(double dt) {
    // 時間経過でAggroは自然減少
    aggroLevel = (aggroLevel - dt * 0.1).clamp(0.0, 1.0);
  }

  /// Echo発生を通知（EchoGameから呼ばれる）
  ///
  /// 仕様書ver2：
  /// - Echoは聞こえる（ユークリッド距離）
  /// - だが、どう行くかは通路を使う
  void onEchoDetected(Vector2 echoPosition) {
    // Aggro上昇（短時間に連続でEchoを使うと危険）
    // 前回のEchoから3秒以内の場合、興奮度が上昇
    if (timeSinceLastEcho < 3.0) {
      aggroLevel = (aggroLevel + 0.2).clamp(0.0, 1.0);
    }

    lastHeardEchoPosition = echoPosition.clone();
    timeSinceLastEcho = 0.0; // リセット
    hasReachedLastEcho = false; // 新しいEchoなので到達フラグをリセット
    searchTime = 0.0; // 探索時間をリセット
  }

  /// 最後に聞いたEchoの位置へ移動
  ///
  /// 仕様書ver2：
  /// - Echo消えても即停止しない
  /// - 最後の音源へ向かう（continueMoving）
  void _investigateLastEcho(double dt) {
    if (lastHeardEchoPosition == null) return;

    final direction = lastHeardEchoPosition! - position;
    final distance = direction.length;

    // 目的地に到達した場合
    if (distance < 50) {
      hasReachedLastEcho = true; // 到達フラグを立てる
      searchTime = 0.0; // 探索時間をリセット
      // lastHeardEchoPositionはクリアしない（探索の中心として使う）
      return;
    }

    // 興奮度に応じて速度が変化
    final speed = investigateSpeed * (1.0 + aggroLevel * 0.3);
    _moveToward(lastHeardEchoPosition!, speed, dt);
  }

  /// 周囲を探索（Search状態）
  ///
  /// 仕様書ver2：
  /// - 「さっきまで音があった場所」を調べる
  /// - 半径○m以内をランダム移動
  void _searchAround(double dt) {
    searchTime += dt;

    // 探索ターゲットが未設定、または到達した場合は新しいターゲットを設定
    if (searchTarget == null || position.distanceTo(searchTarget!) < 30) {
      _setNewSearchTarget();
    }

    if (searchTarget != null) {
      // 探索速度は調査速度より遅い
      final speed = investigateSpeed * 0.6;
      _moveToward(searchTarget!, speed, dt);
    }
  }

  /// 新しい探索ターゲットを設定
  /// 最後のEcho位置を中心に半径内でランダムに選ぶ
  void _setNewSearchTarget() {
    if (lastHeardEchoPosition == null) return;

    // ランダムな角度と距離
    final rng = Random();
    final angle = rng.nextDouble() * 2 * pi;
    final distance = rng.nextDouble() * searchRadius;

    final offset = Vector2(
      distance * cos(angle),
      distance * sin(angle),
    );

    searchTarget = lastHeardEchoPosition! + offset;

    // 壁と重なる場合は再試行（簡易実装）
    if (game.gameMap.isCollidingWithWalls(searchTarget!, radius)) {
      searchTarget = lastHeardEchoPosition; // とりあえず中心に戻る
    }
  }

  /// プレイヤーを追跡（近距離の場合）
  ///
  /// ステージ2：予測AIにより、プレイヤーの移動方向を先読みして追う
  void _chaseTarget(double dt) {
    Vector2 targetPosition = game.player.position;

    // ステージ2以降：移動予測で先回り
    if (game.currentStage >= 2 && _playerPrevPosition != null) {
      final velocity = game.player.position - _playerPrevPosition!;
      if (velocity.length > 5.0) {
        // プレイヤーの移動方向に2秒分先読みした位置を目標にする
        // ホラー演出意図：「逃げても追いつかれる」という絶望感
        final predicted = game.player.position + velocity.normalized() * 200;
        // マップ内に収める
        targetPosition = Vector2(
          predicted.x.clamp(50, 1950),
          predicted.y.clamp(50, 1950),
        );
      }
    }

    final speed = chaseSpeed * (1.0 + aggroLevel * 0.5);
    _moveToward(targetPosition, speed, dt);
  }

  /// 鍵エリアを巡回（ステージ2 idle時）
  ///
  /// 6つのパトロールポイント（鍵配置エリア付近）を順番に移動する
  /// 各ポイントで少し停止してから次へ進む
  void _patrolKeyAreas(double dt) {
    if (_patrolPoints.isEmpty) return;

    final target = _patrolPoints[_patrolIndex];
    final dist = position.distanceTo(target);

    if (dist < 60) {
      // ポイントに到達 → 待機
      _patrolWaitTime += dt;
      if (_patrolWaitTime >= _patrolWaitDuration) {
        // 次のポイントへ
        _patrolIndex = (_patrolIndex + 1) % _patrolPoints.length;
        _patrolWaitTime = 0.0;
      }
    } else {
      // パトロール速度 = baseSpeed × 0.7（ゆっくり徘徊）
      _moveToward(target, baseSpeed * 0.7, dt);
    }
  }

  /// プレイヤーの移動方向を定期的に記録（予測AI用）
  void _updatePrediction(double dt) {
    _playerPredictionTimer += dt;
    if (_playerPredictionTimer >= _predictionInterval) {
      _playerPrevPosition = game.player.position.clone();
      _playerPredictionTimer = 0.0;
    }
  }

  /// 指定位置に向かって移動
  void _moveToward(Vector2 targetPosition, double speed, double dt) {
    final direction = targetPosition - position;
    final distance = direction.length;

    if (distance > 0) {
      final movement = direction.normalized() * speed * dt;
      final newPosition = position + movement;

      // 壁との衝突判定
      if (!game.gameMap.isCollidingWithWalls(newPosition, radius)) {
        position = newPosition;
      } else {
        // 壁にぶつかった場合、スライド移動を試みる
        _trySlideMovement(movement, direction, dt);
      }
    }
  }

  /// 壁に沿ったスライド移動を試みる
  /// 世界観：怪物は縄張りを持ち、壁・通路を身体で記憶している
  void _trySlideMovement(Vector2 movement, Vector2 direction, double dt) {
    // X軸方向のみの移動を試す
    final xOnlyPosition = position + Vector2(movement.x, 0);
    if (!game.gameMap.isCollidingWithWalls(xOnlyPosition, radius)) {
      position = xOnlyPosition;
      return;
    }

    // Y軸方向のみの移動を試す
    final yOnlyPosition = position + Vector2(0, movement.y);
    if (!game.gameMap.isCollidingWithWalls(yOnlyPosition, radius)) {
      position = yOnlyPosition;
      return;
    }

    // X/Y両方ダメな場合、壁に沿って移動を試みる
    final perpendicular1 = Vector2(-direction.y, direction.x).normalized();
    final perpendicular2 = Vector2(direction.y, -direction.x).normalized();

    final altPosition1 = position + perpendicular1 * baseSpeed * dt;
    final altPosition2 = position + perpendicular2 * baseSpeed * dt;

    // 目標位置（Echoまたはプレイヤー）に近づく方を選択
    final targetPos = lastHeardEchoPosition ?? game.player.position;
    final dist1 = (altPosition1 - targetPos).length;
    final dist2 = (altPosition2 - targetPos).length;

    if (dist1 < dist2 && !game.gameMap.isCollidingWithWalls(altPosition1, radius)) {
      position = altPosition1;
    } else if (!game.gameMap.isCollidingWithWalls(altPosition2, radius)) {
      position = altPosition2;
    } else if (!game.gameMap.isCollidingWithWalls(altPosition1, radius)) {
      position = altPosition1;
    }
  }

  /// 描画処理：波紋の範囲内でのみ描画（規約）
  /// render()には状態変更を書かない（規約）
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (enemyImage == null) return;

    // 波紋の opacity に合わせてフェードイン/アウト（ぶつ切り消滅を防ぐ）
    // ホラー演出意図：波紋が薄れるとともに敵もゆっくり消えることで
    //   「見えていた何か」が闇に溶けていく不安感を演出する
    final opacity = game.getMaxRippleOpacity(position);
    if (opacity <= 0.0) return;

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
      ..color = Colors.white.withValues(alpha: opacity);
    canvas.drawImageRect(image, srcRect, dstRect, paint);
  }
}
