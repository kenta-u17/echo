import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'components/player/player.dart';
import 'components/enemy/enemy.dart';
import 'components/enemy/charge_enemy.dart';
import 'components/ripple/ripple.dart';
import 'components/map/game_map.dart';
import 'components/map/wall_component.dart';
import 'components/map/goal_component.dart';
import 'components/map/key_component.dart';
import 'systems/audio_system.dart';
import 'systems/vibration_system.dart';
import 'constants/dev_config.dart';

/// Echoゲーム本体
/// 2Dホラー探索ゲーム - 暗闇の中を波紋で探索する
///
/// ゲーム状態はEchoGameが唯一の管理者（規約）
/// Componentは状態を書き換えない（規約）
class EchoGame extends FlameGame with HasCollisionDetection {
  late PlayerComponent player;
  late EnemyComponent enemy;
  late GameMapComponent gameMap;
  late GoalComponent goal;
  late AudioSystem audioSystem;
  late VibrationSystem vibrationSystem;

  /// ステージ3以降で使用する追加の敵リスト
  List<PositionComponent> additionalEnemies = [];

  @override
  late World world;
  late CameraComponent cameraComponent;

  List<RippleComponent> ripples = [];
  bool isGameOver = false;
  bool isStageClear = false;

  /// 現在のステージ番号（1〜）
  final int currentStage;

  // ─── ステージ統計 ───
  double _elapsedSeconds = 0.0;
  int echoesUsed = 0;           // 波紋使用回数
  int encounterCount = 0;       // 遭遇回数（敵が150px圏内に入るたびにカウント）
  bool _enemyWasNear = false;   // 遭遇カウント重複防止
  double distanceTraveled = 0.0; // 総移動距離（px）
  Vector2? _prevPlayerPosition;  // 前フレームのプレイヤー位置（移動距離計算用）

  // ─── 鍵システム（ステージ2以降） ───
  List<KeyComponent> keys = [];
  int keysCollected = 0;

  // ─── UI通知フラグ（ObjectiveOverlayがポーリングして使用） ───
  /// 全鍵収集が完了した瞬間に true になる（1度だけ）
  bool allKeysJustCollected = false;
  /// 鍵不足でゴールに触れた瞬間に true になる（繰り返し可）
  bool goalBlockedByKeys = false;

  /// 全鍵収集済みか（ゴール解放条件）
  bool get allKeysCollected =>
      currentStage < 2 || keysCollected >= _requiredKeys;

  /// 必要な鍵の数（ステージ2は3本）
  int get _requiredKeys => currentStage >= 2 ? 3 : 0;

  /// クリアタイム（Duration）
  Duration get clearTime =>
      Duration(milliseconds: (_elapsedSeconds * 1000).round());

  /// 生存時間（Duration）- ゲームオーバー用
  Duration get survivedTime =>
      Duration(milliseconds: (_elapsedSeconds * 1000).round());

  /// 移動距離（メートル単位、1px=0.05m として換算）
  double get distanceInMeters => distanceTraveled * 0.05;

  EchoGame({this.currentStage = 1});

  // 波紋の最大数制限（負荷対策）
  static const int maxRipples = 8; // 最大8個まで同時に存在可能

  @override
  Color backgroundColor() => Colors.black;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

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

    // マップを先に作成
    gameMap = GameMapComponent();
    world.add(gameMap);

    // プレイヤー配置（ステージによって開始位置を変える）
    player = PlayerComponent(
      position: _playerStartForStage(currentStage),
    );
    world.add(player);

    // 敵の配置（ステージによって開始位置を変える）
    enemy = EnemyComponent(
      position: _enemyStartForStage(currentStage),
    );
    world.add(enemy);

    // ステージ3：突進型の敵を追加
    if (currentStage == 3) {
      final chargeEnemy = ChargeEnemyComponent(
        position: Vector2(1500, 2100), // 下部エリアから突進
      );
      additionalEnemies.add(chargeEnemy);
      world.add(chargeEnemy);
    }

    // ゴール配置
    // ホラー演出意図：波紋を使わないと出口は見えない
    goal = GoalComponent(
      position: _goalPositionForStage(currentStage),
    );
    world.add(goal);

    // ステージ2以降：鍵を配置
    if (currentStage >= 2) {
      _placeKeys();
    }

    // カメラがプレイヤーを追従
    cameraComponent.follow(player);
  }

  /// プレイヤーのスタート位置（ステージ別）
  Vector2 _playerStartForStage(int stage) {
    switch (stage) {
      case 2:
        // ステージ2：上部中央からスタート
        return Vector2(1000, 100);
      case 3:
        // ステージ3：上部中央の直線通路からスタート
        return Vector2(1500, 150);
      default:
        return Vector2(600, 600);
    }
  }

  /// 敵のスタート位置（ステージ別）
  Vector2 _enemyStartForStage(int stage) {
    switch (stage) {
      case 2:
        // ステージ2：中段左側から徘徊開始
        // ホラー演出意図：スタート地点から離れた場所に配置し、
        // 最初は安全だが鍵を取りに行くほど接近される
        return Vector2(1000, 800);
      case 3:
        // ステージ3：中央通路から追跡開始（開けた場所）
        return Vector2(1500, 600);
      default:
        // ステージ1：右縦道（仕切り壁の通路）に配置
        return Vector2(1800, 900);
    }
  }

  /// ステージ番号に応じたゴール位置を返す
  Vector2 _goalPositionForStage(int stage) {
    switch (stage) {
      case 1:
        return Vector2(400, 1700); // 下部エリア中央左寄り
      case 2:
        // ステージ2：最終仕切り（y=1600）の中央開口部の奥
        return Vector2(1000, 1800);
      case 3:
        // ステージ3：最下部の中央通路の奥
        return Vector2(1500, 2750);
      default:
        return Vector2(400, 1700);
    }
  }

  /// ステージ2以降の鍵を3つ配置する
  ///
  /// ステージ2配置位置：
  ///   KEY1: 左ルートの奥（x=550, y=350）
  ///   KEY2: 右ルートの奥（x=1450, y=350）
  ///   KEY3: 下部エリア中央（x=1000, y=1100）
  ///
  /// ステージ3配置位置：
  ///   KEY1: 左エリア内（x=480, y=740）
  ///   KEY2: 右エリア内（x=1520, y=740）
  ///   KEY3: 中段下部中央（x=990, y=1120）
  ///
  /// ホラー演出意図：
  ///   - 3つの鍵がマップ全体に散らばるため広範囲の探索が必要
  ///   - 探索 = 波紋使用 = 敵への通知、という連鎖
  void _placeKeys() {
    List<Vector2> keyPositions;

    if (currentStage == 3) {
      // ステージ3：左右のエリアと中段に配置
      keyPositions = [
        Vector2(720,  1110),  // KEY1: 左エリア内
        Vector2(2280, 1110),  // KEY2: 右エリア内
        Vector2(1500, 1680),  // KEY3: 中段下部中央
      ];
    } else {
      // ステージ2（デフォルト）
      keyPositions = [
        Vector2(550,  350),   // KEY1: 左ルート奥
        Vector2(1450, 350),   // KEY2: 右ルート奥
        Vector2(1000, 1100),  // KEY3: 下部中央
      ];
    }

    for (int i = 0; i < keyPositions.length; i++) {
      final key = KeyComponent(
        position: keyPositions[i],
        keyId: i + 1,
      );
      keys.add(key);
      world.add(key);
    }
  }

  /// 鍵の収集処理（KeyComponentから呼び出される）
  ///
  /// 規約：ゲーム状態の変更はEchoGameが唯一の管理者
  void collectKey(int keyId) {
    // 対象の鍵コンポーネントを探す
    final key = keys.where((k) => k.keyId == keyId && !k.isCollected).toList();
    if (key.isEmpty) return;

    key.first.isCollected = true;
    keysCollected++;

    // 全収集完了時に通知フラグをセット（UI側がポーリングして検知）
    if (allKeysCollected) {
      allKeysJustCollected = true;
    }
  }

  /// ゲーム状態更新
  /// update()には描画ロジックを書かない（規約）
  @override
  void update(double dt) {
    super.update(dt);

    // ゲームオーバー・クリアチェック
    if (!isGameOver && !isStageClear) {
      _elapsedSeconds += dt;
      _trackEncounters();
      _trackDistance();
      checkCollision();
      checkGoal();
      audioSystem.updateEnemySound(player.position, enemy.position);
      vibrationSystem.updateVibration(dt, player.position, enemy.position);
    }

    // 消えた波紋を削除
    ripples.removeWhere((ripple) => ripple.isExpired);
  }

  /// 遭遇カウント：敵が150px圏内に入ったらインクリメント（デバウンス付き）
  void _trackEncounters() {
    final distance = player.position.distanceTo(enemy.position);
    final isNear = distance < 150;
    if (isNear && !_enemyWasNear) {
      encounterCount++;
    }
    _enemyWasNear = isNear;
  }

  /// 移動距離トラッキング：毎フレームのプレイヤー移動量を累積
  void _trackDistance() {
    if (_prevPlayerPosition != null) {
      distanceTraveled += player.position.distanceTo(_prevPlayerPosition!);
    }
    _prevPlayerPosition = player.position.clone();
  }

  /// 衝突判定：プレイヤーと敵の接触チェック
  /// 円同士の距離判定を使用（規約）
  /// 開発者モードの無敵フラグが有効な場合はスキップ
  void checkCollision() {
    if (DevConfig.isGodMode) return;

    // メインの敵との衝突判定
    final distance = player.position.distanceTo(enemy.position);
    // 接触判定（プレイヤーと敵の半径の合計：15 + 40 = 55）
    if (distance < 55) {
      gameOver();
      return;
    }

    // 追加の敵との衝突判定
    for (final additionalEnemy in additionalEnemies) {
      final dist = player.position.distanceTo(additionalEnemy.position);
      // ChargeEnemyの半径は35、プレイヤーは15なので合計50
      if (dist < 50) {
        gameOver();
        return;
      }
    }
  }

  /// ゴール判定：プレイヤーがゴールエリアに触れているか
  /// ステージ2以降：全鍵収集済みの場合のみクリア可能
  void checkGoal() {
    if (!goal.containsPlayer(player.position)) return;

    // 鍵が全部揃っていない場合はゴール不可
    // ホラー演出意図：「足りない…まだ戻らないといけない」という絶望
    if (!allKeysCollected) {
      goalBlockedByKeys = true; // UI側へ通知
      return;
    }

    stageClear();
  }

  /// ステージクリア処理
  void stageClear() {
    isStageClear = true;
    pauseEngine();
    overlays.add('StageClear');
  }

  /// ゲームオーバー処理
  Future<void> gameOver() async {
    isGameOver = true;
    pauseEngine();
    // 音を確実に停止
    await audioSystem.stopEnemySound();
    overlays.add('GameOver');
  }

  @override
  void onRemove() async {
    // ゲームが終了する時に音とバイブレーションを停止
    await audioSystem.dispose();
    await vibrationSystem.dispose();
    super.onRemove();
  }

  /// 波紋を生成
  /// systems/ではなくゲーム本体で管理（Componentは画面に存在するもの）
  void createRipple(Vector2 position) {
    final ripple = RippleComponent(position: position);
    ripples.add(ripple);
    world.add(ripple);
  }

  /// プレイヤーの位置から波紋を発生
  /// 最大数を超えた場合、古い波紋を削除（負荷対策）
  ///
  /// 世界観：
  /// - Echoは光ではなく音・振動の可視化
  /// - 安全確認のために使うが、怪物に位置を教える行為でもある
  void createRippleFromPlayer() {
    // 波紋の数が上限に達している場合、最も古い波紋を削除
    if (ripples.length >= maxRipples) {
      final oldestRipple = ripples.first;
      oldestRipple.removeFromParent();
      ripples.removeAt(0);
    }

    final echoPosition = player.position.clone();
    createRipple(echoPosition);
    echoesUsed++; // 波紋使用回数カウント

    // 波紋発生時に手の音を再生
    audioSystem.playRippleSound();

    // 敵にEcho発生を通知（怪物は音を頼りに獲物を追う）
    enemy.onEchoDetected(echoPosition);

    // 追加の敵がEnemyComponentの場合も通知
    for (final additionalEnemy in additionalEnemies) {
      if (additionalEnemy is EnemyComponent) {
        additionalEnemy.onEchoDetected(echoPosition);
      }
      // ChargeEnemyは音に反応しないため通知不要
    }
  }

  /// 波紋が有効かどうかチェック（敵の表示判定に使用）
  /// グローバルフラグ isRippleActive を持つ（規約）
  bool isInAnyRipple(Vector2 position) {
    for (final ripple in ripples) {
      if (ripple.containsPoint(position)) {
        return true;
      }
    }
    return false;
  }

  /// 指定位置を含む波紋の中で最大の opacity を返す（敵のフェードアウト演出用）
  /// 複数波紋が重なる場合は最も明るい値を採用する
  double getMaxRippleOpacity(Vector2 position) {
    double maxOpacity = 0.0;
    for (final ripple in ripples) {
      if (ripple.containsPoint(position)) {
        final opacity = ripple.currentOpacity;
        if (opacity > maxOpacity) maxOpacity = opacity;
      }
    }
    return maxOpacity;
  }

  /// 壁が波紋の範囲内にあるかチェック
  /// 反響処理：壁情報はMapDataから取得、Ripple側がMapを参照する（逆参照禁止）
  bool isWallInAnyRipple(WallComponent wall) {
    for (final ripple in ripples) {
      // 壁の四隅のいずれかが波紋内にあればtrue
      final corners = [
        wall.position,
        wall.position + Vector2(wall.size.x, 0),
        wall.position + Vector2(0, wall.size.y),
        wall.position + wall.size,
      ];

      for (final corner in corners) {
        if (ripple.containsPoint(corner)) {
          return true;
        }
      }

      // 波紋の中心が壁の内部にあるかもチェック
      if (wall.containsPoint(ripple.position)) {
        return true;
      }
    }
    return false;
  }

  /// 音を停止する（外部から呼び出し用）
  Future<void> stopEnemySound() async {
    await audioSystem.stopEnemySound();
  }
}
