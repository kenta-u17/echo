import 'package:shared_preferences/shared_preferences.dart';

/// ステージ解放状態の永続管理
///
/// shared_preferences を用いてアプリ再起動をまたいで状態を保持する。
/// 初期状態: Stage 1 のみ解放
class StageProgress {
  StageProgress._();

  static const _key = 'unlocked_stages';

  static int _unlockedStages = 1;

  /// 起動時に呼び出し、保存済み状態を読み込む
  /// main() の runApp() 前に await する
  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _unlockedStages = prefs.getInt(_key) ?? 1;
  }

  /// 現在解放されているステージ数
  static int get unlockedStages => _unlockedStages;

  /// 次のステージを解放する（最大5まで）
  static Future<void> unlockNext() async {
    if (_unlockedStages < 5) {
      _unlockedStages++;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_key, _unlockedStages);
    }
  }

  /// 指定ステージが解放済みか
  static bool isUnlocked(int stageId) => stageId <= _unlockedStages;

  /// デバッグ用：すべてのステージを解放
  static Future<void> unlockAll() async {
    _unlockedStages = 5;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, _unlockedStages);
  }

  /// デバッグ用：進行状況をリセット
  static Future<void> reset() async {
    _unlockedStages = 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, _unlockedStages);
  }
}
