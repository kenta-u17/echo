import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// グリッチエフェクトコンポーネント
/// 8〜15秒のランダム間隔で複数回の高速点滅（フリッカー）を発火する
///
/// ホラー演出：
///   - 1回のグリッチイベントで 3〜5 回のフリッカー（40ms ON / 40ms OFF）
///   - フリッカーごとにランダムな水平ストリップ変位でガクガク感を演出
///   - 色収差（赤/シアン）オフセット 3〜8px でより強烈な乱れ
class GlitchComponent extends Component {
  /// グリッチ状態変化をFlutter UIに通知するコールバック
  final void Function(bool isActive) onGlitchChanged;

  final Random _random = Random();

  // フリッカー状態管理
  bool _isActive = false;   // グリッチイベント全体がアクティブか
  bool _flickerOn = false;  // 現在フリッカーが点灯中か
  int _flickerCount = 0;    // 完了したフリッカー数
  int _totalFlickers = 0;   // 今回のイベントの総フリッカー数
  double _flickerElapsed = 0.0;

  static const double _flickerOnDuration  = 0.04; // 点灯 40ms
  static const double _flickerOffDuration = 0.04; // 消灯 40ms

  // 次回グリッチまでのタイマー
  double _timeUntilNext = 0.0;

  // 色収差用
  // render()内でPaint生成しない（パフォーマンス規約）
  final Paint _redPaint = Paint()
    ..color = const Color(0x26EF4444) // 15%
    ..style = PaintingStyle.fill;
  final Paint _cyanPaint = Paint()
    ..color = const Color(0x2600FFFF) // 15%
    ..style = PaintingStyle.fill;
  final Paint _stripPaint = Paint()
    ..color = const Color(0x1AFFFFFF) // 10%白でストリップ強調
    ..style = PaintingStyle.fill;

  Vector2 _gameSize = Vector2.zero();
  double _xOffset = 0.0;

  // ストリップ変位（フリッカーごとに更新）
  List<double> _stripOffsets = [];
  int _numStrips = 0;

  GlitchComponent({required this.onGlitchChanged});

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _gameSize = findGame()!.size;
    _resetSchedule();
  }

  void _resetSchedule() {
    // ホラー演出：予測不能な間隔で発火（8〜15秒）
    _timeUntilNext = 8.0 + _random.nextDouble() * 7.0;
  }

  /// フリッカーごとにストリップ変位・色収差をランダム更新
  void _refreshGlitchParams() {
    _xOffset = 3.0 + _random.nextDouble() * 5.0; // 3〜8px 色収差
    _numStrips = 3 + _random.nextInt(4);           // 3〜6 ストリップ
    _stripOffsets = List.generate(
      _numStrips,
      (_) => (_random.nextDouble() - 0.5) * 10.0, // -5〜+5px ずれ
    );
  }

  void _triggerGlitch() {
    _isActive = true;
    _flickerOn = true;
    _flickerElapsed = 0.0;
    _flickerCount = 0;
    _totalFlickers = 3 + _random.nextInt(3); // 3〜5 フリッカー
    _refreshGlitchParams();
    onGlitchChanged(true);
  }

  /// 状態更新：フリッカーのON/OFFを交互に切り替える
  /// update()には描画ロジックを書かない（規約）
  @override
  void update(double dt) {
    super.update(dt);

    if (!_isActive) {
      _timeUntilNext -= dt;
      if (_timeUntilNext <= 0) {
        _triggerGlitch();
      }
      return;
    }

    _flickerElapsed += dt;

    if (_flickerOn) {
      // 点灯 → 消灯へ
      if (_flickerElapsed >= _flickerOnDuration) {
        _flickerElapsed = 0.0;
        _flickerOn = false;
        _flickerCount++;
        onGlitchChanged(false);

        // フリッカー数が上限に達したらイベント終了
        if (_flickerCount >= _totalFlickers) {
          _isActive = false;
          _resetSchedule();
        }
      }
    } else {
      // 消灯 → 点灯へ
      if (_flickerElapsed >= _flickerOffDuration) {
        _flickerElapsed = 0.0;
        _flickerOn = true;
        _refreshGlitchParams(); // フリッカーごとに変位を更新してガクガク感を出す
        onGlitchChanged(true);
      }
    }
  }

  /// 描画処理：ストリップ変位 + 赤シアン色収差オーバーレイ
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (!_flickerOn) return;

    // ─── 1. ストリップ変位（各ストリップをランダムにX方向へずらす） ───
    if (_numStrips > 0) {
      final stripHeight = _gameSize.y / _numStrips;
      for (int i = 0; i < _numStrips; i++) {
        final dx = _stripOffsets[i];
        final y = i * stripHeight;

        canvas.save();
        canvas.clipRect(Rect.fromLTWH(0, y, _gameSize.x, stripHeight));
        canvas.translate(dx, 0);
        canvas.drawRect(
          Rect.fromLTWH(-dx.abs() - 1, y, _gameSize.x + dx.abs() * 2 + 2, stripHeight),
          _stripPaint,
        );
        canvas.restore();
      }
    }

    // ─── 2. 色収差（赤を左、シアンを右にオフセット） ───
    final fullRect = Rect.fromLTWH(0, 0, _gameSize.x, _gameSize.y);

    canvas.save();
    canvas.translate(-_xOffset, 0);
    canvas.drawRect(fullRect, _redPaint);
    canvas.restore();

    canvas.save();
    canvas.translate(_xOffset, 0);
    canvas.drawRect(fullRect, _cyanPaint);
    canvas.restore();
  }
}
