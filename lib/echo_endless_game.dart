import 'package:flutter/material.dart';
import 'echo_game.dart';
import 'components/player/player.dart';
import 'components/enemy/enemy.dart';
import 'components/enemy/enemy_type.dart';
import 'components/dot/dot_component.dart';
import 'components/map/game_map.dart';
import 'components/map/goal_component.dart';
import 'systems/audio_system.dart';
import 'systems/vibration_system.dart';
import 'package:flame/components.dart';
import 'constants/dev_config.dart';

/// Echoエンドレスモード
///
/// 仕様：
/// - 迷路型マップで逃げ続けるサバイバルモード
/// - 敵は時間経過で増加・速度UP
/// - スコアシステム（生存時間+Echo使用+敵接近ボーナス）
/// - ゴールなし、鍵なし、倒されるまで続く
///
/// 実装：EchoGameを継承して、コンポーネントの互換性を確保
class EchoEndlessGame extends EchoGame {
  /// 敵リスト（時間経過で増加）
  List<EnemyComponent> enemies = [];

  /// Dotリスト（回収対象）
  List<DotComponent> dots = [];
  int totalDots = 0;
  int collectedDots = 0;

  /// スコア
  /// - 生存1秒：+3点
  /// - Echo発生：+20点
  /// - 敵接近中生存：距離依存ボーナス（最大+2点/秒）
  int score = 0;
  double _scoreAccumulator = 0.0; // 秒間スコア蓄積用

  // ─── 難易度レベルシステム ───
  // 仕様：docs/workfile/1-6エンドレスモード敵AIモード仕様書.md
  // Lv0-1: ランダム巡回、Echo即反応
  // Lv2-3: プレイヤー方向選択UP、探索継続
  // Lv4-5: 通路出口狙い、進行方向予測、待ち伏せ
  // Lv6〜: Echoフェイク判断、擬似連携、逃げ道潰し
  int difficultyLevel = 0;

  // ─── 敵追加スケジュール ───
  // 仕様：
  // - 開始: A（追跡型）
  // - 60秒: A + E（循環型）
  // - 120秒: A + E + B（回り込み型）
  // - 180秒: A + E + B + C（待ち伏せ型）
  // - 240秒: A + E + B + C + D（巡回型）
  // - 300秒〜: 最大6体
  static const double _spawnTime2 = 60.0;   // 敵2体目追加（循環型）
  static const double _spawnTime3 = 120.0;  // 敵3体目追加（回り込み型）
  static const double _spawnTime4 = 180.0;  // 敵4体目追加（待ち伏せ型）
  static const double _spawnTime5 = 240.0;  // 敵5体目追加（巡回型）
  static const double _spawnTime6 = 300.0;  // 敵6体目追加
  bool _spawn2Triggered = false;
  bool _spawn3Triggered = false;
  bool _spawn4Triggered = false;
  bool _spawn5Triggered = false;
  bool _spawn6Triggered = false;

  EchoEndlessGame() : super(currentStage: 999); // エンドレスマップ用

  @override
  Future<void> onLoad() async {
    // 親クラスのonLoad()を呼び出すが、親クラスで作成された
    // プレイヤー・敵・ゴール・鍵は使用しないため、
    // 先に親クラスのonLoad()を実行してから独自の初期化を行う

    // システムの初期化のみ親クラスで実行
    await _initializeSystemsOnly();

    // エンドレスモード専用のコンポーネント初期化
    await _initializeEndlessComponents();
  }

  /// システムのみ初期化（オーディオ、バイブレーション、ワールド、カメラ）
  Future<void> _initializeSystemsOnly() async {
    // オーディオシステムの初期化
    audioSystem = AudioSystem();
    await audioSystem.preloadAudio();

    // バイブレーションシステムの初期化
    vibrationSystem = VibrationSystem();
    await vibrationSystem.initialize();

    // ワールドとカメラを作成
    world = World();
    cameraComponent = CameraComponent(world: world);
    cameraComponent.viewfinder.anchor = Anchor.center;

    await add(world);
    await add(cameraComponent);
  }

  /// エンドレスモード専用のコンポーネント初期化
  Future<void> _initializeEndlessComponents() async {
    // マップを作成（currentStage=999でエンドレスマップ）
    gameMap = GameMapComponent();
    await world.add(gameMap);

    // マップ生成完了を待つ
    await Future.delayed(const Duration(milliseconds: 100));

    // プレイヤー配置（マップジェネレータから自動取得）
    final playerSpawn = gameMap.getPlayerSpawnForEndless() ?? Vector2(448, 448);
    player = PlayerComponent(position: playerSpawn);
    world.add(player);

    // 敵1体目を配置（Type A：追跡型）
    final enemySpawns = gameMap.getEnemySpawnsForEndless(6); // 最大6体分取得
    if (enemySpawns.isNotEmpty) {
      final enemy1 = EnemyComponent(
        position: enemySpawns[0],
        personalityType: EnemyType.straight, // Type A：追跡型
      );
      enemies.add(enemy1);
      enemy = enemy1; // 互換性のため
      world.add(enemy1);
      debugPrint('🎮 敵1体目（追跡型）生成');
    } else {
      // フォールバック
      final enemy1 = EnemyComponent(
        position: Vector2(700, 700),
        personalityType: EnemyType.straight,
      );
      enemies.add(enemy1);
      enemy = enemy1;
      world.add(enemy1);
    }

    // Dotを配置
    final dotPositions = gameMap.getDotPositionsForEndless();
    for (final dotPos in dotPositions) {
      final dot = DotComponent(position: dotPos);
      dots.add(dot);
      world.add(dot);
    }
    totalDots = dots.length;
    collectedDots = 0;
    debugPrint('📍 Dot配置完了：$totalDots個');

    // ダミーのゴールを配置（エンドレスモードでは使用しないが、親クラスのcheckGoal()でエラーを防ぐため）
    goal = GoalComponent(
      position: Vector2(-10000, -10000), // マップ外に配置
    );
    world.add(goal);

    // カメラがプレイヤーを追従
    cameraComponent.follow(player);
  }

  /// ゲーム状態更新
  @override
  void update(double dt) {
    // 親クラスのupdate()を呼び出してコンポーネントツリーを更新
    // checkCollision()とcheckGoal()はオーバーライドして独自実装
    super.update(dt);

    if (!isGameOver) {
      _elapsedSeconds += dt;
      _updateScore(dt);
      _trackDistance();
      _updateDifficultyLevel();
      _checkEnemySpawns();
      _checkDotCollection();
      _checkGameClear();

      // 敵の音を最も近い敵の位置で更新
      if (enemies.isNotEmpty) {
        final nearestEnemy = _getNearestEnemy();
        audioSystem.updateEnemySound(player.position, nearestEnemy.position);
        vibrationSystem.updateVibration(dt, player.position, nearestEnemy.position);
      }
    }
  }

  /// 衝突判定をオーバーライド（エンドレスモードでは複数敵対応）
  @override
  void checkCollision() {
    // エンドレス専用の衝突判定を使用
    _checkCollisionEndless();
  }

  /// ゴール判定をオーバーライド（エンドレスモードではゴールなし）
  @override
  void checkGoal() {
    // エンドレスモードではゴールがないため何もしない
  }

  /// 移動距離トラッキング
  double _distanceTraveled = 0.0;
  Vector2? _prevPlayerPosition;

  void _trackDistance() {
    if (_prevPlayerPosition != null) {
      _distanceTraveled += player.position.distanceTo(_prevPlayerPosition!);
    }
    _prevPlayerPosition = player.position.clone();
  }

  /// 移動距離（メートル単位）
  @override
  double get distanceInMeters => _distanceTraveled * 0.05;

  double _elapsedSeconds = 0.0;

  /// 生存時間（Duration）
  @override
  Duration get survivedTime =>
      Duration(milliseconds: (_elapsedSeconds * 1000).round());

  /// スコア更新
  /// - 生存1秒：+3点
  /// - 敵接近中生存：距離依存ボーナス（最大+2点/秒）
  void _updateScore(double dt) {
    // 生存スコア：3点/秒
    _scoreAccumulator += 3.0 * dt;

    // 敵接近ボーナス：最も近い敵との距離に応じて加算
    if (enemies.isNotEmpty) {
      final nearestEnemy = _getNearestEnemy();
      final distance = player.position.distanceTo(nearestEnemy.position);

      // 距離150px以内でボーナス発生（近いほど高スコア）
      if (distance < 150) {
        // 距離0px：+2点/秒、距離150px：+0点/秒 の線形補間
        final bonus = ((150 - distance) / 150) * 2.0;
        _scoreAccumulator += bonus * dt;
      }
    }

    // 累積が1点を超えたらスコアに加算
    if (_scoreAccumulator >= 1.0) {
      final points = _scoreAccumulator.floor();
      score += points;
      _scoreAccumulator -= points;
    }
  }

  /// エンドレスモード専用の衝突判定
  void _checkCollisionEndless() {
    if (DevConfig.isGodMode) return;

    for (final enemy in enemies) {
      final distance = player.position.distanceTo(enemy.position);
      // 接触判定（プレイヤー半径15 + 敵半径40 = 55）
      if (distance < 55) {
        gameOver();
        return;
      }
    }
  }

  /// 難易度レベル更新（生存時間に応じて自動上昇）
  /// Lv0-1: 0-60秒
  /// Lv2-3: 60-180秒
  /// Lv4-5: 180-300秒
  /// Lv6〜: 300秒以上
  void _updateDifficultyLevel() {
    if (_elapsedSeconds < 60) {
      difficultyLevel = 0 + (_elapsedSeconds / 30).floor().clamp(0, 1);
    } else if (_elapsedSeconds < 180) {
      difficultyLevel = 2 + ((_elapsedSeconds - 60) / 60).floor().clamp(0, 1);
    } else if (_elapsedSeconds < 300) {
      difficultyLevel = 4 + ((_elapsedSeconds - 180) / 60).floor().clamp(0, 1);
    } else {
      difficultyLevel = 6 + ((_elapsedSeconds - 300) / 120).floor().clamp(0, 1);
    }
  }

  /// 敵追加スケジュール
  void _checkEnemySpawns() {
    final spawns = gameMap.getEnemySpawnsForEndless(6);

    // 60秒：Type E（循環型）追加
    if (!_spawn2Triggered && _elapsedSeconds >= _spawnTime2) {
      _spawn2Triggered = true;
      if (spawns.length >= 2) {
        _addEnemy(spawns[1], EnemyType.looper);
        debugPrint('⚠️ 60秒：敵2体目（循環型）追加');
      }
    }

    // 120秒：Type B（回り込み型）追加
    if (!_spawn3Triggered && _elapsedSeconds >= _spawnTime3) {
      _spawn3Triggered = true;
      if (spawns.length >= 3) {
        _addEnemy(spawns[2], EnemyType.flanker);
        debugPrint('⚠️ 120秒：敵3体目（回り込み型）追加');
      }
    }

    // 180秒：Type C（待ち伏せ型）追加
    if (!_spawn4Triggered && _elapsedSeconds >= _spawnTime4) {
      _spawn4Triggered = true;
      if (spawns.length >= 4) {
        _addEnemy(spawns[3], EnemyType.ambusher);
        debugPrint('⚠️ 180秒：敵4体目（待ち伏せ型）追加');
      }
    }

    // 240秒：Type D（巡回型）追加
    if (!_spawn5Triggered && _elapsedSeconds >= _spawnTime5) {
      _spawn5Triggered = true;
      if (spawns.length >= 5) {
        _addEnemy(spawns[4], EnemyType.sweeper);
        debugPrint('⚠️ 240秒：敵5体目（巡回型）追加');
      }
    }

    // 300秒：6体目追加（Type A or B）
    if (!_spawn6Triggered && _elapsedSeconds >= _spawnTime6) {
      _spawn6Triggered = true;
      if (spawns.length >= 6 && enemies.length < 6) {
        _addEnemy(spawns[5], EnemyType.straight);
        debugPrint('⚠️ 300秒：敵6体目（追跡型）追加');
      }
    }
  }

  /// 敵を追加
  void _addEnemy(Vector2 position, EnemyType type) {
    final enemy = EnemyComponent(
      position: position,
      personalityType: type,
    );
    enemies.add(enemy);
    world.add(enemy);
  }

  /// 最も近い敵を取得
  EnemyComponent _getNearestEnemy() {
    EnemyComponent? nearest;
    double minDistance = double.infinity;

    for (final enemy in enemies) {
      final distance = player.position.distanceTo(enemy.position);
      if (distance < minDistance) {
        minDistance = distance;
        nearest = enemy;
      }
    }

    return nearest ?? enemies.first;
  }

  /// プレイヤーの位置から波紋を発生（オーバーライド）
  /// Echo使用時にスコア+20点
  @override
  void createRippleFromPlayer() {
    // 親クラスのメソッドを呼び出し
    super.createRippleFromPlayer();

    // Echo使用スコア：+20点
    score += 20;

    // 全ての敵にEcho発生を通知
    // ホラー演出意図：Echoを使うほど敵が集まってくる
    final echoPosition = player.position.clone();
    for (final enemy in enemies) {
      enemy.onEchoDetected(echoPosition);
    }
  }

  /// Dot回収判定
  void _checkDotCollection() {
    for (final dot in dots) {
      if (!dot.isCollected &&
          dot.checkPlayerCollision(player.position, 15.0)) {
        dot.collect();
        collectedDots++;
        score += dot.scoreValue;
        debugPrint('📍 Dot回収：$collectedDots/$totalDots（+${dot.scoreValue}点）');
      }
    }
  }

  /// ゲームクリア判定（全Dot回収）
  void _checkGameClear() {
    if (collectedDots >= totalDots && totalDots > 0) {
      gameClear();
    }
  }

  /// ゲームクリア処理
  void gameClear() {
    isGameOver = true;
    audioSystem.stopEnemySound();
    vibrationSystem.cancel();
    debugPrint('🎉 ゲームクリア！全Dot回収完了');

    // TODO: クリア画面を表示
  }
}
