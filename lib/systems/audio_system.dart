import 'package:flame_audio/flame_audio.dart';
import 'package:flame/components.dart';

/// オーディオシステム
/// 敵の音や波紋の音など、ゲーム内のすべての音声を管理
///
/// ホラー演出意図：
/// - 距離に応じた音量で敵の存在を感じさせる
/// - 聞こえなくなることで不安を煽る
class AudioSystem {
  // 音声ファイル
  static const String enemySoundFile = 'mamono_kaibutu1.wav';
  static const String rippleSoundFile = 'hand.mp3';

  // 音声パラメータ
  static const double maxHearingDistance = 550.0; // この距離以上で音量が0になる
  static const double minHearingDistance = 80.0; // この距離以下で最大音量
  static const double minAudibleVolume = 0.01; // この音量以下は停止（パフォーマンス対策）

  AudioPlayer? enemySoundPlayer;
  bool isSoundPlaying = false;
  bool isUpdatingSound = false; // 音声更新中フラグ（競合防止）

  /// 音声ファイルのプリロード
  Future<void> preloadAudio() async {
    await FlameAudio.audioCache.load(enemySoundFile);
    await FlameAudio.audioCache.load(rippleSoundFile);
  }

  /// 敵の音を距離に応じて更新
  /// 近いほど大きく、遠いほど小さく（滑らかに減衰）
  Future<void> updateEnemySound(Vector2 playerPosition, Vector2 enemyPosition) async {
    // 既に更新中の場合はスキップ（競合を防ぐ）
    if (isUpdatingSound) return;
    isUpdatingSound = true;

    try {
      final distance = playerPosition.distanceTo(enemyPosition);

      // 音量を距離に応じて計算
      double volume = _calculateVolume(distance);

      // 音量が非常に小さい場合のみ停止（パフォーマンス対策）
      if (volume >= minAudibleVolume) {
        if (!isSoundPlaying || enemySoundPlayer == null) {
          // 音を開始（ループ）
          enemySoundPlayer = await FlameAudio.loopLongAudio(
            enemySoundFile,
            volume: volume,
          );
          isSoundPlaying = true;
        } else {
          // 既に再生中の場合は音量を更新
          enemySoundPlayer?.setVolume(volume);
        }
      } else {
        // 音量が極めて小さい場合のみ停止
        await stopEnemySound();
      }
    } finally {
      isUpdatingSound = false;
    }
  }

  /// 距離から音量を計算
  /// 三次関数で減衰させて、より滑らかで自然な減衰を実現
  ///
  /// ホラー演出意図：
  /// - 徐々にフェードアウトすることで、敵との距離の変化を感じやすくする
  /// - 音が完全に消えるまで滑らかに減衰し、不安感を持続させる
  double _calculateVolume(double distance) {
    if (distance <= minHearingDistance) {
      // 最も近い場合は最大音量
      return 1.0;
    } else if (distance <= maxHearingDistance) {
      // 距離に応じて音量を減少（三次関数で滑らかに減衰）
      final normalizedDistance = (distance - minHearingDistance) / (maxHearingDistance - minHearingDistance);

      // 三次関数による滑らかな減衰カーブ
      // f(x) = (1 - x)^3 でより自然なフェードアウト
      final fadeOut = 1.0 - normalizedDistance;
      final volume = fadeOut * fadeOut * fadeOut;

      return volume.clamp(0.0, 1.0);
    }

    // maxHearingDistanceを超えた場合は音量0
    return 0.0;
  }

  /// 敵の音を停止
  Future<void> stopEnemySound() async {
    if (!isSoundPlaying && enemySoundPlayer == null) return;

    isSoundPlaying = false;
    final player = enemySoundPlayer;
    enemySoundPlayer = null;

    if (player != null) {
      try {
        await player.stop();
        await player.dispose();
      } catch (e) {
        // エラーを無視（既に停止済みの可能性）
      }
    }
  }

  /// 波紋発生音を再生
  void playRippleSound() {
    FlameAudio.play(rippleSoundFile, volume: 0.8);
  }

  /// クリーンアップ
  Future<void> dispose() async {
    await stopEnemySound();
  }
}
