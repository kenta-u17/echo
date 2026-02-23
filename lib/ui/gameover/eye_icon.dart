import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

/// 追跡者の目アイコン
///
/// ホラー演出意図:
/// - 追跡者が「見ている」という恐怖を表現
/// - ランダムな瞬きで生物感を演出
/// - 赤いパルスグローで危険・死を連想させる
class EyeIcon extends StatefulWidget {
  const EyeIcon({super.key});

  @override
  State<EyeIcon> createState() => _EyeIconState();
}

class _EyeIconState extends State<EyeIcon> with TickerProviderStateMixin {
  // パルスグローアニメーション（無限ループ）
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // 瞬きアニメーション
  late AnimationController _blinkController;
  late Animation<double> _blinkScale;
  late Animation<double> _blinkOpacity;

  Timer? _blinkTimer;
  final _random = Random();

  @override
  void initState() {
    super.initState();

    // パルスグロー: 2秒で blur 30 → 40 を無限ループ
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 30.0, end: 40.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // 瞬き: scale 1.0 → 0.95, opacity 1.0 → 0.5
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _blinkScale = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );
    _blinkOpacity = Tween<double>(begin: 1.0, end: 0.5).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );

    _scheduleBlink();
  }

  /// 4〜10秒のランダム間隔で瞬きをスケジュール
  void _scheduleBlink() {
    final intervalSec = 4 + _random.nextInt(7); // 4〜10秒
    _blinkTimer = Timer(Duration(seconds: intervalSec), () {
      if (!mounted) return;
      _blinkController.forward().then((_) {
        if (mounted) {
          _blinkController.reverse().then((_) {
            if (mounted) _scheduleBlink();
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _pulseController.dispose();
    _blinkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseController, _blinkController]),
      builder: (context, _) {
        return ScaleTransition(
          scale: _blinkScale,
          child: Opacity(
            opacity: _blinkOpacity.value,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black,
                border: Border.all(
                  color: const Color(0xFFEF4444), // 赤ボーダー
                  width: 4.0,
                ),
                boxShadow: [
                  // 赤い外側パルスグロー
                  BoxShadow(
                    color: const Color(0x99EF4444),
                    blurRadius: _pulseAnim.value,
                  ),
                  // 内側の暗い赤グロー
                  BoxShadow(
                    color: const Color(0x337F1D1D),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.remove_red_eye,
                  size: 48,
                  color: Color(0xFFEF4444),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
