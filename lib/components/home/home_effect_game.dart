import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'home_ripple_component.dart';
import 'glitch_component.dart';
import 'noise_component.dart';

/// ホーム画面エフェクト用 FlameGame
/// 波紋・グリッチ・ノイズのみを管理するライトウェイトなゲームインスタンス
///
/// Flutter UI層（HomeScreen）から addRipple() を呼び出してエフェクトを追加する
class HomeEffectGame extends FlameGame {
  /// グリッチ状態変化をFlutter UIに通知するコールバック
  final void Function(bool isActive) onGlitchChanged;

  final List<HomeRippleComponent> _ripples = [];
  static const int _maxRipples = 10;

  HomeEffectGame({required this.onGlitchChanged});

  @override
  Color backgroundColor() => Colors.black;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(NoiseComponent());
    add(GlitchComponent(onGlitchChanged: onGlitchChanged));
  }

  /// タップ位置に波紋を追加（標準サイズ）
  void addRipple(Vector2 position) {
    _addRippleInternal(
      position: position,
      maxRadius: 150.0,
      borderWidth: 2.0,
    );
  }

  /// タップ位置に波紋を追加（大きめ・細め・0.1秒遅延用）
  void addSecondaryRipple(Vector2 position) {
    _addRippleInternal(
      position: position,
      maxRadius: 200.0,
      borderWidth: 1.0,
    );
  }

  void _addRippleInternal({
    required Vector2 position,
    required double maxRadius,
    required double borderWidth,
  }) {
    // 上限を超えたら最も古い波紋を削除（負荷対策）
    if (_ripples.length >= _maxRipples) {
      _ripples.first.removeFromParent();
      _ripples.removeAt(0);
    }

    final ripple = HomeRippleComponent(
      position: position,
      maxRadius: maxRadius,
      borderWidth: borderWidth,
    );
    _ripples.add(ripple);
    add(ripple);
  }

  @override
  void update(double dt) {
    super.update(dt);
    // 消えた波紋をリストから除去
    _ripples.removeWhere((r) => r.isRemoved);
  }
}
