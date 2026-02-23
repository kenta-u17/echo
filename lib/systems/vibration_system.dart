import 'package:vibration/vibration.dart';
import 'package:flame/components.dart';

/// バイブレーションシステム
/// 敵との距離に応じてバイブレーションの強度と間隔を変更
///
/// ホラー演出意図：
/// - 距離に応じた触覚フィードバックで敵の存在を感じさせる
/// - 近づくほど恐怖感を煽る
class VibrationSystem {
  // バイブレーションパラメータ（audio_systemと同等）
  static const double maxVibrationDistance = 550.0; // この距離以上でバイブなし
  static const double minVibrationDistance = 80.0; // この距離以下で最大強度

  // バイブレーション間隔（秒）
  static const double maxInterval = 2.0; // 遠い時の間隔（2秒）
  static const double minInterval = 0.3; // 近い時の間隔（0.3秒）

  // バイブレーション持続時間（ミリ秒）
  static const int minDuration = 50; // 遠い時の短いバイブ
  static const int maxDuration = 200; // 近い時の長いバイブ

  double timeSinceLastVibration = 0.0;
  bool isVibrationSupported = false;

  /// 初期化：デバイスがバイブレーションをサポートしているかチェック
  Future<void> initialize() async {
    try {
      isVibrationSupported = await Vibration.hasVibrator();
    } catch (e) {
      isVibrationSupported = false;
    }
  }

  /// 敵との距離に応じてバイブレーションを更新
  Future<void> updateVibration(
    double dt,
    Vector2 playerPosition,
    Vector2 enemyPosition,
  ) async {
    if (!isVibrationSupported) return;

    timeSinceLastVibration += dt;

    final distance = playerPosition.distanceTo(enemyPosition);

    // 距離が範囲外の場合は何もしない
    if (distance >= maxVibrationDistance) {
      return;
    }

    // 距離に応じた間隔を計算
    final interval = _calculateInterval(distance);

    // 間隔が経過していたらバイブレーション実行
    if (timeSinceLastVibration >= interval) {
      final duration = _calculateDuration(distance);
      await _vibrate(duration);
      timeSinceLastVibration = 0.0;
    }
  }

  /// 距離からバイブレーション間隔を計算
  /// 近いほど間隔が短くなる（頻繁に振動）
  double _calculateInterval(double distance) {
    if (distance <= minVibrationDistance) {
      // 最も近い場合は最短間隔
      return minInterval;
    } else if (distance <= maxVibrationDistance) {
      // 距離に応じて間隔を変化
      final normalizedDistance = (distance - minVibrationDistance) /
          (maxVibrationDistance - minVibrationDistance);

      // 線形補間で間隔を計算
      final interval = minInterval + (maxInterval - minInterval) * normalizedDistance;
      return interval.clamp(minInterval, maxInterval);
    }

    return maxInterval;
  }

  /// 距離からバイブレーション持続時間を計算
  /// 近いほど長く強く振動
  int _calculateDuration(double distance) {
    if (distance <= minVibrationDistance) {
      // 最も近い場合は最長持続時間
      return maxDuration;
    } else if (distance <= maxVibrationDistance) {
      // 距離に応じて持続時間を変化（三次関数で滑らかに）
      final normalizedDistance = (distance - minVibrationDistance) /
          (maxVibrationDistance - minVibrationDistance);

      // 三次関数による滑らかな減衰カーブ（audio_systemと同じ）
      final fadeOut = 1.0 - normalizedDistance;
      final strength = fadeOut * fadeOut * fadeOut;

      final duration = minDuration + ((maxDuration - minDuration) * strength).toInt();
      return duration.clamp(minDuration, maxDuration);
    }

    return minDuration;
  }

  /// バイブレーションを実行
  Future<void> _vibrate(int duration) async {
    try {
      // 強度をサポートしているデバイスの場合
      final hasAmplitude = await Vibration.hasAmplitudeControl();
      if (hasAmplitude) {
        // 強度を指定してバイブレーション
        final amplitude = (duration / maxDuration * 255).toInt().clamp(1, 255);
        await Vibration.vibrate(duration: duration, amplitude: amplitude);
      } else {
        // 強度制御がない場合は持続時間のみ
        await Vibration.vibrate(duration: duration);
      }
    } catch (e) {
      // バイブレーションエラーは無視（デバイス非対応など）
    }
  }

  /// バイブレーションを停止
  Future<void> cancel() async {
    try {
      await Vibration.cancel();
    } catch (e) {
      // エラーを無視
    }
  }

  /// クリーンアップ
  Future<void> dispose() async {
    await cancel();
  }
}
