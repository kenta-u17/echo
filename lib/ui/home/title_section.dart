import 'dart:math';
import 'package:flutter/material.dart';
import '../../constants/echo_colors.dart';
import '../../constants/echo_text_styles.dart';

/// タイトルセクション
/// グロー付き「ECHO」タイトルとサブタイトルを表示
/// グリッチ発火時は文字色を赤に変更する
class TitleSection extends StatefulWidget {
  final bool glitchActive;

  const TitleSection({super.key, this.glitchActive = false});

  @override
  State<TitleSection> createState() => _TitleSectionState();
}

class _TitleSectionState extends State<TitleSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  final Random _random = Random();

  // 'ECHO' の各文字ごとのジッター（offset + color tint）
  static const _chars = ['E', 'C', 'H', 'O'];
  // オフセット: [dx, dy] per character
  List<Offset> _charOffsets = List.filled(4, Offset.zero);
  // 色ずれ: 各文字にかかる色 (null = 通常色)
  List<Color?> _charColors = List.filled(4, null);

  @override
  void initState() {
    super.initState();
    // タイトルグロー：blurRadius を 10〜30 で脈動させる
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 10.0, end: 30.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  // グリッチ発火ごとに各文字のオフセット・色ずれを更新
  void _refreshCharGlitch() {
    // 色のバリエーション（赤・シアン・黄・白をランダムに割り当て）
    const glitchColors = [
      Color(0xFFEF4444), // 赤
      Color(0xFF00FFFF), // シアン
      Color(0xFFFFFF00), // 黄
      Color(0xFFFFFFFF), // 白（元色）
    ];

    _charOffsets = List.generate(4, (_) => Offset(
      (_random.nextDouble() - 0.5) * 10.0, // -5〜+5px X
      (_random.nextDouble() - 0.5) * 10.0, // -5〜+5px Y
    ));
    _charColors = List.generate(4, (_) {
      // 50%確率で色ずれあり
      if (_random.nextBool()) {
        return glitchColors[_random.nextInt(glitchColors.length)];
      }
      return null;
    });
  }

  @override
  void didUpdateWidget(TitleSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // グリッチONに切り替わるたびに各文字のジッターをランダム更新
    if (widget.glitchActive) {
      _refreshCharGlitch();
    } else {
      // グリッチOFF：全文字を元の位置・色に戻す
      _charOffsets = List.filled(4, Offset.zero);
      _charColors = List.filled(4, null);
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 80, bottom: 32),
      child: Column(
        children: [
          // タイトル「ECHO」（グロー脈動 + グリッチ対応）
          // グリッチ発火中：各文字が独立してX/Y方向にずれ＋色が変化する
          AnimatedBuilder(
            animation: _glowAnimation,
            builder: (context, _) {
              final baseStyle = EchoTextStyles.title.copyWith(
                shadows: [
                  Shadow(
                    color: EchoColors.primaryGlow,
                    blurRadius: _glowAnimation.value,
                  ),
                ],
              );
              return Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: List.generate(_chars.length, (i) {
                  final offset = _charOffsets[i];
                  final color = _charColors[i];
                  final style = widget.glitchActive
                      ? EchoTextStyles.titleGlitch.copyWith(
                          color: color ?? EchoTextStyles.titleGlitch.color,
                          shadows: color != null
                              ? [Shadow(color: color.withValues(alpha: 0.6), blurRadius: 16)]
                              : EchoTextStyles.titleGlitch.shadows,
                        )
                      : baseStyle;
                  return Transform.translate(
                    offset: widget.glitchActive ? offset : Offset.zero,
                    child: Text(_chars[i], style: style),
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 12),
          // サブタイトル
          Text(
            widget.glitchActive ? '̴闇̴に̴触̴れ̴る̴者' : '闇に触れる者',
            style: EchoTextStyles.subtitle,
          ),
        ],
      ),
    );
  }
}
