/// 敵の性格タイプ
///
/// 仕様：docs/workfile/1-6エンドレスモード敵AIモード仕様書.md
enum EnemyType {
  /// Type A：ストレート（追跡型）
  /// - 常にプレイヤー方向
  /// - 分岐では距離が縮む方向を選択
  /// - Echoに最も強く反応
  /// - プレッシャー担当
  straight,

  /// Type B：フランカー（回り込み型）
  /// - 最短距離を避ける
  /// - 分岐では「逃げ道側」を選ぶ
  /// - Echo地点を無視することがある
  /// - 判断ミス刈り取り役
  flanker,

  /// Type C：アンブッシャー（待ち伏せ型）
  /// - すぐ追わない
  /// - Echo消失後、角・狭路で停止
  /// - 一定距離で急加速
  /// - 心理的恐怖担当
  ambusher,

  /// Type D：スウィーパー（巡回型）
  /// - マップ全体を巡回
  /// - 固定ルート＋ランダム
  /// - 難易度上昇で巡回速度UP
  /// - 安全地帯を消す役
  sweeper,

  /// Type E：ルーパー（循環型 / Pac-Man系）
  /// - マップのループ構造を永続的に循環
  /// - 原則、方向転換しない
  /// - Echoには弱く反応する（完全無視ではない）
  /// - Pac-Man的「壁」
  /// - マップを安全に周回させない
  looper,
}

extension EnemyTypeExtension on EnemyType {
  String get displayName {
    switch (this) {
      case EnemyType.straight:
        return '追跡型';
      case EnemyType.flanker:
        return '回り込み型';
      case EnemyType.ambusher:
        return '待ち伏せ型';
      case EnemyType.sweeper:
        return '巡回型';
      case EnemyType.looper:
        return '循環型';
    }
  }

  String get description {
    switch (this) {
      case EnemyType.straight:
        return 'プレイヤーを直接追跡';
      case EnemyType.flanker:
        return '回り込んで逃げ道を塞ぐ';
      case EnemyType.ambusher:
        return '待ち伏せして急襲';
      case EnemyType.sweeper:
        return 'マップを巡回して安全地帯を消す';
      case EnemyType.looper:
        return 'ループを循環し続ける壁';
    }
  }
}
