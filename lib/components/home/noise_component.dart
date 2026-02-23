import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// 背景ノイズコンポーネント
/// 画面全体にランダムな微小ノイズを描画する
///
/// ホラー演出意図：
/// - 完全な黒ではなく「何かがいる気配」を感じさせる静的ノイズ
/// - 0.1秒ごとにパターンを更新して生きている感覚を演出
class NoiseComponent extends Component {
  static const double _opacity = 0.05;
  static const int _particleCount = 80;
  static const double _updateInterval = 0.1;

  final Random _random = Random();
  double _timeSinceUpdate = 0.0;

  // ノイズ粒子の位置リスト（事前生成してアロケーション削減）
  final List<Offset> _positions = [];
  Vector2 _gameSize = Vector2.zero();

  // render()内でPaint生成しない（パフォーマンス規約）
  final Paint _paint = Paint()
    ..color = const Color(0x0DFFFFFF)
    ..style = PaintingStyle.fill;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _gameSize = findGame()!.size;
    _regenerate();
  }

  /// 状態更新：0.1秒ごとにノイズパターンを更新
  @override
  void update(double dt) {
    super.update(dt);
    _timeSinceUpdate += dt;
    if (_timeSinceUpdate >= _updateInterval) {
      _timeSinceUpdate = 0.0;
      _regenerate();
    }
  }

  void _regenerate() {
    _positions.clear();
    for (int i = 0; i < _particleCount; i++) {
      _positions.add(Offset(
        _random.nextDouble() * _gameSize.x,
        _random.nextDouble() * _gameSize.y,
      ));
    }
  }

  /// 描画処理：微小な白点をランダム配置
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _paint.color = const Color(0x0DFFFFFF).withValues(alpha: _opacity);
    for (final pos in _positions) {
      canvas.drawCircle(pos, 1.0, _paint);
    }
  }
}
