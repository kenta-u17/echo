import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../echo_game.dart';
import '../../systems/map_generator.dart';
import 'wall_component.dart';

/// ゲームマップコンポーネント
/// 壁の配置と管理、衝突判定を担当
class GameMapComponent extends Component with HasGameReference<EchoGame> {
  List<WallComponent> walls = [];
  MapGenerator? _endlessMapGenerator; // エンドレスモード用

  // render()内でPaint()を生成しない（パフォーマンス規約）
  final Paint _wallPaint = Paint()
    ..color = Colors.grey.withValues(alpha: 0.8)
    ..style = PaintingStyle.fill;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    createMap();
  }

  /// マップの作成（ステージ番号に応じた構造を選択）
  void createMap() {
    walls.clear();

    switch (game.currentStage) {
      case 2:
        _createStage2Map();
        break;
      case 3:
        _createStage3Map();
        break;
      case 999: // エンドレスモード用の特別な値
        _createEndlessMap();
        break;
      default:
        _createStage1Map();
        break;
    }

    for (final wall in walls) {
      parent?.add(wall);
    }
  }

  /// ステージ1 マップ（迷路 + 仕切り壁による強制遭遇構造）
  ///
  ///   [スタート]  ←──── 上部迷路エリア ────→
  ///   ─────────────────────────────────────  ← 仕切り壁（y=1400）
  ///               通れない                    │ 右縦道のみ通過可
  ///                                      [敵] │ ← 必ず遭遇
  ///               ─────────────────────────  │
  ///   [ゴール] ←── 下部エリア（ゴール専用） ──┘
  ///
  /// ホラー演出意図：
  /// - どの道を選んでも右縦道を通らざるを得ない
  /// - 敵の気配を感知しながらも進むしかない恐怖
  void _createStage1Map() {
    // ─── 外壁（マップ境界、厚い壁でマップ外を隠す） ───
    walls.add(WallComponent(position: Vector2(-200, -200), size: Vector2(2400, 200)));  // 上
    walls.add(WallComponent(position: Vector2(-200, 2000), size: Vector2(2400, 200)));  // 下
    walls.add(WallComponent(position: Vector2(-200, -200), size: Vector2(200, 2400)));  // 左
    walls.add(WallComponent(position: Vector2(2000, -200), size: Vector2(200, 2400)));  // 右

    // ─── 内部の壁 ───
    // 縦壁
    walls.add(WallComponent(position: Vector2(400,  200), size: Vector2(20, 600)));
    walls.add(WallComponent(position: Vector2(800,  400), size: Vector2(20, 800)));
    walls.add(WallComponent(position: Vector2(1200, 100), size: Vector2(20, 900)));
    walls.add(WallComponent(position: Vector2(1600, 400), size: Vector2(20, 1000)));

    // 横壁
    walls.add(WallComponent(position: Vector2(200,  400), size: Vector2(600,  20)));
    walls.add(WallComponent(position: Vector2(600,  800), size: Vector2(800,  20)));
    walls.add(WallComponent(position: Vector2(300,  1200), size: Vector2(700, 20)));
    walls.add(WallComponent(position: Vector2(1000, 600),  size: Vector2(600, 20)));

    // ─── 仕切り壁（迂回防止・強制遭遇） ───
    walls.add(WallComponent(position: Vector2(20, 1400), size: Vector2(1580, 20)));
  }

  /// ステージ2 マップ（分岐多め・鍵3本必須）
  ///
  /// マップ構造（概略）:
  ///
  ///   [START: 1000,100]
  ///       │
  ///   ────┼──────────── 上部分岐ゾーン（y:100〜600）
  ///   左ルート    中央    右ルート
  ///   [KEY1]    ─────   [KEY2]
  ///    │         │        │
  ///   ──────────┼──────────── 中段（y:600〜1000）
  ///              │
  ///         [中央縦道]
  ///              │
  ///   ──────────┼──────────── 下部迷路（y:1000〜1600）
  ///   左迂回   [KEY3]    右迂回
  ///              │
  ///          [GOAL: 1000, 1800]
  ///
  /// ホラー演出意図：
  /// - 3つの鍵を集めるために広いマップを探索させる
  /// - 分岐を選ぶたびに敵がどこにいるか不明な緊張感
  /// - 鍵を集めに行く行為 = 波紋を使う行為 = 敵への通知
  void _createStage2Map() {
    // ─── 外壁（マップ境界、厚い壁でマップ外を隠す） ───
    walls.add(WallComponent(position: Vector2(-200, -200), size: Vector2(2400, 200)));  // 上
    walls.add(WallComponent(position: Vector2(-200, 2000), size: Vector2(2400, 200)));  // 下
    walls.add(WallComponent(position: Vector2(-200, -200), size: Vector2(200, 2400)));  // 左
    walls.add(WallComponent(position: Vector2(2000, -200), size: Vector2(200, 2400)));  // 右

    // ════════════════════════════════════════
    // 上部エリア（y:20〜600）── スタートと3分岐
    // ════════════════════════════════════════

    // スタート周辺の上壁（左右に道をふさぐ）
    walls.add(WallComponent(position: Vector2(20,   200), size: Vector2(380, 20)));  // 左上横壁
    walls.add(WallComponent(position: Vector2(1600, 200), size: Vector2(380, 20)));  // 右上横壁

    // 上部左ゾーンの縦仕切り（左ルートを形成）
    walls.add(WallComponent(position: Vector2(400,  20),  size: Vector2(20, 380)));  // 左縦壁①
    walls.add(WallComponent(position: Vector2(700,  200), size: Vector2(20, 400)));  // 左縦壁②

    // 左ルート内の横壁（行き止まり感）
    walls.add(WallComponent(position: Vector2(420,  400), size: Vector2(260, 20)));  // 左ルート横壁

    // 上部右ゾーンの縦仕切り（右ルートを形成）
    // y:100-300 に 200px の開口部を設け中央から右ポケットへ入れるようにする
    // 敵（半径40）が通れる最小幅80px を確保するため200px開口
    walls.add(WallComponent(position: Vector2(1280, 20),  size: Vector2(20, 80)));   // 右縦壁①上
    walls.add(WallComponent(position: Vector2(1280, 300), size: Vector2(20, 100)));  // 右縦壁①下
    walls.add(WallComponent(position: Vector2(1580, 200), size: Vector2(20, 400)));  // 右縦壁②

    // 右ルート内の横壁
    walls.add(WallComponent(position: Vector2(1300, 400), size: Vector2(260, 20)));  // 右ルート横壁

    // 中央上エリア（x:420〜1280, y:20〜400）はスタート地点を含む開放ゾーン
    // 縦壁 (400,20) と (1280,20) が左右の境界として機能する
    // ホラー演出意図：最初は広く安全に見えるが、奥へ進むほど狭くなる

    // ════════════════════════════════════════
    // 中段エリア（y:600〜1000）── 合流・分散
    // ════════════════════════════════════════

    // 中段横壁（上下の分割）
    walls.add(WallComponent(position: Vector2(20,   600), size: Vector2(340, 20)));  // 左中段横壁
    walls.add(WallComponent(position: Vector2(700,  600), size: Vector2(200, 20)));  // 中左中段横壁
    walls.add(WallComponent(position: Vector2(1100, 600), size: Vector2(200, 20)));  // 中右中段横壁
    walls.add(WallComponent(position: Vector2(1640, 600), size: Vector2(340, 20)));  // 右中段横壁

    // 中段縦壁（迷路的分岐）
    walls.add(WallComponent(position: Vector2(360,  600), size: Vector2(20, 300)));  // 左縦壁③
    walls.add(WallComponent(position: Vector2(700,  620), size: Vector2(20, 180)));  // 中縦壁左
    walls.add(WallComponent(position: Vector2(1280, 620), size: Vector2(20, 180)));  // 中縦壁右
    walls.add(WallComponent(position: Vector2(1620, 600), size: Vector2(20, 300)));  // 右縦壁③

    // 中段内部横壁（袋小路・迂回路）
    walls.add(WallComponent(position: Vector2(380,  750), size: Vector2(300, 20)));  // 左中横壁
    walls.add(WallComponent(position: Vector2(1320, 750), size: Vector2(280, 20)));  // 右中横壁

    // 中段下縦壁（KEY3エリアへの入口制御）
    walls.add(WallComponent(position: Vector2(500,  800), size: Vector2(20, 200)));  // 左下縦壁
    walls.add(WallComponent(position: Vector2(1480, 800), size: Vector2(20, 200)));  // 右下縦壁

    // ════════════════════════════════════════
    // 下部エリア（y:1000〜1700）── KEY3と最終迷路
    // ════════════════════════════════════════

    // 下部区画の上横壁（仕切り）
    walls.add(WallComponent(position: Vector2(20,   1000), size: Vector2(440, 20))); // 下左横壁①
    walls.add(WallComponent(position: Vector2(560,  1000), size: Vector2(380, 20))); // 下中横壁①（KEY3入口）
    walls.add(WallComponent(position: Vector2(1060, 1000), size: Vector2(380, 20))); // 下中横壁②
    walls.add(WallComponent(position: Vector2(1540, 1000), size: Vector2(440, 20))); // 下右横壁①

    // 下部縦壁（複雑な迷路）
    walls.add(WallComponent(position: Vector2(460,  1020), size: Vector2(20, 300))); // 下縦壁①
    walls.add(WallComponent(position: Vector2(900,  1000), size: Vector2(20, 400))); // 下縦壁②（中央）
    walls.add(WallComponent(position: Vector2(1100, 1000), size: Vector2(20, 400))); // 下縦壁③（中央右）
    walls.add(WallComponent(position: Vector2(1520, 1020), size: Vector2(20, 300))); // 下縦壁④

    // 下部中段横壁
    walls.add(WallComponent(position: Vector2(480,  1200), size: Vector2(400, 20))); // 下中横壁③
    walls.add(WallComponent(position: Vector2(1120, 1200), size: Vector2(380, 20))); // 下中横壁④

    // 下部迷路（y:1200〜1700）
    walls.add(WallComponent(position: Vector2(200,  1300), size: Vector2(20, 300))); // 下左縦壁
    walls.add(WallComponent(position: Vector2(700,  1300), size: Vector2(20, 300))); // 下中縦壁
    walls.add(WallComponent(position: Vector2(1280, 1300), size: Vector2(20, 300))); // 下右縦壁
    walls.add(WallComponent(position: Vector2(1780, 1300), size: Vector2(20, 300))); // 下右端縦壁

    walls.add(WallComponent(position: Vector2(220,  1400), size: Vector2(460, 20))); // 下横壁①
    // 中央 x:720-1260 は意図的に開放：ゴールへの唯一の通路
    walls.add(WallComponent(position: Vector2(1300, 1400), size: Vector2(460, 20))); // 下横壁③

    // ゴール前の最終仕切り（y=1600に開口部を2つ）
    walls.add(WallComponent(position: Vector2(20,   1600), size: Vector2(720, 20))); // 最終壁左
    walls.add(WallComponent(position: Vector2(1260, 1600), size: Vector2(720, 20))); // 最終壁右
    // 中央開口部（x=740〜1260）はゴールへの入口
  }

  /// ステージ3 マップ（直線通路 + 複雑エリア、突進型敵対応）
  ///
  /// マップ構造（概略）:
  ///
  ///   [START: 1500, 150]
  ///       │
  ///   ────┼──────────── 上部エリア（スタート地点）
  ///       │ 長い直線通路（突進型の脅威）
  ///   [KEY1]← ─┬─ → [KEY2]
  ///       │    │
  ///   ────┼────┼──────── 中段迷路（複雑な分岐）
  ///       │    │
  ///   [KEY3]   │
  ///       │    │
  ///   ────┴────┴──────── 下部エリア
  ///       │
  ///   [GOAL: 1500, 2750]
  ///
  /// ホラー演出意図：
  /// - 長い直線通路で突進型敵の恐怖を味わわせる
  /// - 複雑な迷路エリアで追跡型敵から逃げる緊張感
  /// - 2種類の敵により、異なる戦略が必要
  void _createStage3Map() {
    // ─── 外壁（マップ境界 3000x3000、厚い壁でマップ外を隠す） ───
    walls.add(WallComponent(position: Vector2(-200, -200), size: Vector2(3400, 200)));  // 上
    walls.add(WallComponent(position: Vector2(-200, 3000), size: Vector2(3400, 200)));  // 下
    walls.add(WallComponent(position: Vector2(-200, -200), size: Vector2(200, 3400)));  // 左
    walls.add(WallComponent(position: Vector2(3000, -200), size: Vector2(200, 3400)));  // 右

    // ════════════════════════════════════════
    // 上部エリア（y:20〜750）── スタート地点と長い直線通路
    // ════════════════════════════════════════

    // スタート周辺の壁（中央に長い縦通路を作る）
    walls.add(WallComponent(position: Vector2(20,   450), size: Vector2(1100, 20)));  // 左上横壁
    walls.add(WallComponent(position: Vector2(1880, 450), size: Vector2(1100, 20)));  // 右上横壁

    // 中央縦通路の壁（幅700px、突進型敵が走る）
    walls.add(WallComponent(position: Vector2(1150, 20),  size: Vector2(20, 750)));  // 左壁
    walls.add(WallComponent(position: Vector2(1850, 20),  size: Vector2(20, 750)));  // 右壁

    // ════════════════════════════════════════
    // 中段上部エリア（y:750〜1350）── KEY1/KEY2と分岐
    // ════════════════════════════════════════

    // 中段の横仕切り壁
    walls.add(WallComponent(position: Vector2(20,   1050), size: Vector2(450, 20)));  // 左横壁
    walls.add(WallComponent(position: Vector2(2530, 1050), size: Vector2(450, 20)));  // 右横壁

    // 左エリア（KEY1）への通路 - より広いエリア
    walls.add(WallComponent(position: Vector2(480,  780), size: Vector2(20, 570)));  // 左縦壁①
    walls.add(WallComponent(position: Vector2(960,  1050), size: Vector2(20, 450)));  // 左縦壁②

    // 左エリア内の迷路
    walls.add(WallComponent(position: Vector2(510,  900), size: Vector2(420, 20)));  // 左内横壁①
    walls.add(WallComponent(position: Vector2(510,  1275), size: Vector2(420, 20)));  // 左内横壁②

    // 右エリア（KEY2）への通路 - より広いエリア
    walls.add(WallComponent(position: Vector2(2490, 780), size: Vector2(20, 570)));  // 右縦壁①
    walls.add(WallComponent(position: Vector2(2020, 1050), size: Vector2(20, 450)));  // 右縦壁②

    // 右エリア内の迷路
    walls.add(WallComponent(position: Vector2(2070, 900), size: Vector2(390, 20)));  // 右内横壁①
    walls.add(WallComponent(position: Vector2(2070, 1275), size: Vector2(390, 20)));  // 右内横壁②

    // 中央エリアの縦壁（KEY1/KEY2エリアと中央を分離）
    walls.add(WallComponent(position: Vector2(1150, 780), size: Vector2(20, 270)));  // 中左壁上
    walls.add(WallComponent(position: Vector2(1850, 780), size: Vector2(20, 270)));  // 中右壁上

    // ════════════════════════════════════════
    // 中段下部エリア（y:1350〜1950）── KEY3エリア
    // ════════════════════════════════════════

    // KEY3エリアへの入口（横壁）
    walls.add(WallComponent(position: Vector2(20,   1500), size: Vector2(630, 20))); // 左横壁
    walls.add(WallComponent(position: Vector2(2340, 1500), size: Vector2(640, 20))); // 右横壁

    // KEY3周辺の迷路
    walls.add(WallComponent(position: Vector2(660,  1530), size: Vector2(20, 375))); // 左縦壁
    walls.add(WallComponent(position: Vector2(1200, 1350), size: Vector2(20, 555))); // 中左縦壁
    walls.add(WallComponent(position: Vector2(1800, 1350), size: Vector2(20, 555))); // 中右縦壁
    walls.add(WallComponent(position: Vector2(2320, 1530), size: Vector2(20, 375))); // 右縦壁

    // KEY3エリア内部の横壁
    walls.add(WallComponent(position: Vector2(690,  1725), size: Vector2(480, 20))); // 左横壁
    walls.add(WallComponent(position: Vector2(1830, 1725), size: Vector2(450, 20))); // 右横壁

    // ════════════════════════════════════════
    // 下部エリア（y:1950〜2775）── ゴールへの道
    // ════════════════════════════════════════

    // 下部の複雑な迷路
    walls.add(WallComponent(position: Vector2(20,   2100), size: Vector2(570, 20))); // 左横壁
    walls.add(WallComponent(position: Vector2(2410, 2100), size: Vector2(570, 20))); // 右横壁

    // 下部縦壁（迷路）
    walls.add(WallComponent(position: Vector2(600,  1950), size: Vector2(20, 525))); // 左縦壁①
    walls.add(WallComponent(position: Vector2(1050, 2130), size: Vector2(20, 600))); // 左縦壁②
    walls.add(WallComponent(position: Vector2(1950, 2130), size: Vector2(20, 600))); // 右縦壁②
    walls.add(WallComponent(position: Vector2(2380, 1950), size: Vector2(20, 525))); // 右縦壁①

    // 下部横壁（迷路の分岐）
    walls.add(WallComponent(position: Vector2(630,  2250), size: Vector2(390, 20))); // 左下横壁
    walls.add(WallComponent(position: Vector2(1980, 2250), size: Vector2(380, 20))); // 右下横壁

    // ゴール前の最終仕切り（中央に開口部）
    walls.add(WallComponent(position: Vector2(20,   2550), size: Vector2(1020, 20))); // 最終壁左
    walls.add(WallComponent(position: Vector2(1960, 2550), size: Vector2(1020, 20))); // 最終壁右

    // 中央ゴールへの縦通路の壁
    walls.add(WallComponent(position: Vector2(1050, 2580), size: Vector2(20, 195))); // ゴール左壁
    walls.add(WallComponent(position: Vector2(1950, 2580), size: Vector2(20, 195))); // ゴール右壁
  }

  /// エンドレスモード用マップ（パックマン風迷路構造、広いマップ）
  ///
  /// マップサイズ: 3600x3600px
  ///
  /// マップ構造（概略）:
  ///   - 外周通路で完全に周回可能（幅200px）
  ///   - すべての道が繋がっている（行き止まりなし）
  ///   - シンプルで覚えやすい構造
  ///   - 左右対称
  ///
  /// ホラー演出意図：
  /// - ループ構造により敵がどこからでも追いかけてくる恐怖
  /// - シンプルな構造で逃げ道が分かりやすい
  void _createEndlessMap() {
    // ════════════════════════════════════════
    // パックマン型自動生成マップ（28x28グリッド）
    // ════════════════════════════════════════
    // 仕様：docs/workfile/1-7パックマンマップ仕様書.md
    // - 行き止まりなし
    // - ループ構造
    // - 分岐点20-30%
    // - 狭路10-15%

    final generator = MapGenerator();
    generator.generate();
    _endlessMapGenerator = generator; // 保存してスポーン位置取得で使用

    const double tileSize = MapGenerator.tileSize; // 96px（広い通路）
    const int gridSize = MapGenerator.gridSize;    // 28

    // グリッドデータを壁コンポーネントに変換
    for (int y = 0; y < gridSize; y++) {
      for (int x = 0; x < gridSize; x++) {
        if (generator.grid[y][x] == MapGenerator.wall) {
          walls.add(WallComponent(
            position: Vector2(x * tileSize, y * tileSize),
            size: Vector2(tileSize, tileSize),
          ));
        }
      }
    }

    // マップ外壁（厚い壁でマップ外を隠す）
    const double mapSize = gridSize * tileSize; // 2688px
    const double borderThickness = 200.0;

    walls.add(WallComponent(
      position: Vector2(-borderThickness, -borderThickness),
      size: Vector2(mapSize + borderThickness * 2, borderThickness),
    )); // 上
    walls.add(WallComponent(
      position: Vector2(-borderThickness, mapSize),
      size: Vector2(mapSize + borderThickness * 2, borderThickness),
    )); // 下
    walls.add(WallComponent(
      position: Vector2(-borderThickness, -borderThickness),
      size: Vector2(borderThickness, mapSize + borderThickness * 2),
    )); // 左
    walls.add(WallComponent(
      position: Vector2(mapSize, -borderThickness),
      size: Vector2(borderThickness, mapSize + borderThickness * 2),
    )); // 右
  }

  /// 状態更新：壁の可視性をフェードイン/アウト
  /// update()には描画ロジックを書かない（規約）
  @override
  void update(double dt) {
    super.update(dt);

    // 各壁の可視性を更新
    for (final wall in walls) {
      bool isInRipple = false;

      // 壁のサイズに応じて動的にチェックポイントを生成
      final checkPoints = _generateWallCheckPoints(wall);

      // いずれかのポイントが波紋内にあればtrue（Ripple側がMapを参照する、逆参照禁止）
      for (final point in checkPoints) {
        if (game.isInAnyRipple(point)) {
          isInRipple = true;
          break;
        }
      }

      if (isInRipple) {
        // 波紋内にある場合、徐々にフェードイン
        wall.visibilityAlpha = (wall.visibilityAlpha + WallComponent.fadeSpeed * dt).clamp(0.0, 1.0);
      } else {
        // 波紋外にある場合、徐々にフェードアウト
        wall.visibilityAlpha = (wall.visibilityAlpha - WallComponent.fadeSpeed * dt).clamp(0.0, 1.0);
      }
    }
  }

  /// 壁のサイズに応じて適切なチェックポイントを動的に生成
  ///
  /// 大きな壁（外壁など）は多くのポイントでチェックし、
  /// 波紋との接触を確実に検知する
  List<Vector2> _generateWallCheckPoints(WallComponent wall) {
    final points = <Vector2>[];

    // 基本的なチェックポイント（四隅と中心）
    points.add(wall.position); // 左上
    points.add(wall.position + Vector2(wall.size.x, 0)); // 右上
    points.add(wall.position + Vector2(0, wall.size.y)); // 左下
    points.add(wall.position + wall.size); // 右下
    points.add(wall.position + wall.size / 2); // 中心

    // 壁が大きい場合、より多くのポイントを配置
    // 50pxごとにチェックポイントを追加
    const double step = 50.0;

    // 横方向のチェックポイント（上辺と下辺）
    if (wall.size.x > step * 2) {
      final numPointsX = (wall.size.x / step).floor();
      for (int i = 1; i < numPointsX; i++) {
        final x = step * i;
        points.add(wall.position + Vector2(x, 0)); // 上辺
        points.add(wall.position + Vector2(x, wall.size.y)); // 下辺
      }
    }

    // 縦方向のチェックポイント（左辺と右辺）
    if (wall.size.y > step * 2) {
      final numPointsY = (wall.size.y / step).floor();
      for (int i = 1; i < numPointsY; i++) {
        final y = step * i;
        points.add(wall.position + Vector2(0, y)); // 左辺
        points.add(wall.position + Vector2(wall.size.x, y)); // 右辺
      }
    }

    // 大きな壁の場合、内部にもグリッド状にポイントを配置
    if (wall.size.x > step * 4 && wall.size.y > step * 4) {
      final numGridX = (wall.size.x / (step * 2)).floor();
      final numGridY = (wall.size.y / (step * 2)).floor();
      for (int ix = 1; ix < numGridX; ix++) {
        for (int iy = 1; iy < numGridY; iy++) {
          points.add(wall.position + Vector2(step * 2 * ix, step * 2 * iy));
        }
      }
    }

    return points;
  }

  /// 描画処理：すべての壁を透明度に応じて描画
  /// render()には状態変更を書かない（規約）
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // すべての壁を透明度に応じて描画
    for (final wall in walls) {
      if (wall.visibilityAlpha > 0.0) {
        // 透明度を適用して壁を描画
        _wallPaint.color = Colors.grey.withValues(alpha: 0.8 * wall.visibilityAlpha);

        canvas.drawRect(
          Rect.fromLTWH(
            wall.position.x,
            wall.position.y,
            wall.size.x,
            wall.size.y,
          ),
          _wallPaint,
        );
      }
    }
  }

  /// 衝突判定：指定位置が壁と重なるか（円同士の距離判定を使用）
  bool isCollidingWithWalls(Vector2 position, double radius) {
    for (final wall in walls) {
      if (wall.intersectsWithPoint(position, radius)) {
        return true;
      }
    }
    return false;
  }

  /// 移動の衝突判定：始点から終点への移動が壁にぶつからないか
  bool canMoveTo(Vector2 from, Vector2 to, double radius) {
    for (final wall in walls) {
      if (wall.intersectsWithLine(from, to, radius)) {
        return false;
      }
    }
    return true;
  }

  /// 指定位置から最も近い通行可能な位置を取得
  Vector2 getValidPosition(Vector2 target, double radius) {
    if (!isCollidingWithWalls(target, radius)) {
      return target;
    }

    // 壁にぶつかる場合、元の位置に近い場所を探す
    // 簡易実装：8方向を試す
    final directions = [
      Vector2(1, 0),
      Vector2(-1, 0),
      Vector2(0, 1),
      Vector2(0, -1),
      Vector2(1, 1),
      Vector2(-1, -1),
      Vector2(1, -1),
      Vector2(-1, 1),
    ];

    for (final dir in directions) {
      final testPos = target + dir * radius * 2;
      if (!isCollidingWithWalls(testPos, radius)) {
        return testPos;
      }
    }

    return target; // どうしても見つからない場合は元の位置
  }

  /// エンドレスモード：プレイヤー初期位置を取得
  Vector2? getPlayerSpawnForEndless() {
    return _endlessMapGenerator?.getPlayerSpawn();
  }

  /// エンドレスモード：敵初期位置を取得
  List<Vector2> getEnemySpawnsForEndless(int count) {
    return _endlessMapGenerator?.getEnemySpawns(count) ?? [];
  }

  /// エンドレスモード：Dot位置リストを取得
  List<Vector2> getDotPositionsForEndless() {
    return _endlessMapGenerator?.dotPositions ?? [];
  }
}
