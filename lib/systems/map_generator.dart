import 'dart:math';
import 'package:flame/components.dart';

/// パックマン型マップ自動生成システム
///
/// 仕様：docs/workfile/1-7パックマンマップ仕様書.md
///
/// 原則：
/// - 28x28グリッド
/// - 行き止まりなし（隣接通路数2以上）
/// - ループ構造（左右端・上下端接続）
/// - 分岐点20-30%
class MapGenerator {
  static const int gridSize = 28;
  static const double tileSize = 96.0; // 3倍に拡大（32px → 96px）
  static const double mapSize = gridSize * tileSize; // 2688px

  /// タイル種別
  static const int wall = 0;
  static const int floor = 1;
  static const int narrow = 2;

  late List<List<int>> grid;
  final Random _random = Random();

  // Dot配置用リスト（通路タイルの座標）
  List<Vector2> dotPositions = [];

  MapGenerator() {
    grid = List.generate(gridSize, (_) => List.filled(gridSize, wall));
  }

  /// マップ生成メイン処理
  void generate() {
    _initializeWalls();
    _createOuterLoop();
    _createInnerLoops();
    _connectLoops();
    _fixDeadEnds();
    _addNarrowPaths();
    _placeDots();
    _validateMap();
  }

  /// Step 1: 全体をWallで初期化
  void _initializeWalls() {
    for (int y = 0; y < gridSize; y++) {
      for (int x = 0; x < gridSize; x++) {
        grid[y][x] = wall;
      }
    }
  }

  /// Step 2: 外周ループ作成
  void _createOuterLoop() {
    // 外周に沿って通路を作る（幅2タイル）
    for (int x = 1; x < gridSize - 1; x++) {
      grid[1][x] = floor;
      grid[2][x] = floor;
      grid[gridSize - 2][x] = floor;
      grid[gridSize - 3][x] = floor;
    }
    for (int y = 1; y < gridSize - 1; y++) {
      grid[y][1] = floor;
      grid[y][2] = floor;
      grid[y][gridSize - 2] = floor;
      grid[y][gridSize - 3] = floor;
    }
  }

  /// Step 2: 内側ループ作成（2-3個の大ループ）
  void _createInnerLoops() {
    // 中央に十字の大ループ
    final centerX = gridSize ~/ 2;
    final centerY = gridSize ~/ 2;

    // 横方向のループ
    for (int x = 4; x < gridSize - 4; x++) {
      grid[centerY][x] = floor;
      grid[centerY - 1][x] = floor;
      grid[centerY + 1][x] = floor;
    }

    // 縦方向のループ
    for (int y = 4; y < gridSize - 4; y++) {
      grid[y][centerX] = floor;
      grid[y][centerX - 1] = floor;
      grid[y][centerX + 1] = floor;
    }

    // 4つの象限にそれぞれ小ループ作成
    _createQuadrantLoop(6, 6, 10, 10);     // 左上
    _createQuadrantLoop(6, 18, 10, 22);    // 右上
    _createQuadrantLoop(18, 6, 22, 10);    // 左下
    _createQuadrantLoop(18, 18, 22, 22);   // 右下
  }

  /// 象限内に小さなループを作成
  void _createQuadrantLoop(int y1, int x1, int y2, int x2) {
    // 長方形のループ
    for (int x = x1; x <= x2; x++) {
      grid[y1][x] = floor;
      grid[y2][x] = floor;
    }
    for (int y = y1; y <= y2; y++) {
      grid[y][x1] = floor;
      grid[y][x2] = floor;
    }
  }

  /// Step 3: ループ同士を接続
  void _connectLoops() {
    // 外周ループと中央十字を接続
    final centerX = gridSize ~/ 2;
    final centerY = gridSize ~/ 2;

    // 上下方向の接続
    for (int y = 3; y < centerY - 2; y++) {
      if (_random.nextDouble() < 0.3) {
        grid[y][centerX] = floor;
      }
    }
    for (int y = centerY + 3; y < gridSize - 3; y++) {
      if (_random.nextDouble() < 0.3) {
        grid[y][centerX] = floor;
      }
    }

    // 左右方向の接続
    for (int x = 3; x < centerX - 2; x++) {
      if (_random.nextDouble() < 0.3) {
        grid[centerY][x] = floor;
      }
    }
    for (int x = centerX + 3; x < gridSize - 3; x++) {
      if (_random.nextDouble() < 0.3) {
        grid[centerY][x] = floor;
      }
    }

    // 象限ループと中央を接続
    _connectPath(6, 10, centerY, centerX);
    _connectPath(6, 22, centerY, centerX);
    _connectPath(22, 10, centerY, centerX);
    _connectPath(22, 22, centerY, centerX);
  }

  /// 2点を通路で接続
  void _connectPath(int y1, int x1, int y2, int x2) {
    int currentY = y1;
    int currentX = x1;

    while (currentY != y2) {
      grid[currentY][currentX] = floor;
      currentY += (currentY < y2) ? 1 : -1;
    }

    while (currentX != x2) {
      grid[currentY][currentX] = floor;
      currentX += (currentX < x2) ? 1 : -1;
    }
  }

  /// Step 4: 行き止まり修正
  void _fixDeadEnds() {
    // 最大10回反復して行き止まりを解消
    for (int iteration = 0; iteration < 10; iteration++) {
      bool hasDeadEnd = false;

      for (int y = 1; y < gridSize - 1; y++) {
        for (int x = 1; x < gridSize - 1; x++) {
          if (grid[y][x] == floor) {
            final neighbors = _countWalkableNeighbors(y, x);

            // 隣接通路数が1以下 = 行き止まり
            if (neighbors <= 1) {
              hasDeadEnd = true;
              _openRandomNeighbor(y, x);
            }
          }
        }
      }

      if (!hasDeadEnd) break;
    }
  }

  /// 隣接通路数をカウント
  int _countWalkableNeighbors(int y, int x) {
    int count = 0;
    if (grid[y - 1][x] != wall) count++;
    if (grid[y + 1][x] != wall) count++;
    if (grid[y][x - 1] != wall) count++;
    if (grid[y][x + 1] != wall) count++;
    return count;
  }

  /// ランダムな隣接タイルを通路にする
  void _openRandomNeighbor(int y, int x) {
    final directions = [
      [-1, 0], // 上
      [1, 0],  // 下
      [0, -1], // 左
      [0, 1],  // 右
    ];

    directions.shuffle(_random);

    for (final dir in directions) {
      final ny = y + dir[0];
      final nx = x + dir[1];

      if (ny > 0 && ny < gridSize - 1 && nx > 0 && nx < gridSize - 1) {
        if (grid[ny][nx] == wall) {
          grid[ny][nx] = floor;
          return;
        }
      }
    }
  }

  /// Step 5: 狭路（Narrow）を配置
  void _addNarrowPaths() {
    int floorCount = 0;
    for (int y = 0; y < gridSize; y++) {
      for (int x = 0; x < gridSize; x++) {
        if (grid[y][x] == floor) floorCount++;
      }
    }

    // 通路の10-15%を狭路にする
    final targetNarrow = (floorCount * 0.12).toInt();
    int narrowCount = 0;

    for (int y = 1; y < gridSize - 1; y++) {
      for (int x = 1; x < gridSize - 1; x++) {
        if (grid[y][x] == floor && narrowCount < targetNarrow) {
          // 分岐点（隣接3以上）でない場所を狭路にする
          final neighbors = _countWalkableNeighbors(y, x);
          if (neighbors == 2 && _random.nextDouble() < 0.15) {
            grid[y][x] = narrow;
            narrowCount++;
          }
        }
      }
    }
  }

  /// Step 6: マップ検証
  void _validateMap() {
    int deadEndCount = 0;
    int branchCount = 0;

    for (int y = 1; y < gridSize - 1; y++) {
      for (int x = 1; x < gridSize - 1; x++) {
        if (grid[y][x] != wall) {
          final neighbors = _countWalkableNeighbors(y, x);
          if (neighbors <= 1) deadEndCount++;
          if (neighbors >= 3) branchCount++;
        }
      }
    }

    print('🗺️ マップ生成完了');
    print('   行き止まり数: $deadEndCount');
    print('   分岐点数: $branchCount');
  }

  /// プレイヤー初期位置を取得（中央付近）
  Vector2 getPlayerSpawn() {
    final centerX = gridSize ~/ 2;
    final centerY = gridSize ~/ 2;
    return Vector2(centerX * tileSize, centerY * tileSize);
  }

  /// 敵初期位置を取得（プレイヤーから離れた位置）
  List<Vector2> getEnemySpawns(int count) {
    final spawns = <Vector2>[];
    final candidates = <Vector2>[];

    // プレイヤー位置
    final playerPos = getPlayerSpawn();

    // 通路タイルを候補リストに追加
    for (int y = 1; y < gridSize - 1; y++) {
      for (int x = 1; x < gridSize - 1; x++) {
        if (grid[y][x] != wall) {
          final pos = Vector2(x * tileSize, y * tileSize);
          final dist = pos.distanceTo(playerPos);

          // プレイヤーから一定距離以上離れた場所
          if (dist > mapSize * 0.4) {
            candidates.add(pos);
          }
        }
      }
    }

    candidates.shuffle(_random);

    // count個取得（互いに離して配置）
    for (int i = 0; i < count && i < candidates.length; i++) {
      bool tooClose = false;
      for (final spawn in spawns) {
        if (candidates[i].distanceTo(spawn) < mapSize * 0.25) {
          tooClose = true;
          break;
        }
      }
      if (!tooClose) {
        spawns.add(candidates[i]);
      }
    }

    return spawns;
  }

  /// Dotを通路上に配置
  void _placeDots() {
    dotPositions.clear();

    // すべての通路タイルにDotを配置
    for (int y = 1; y < gridSize - 1; y++) {
      for (int x = 1; x < gridSize - 1; x++) {
        if (grid[y][x] != wall) {
          // タイルの中心座標を計算
          final dotPos = Vector2(
            x * tileSize + tileSize / 2,
            y * tileSize + tileSize / 2,
          );
          dotPositions.add(dotPos);
        }
      }
    }

    print('📍 Dot配置完了：${dotPositions.length}個');
  }
}
