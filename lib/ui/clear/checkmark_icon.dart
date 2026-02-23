import 'dart:math' as math;
import 'package:flutter/material.dart';

/// チェックマークアイコン
///
/// アニメーションフェーズ：
///   Phase1 (0.0〜0.3s): 外円がスケールイン（easeOutBack）
///   Phase2 (0.3〜0.8s): チェック線が描画される（strokeDashOffset）
///   Phase3 (0.8s〜 ∞): パルスグロー（blurRadius 20↔40、2秒周期）
class CheckmarkIcon extends StatefulWidget {
  const CheckmarkIcon({super.key});

  @override
  State<CheckmarkIcon> createState() => _CheckmarkIconState();
}

class _CheckmarkIconState extends State<CheckmarkIcon>
    with TickerProviderStateMixin {
  late AnimationController _entryController;
  late AnimationController _pulseController;

  // Phase1: 外円スケール
  late Animation<double> _circleScale;
  // Phase2: チェック描画進捗
  late Animation<double> _checkProgress;
  // Phase3: パルスグロー
  late Animation<double> _glowRadius;

  @override
  void initState() {
    super.initState();

    // エントリーアニメーション (0.8秒で終了)
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    // Phase1: 0〜0.3s → 外円スケール
    _circleScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.0, 0.375, curve: Curves.easeOutBack),
      ),
    );

    // Phase2: 0.3〜0.8s → チェック描画
    _checkProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.375, 1.0, curve: Curves.easeOut),
      ),
    );

    // パルスグロー (無限ループ)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _glowRadius = Tween<double>(begin: 20.0, end: 40.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // 開始（0.6秒の全体遅延は親で制御）
    _entryController.forward().then((_) {
      if (mounted) _pulseController.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_entryController, _pulseController]),
      builder: (context, _) {
        return SizedBox(
          width: 96,
          height: 96,
          child: CustomPaint(
            painter: _CheckmarkPainter(
              circleScale: _circleScale.value,
              checkProgress: _checkProgress.value,
              glowRadius: _glowRadius.value,
            ),
          ),
        );
      },
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  final double circleScale;
  final double checkProgress;
  final double glowRadius;

  _CheckmarkPainter({
    required this.circleScale,
    required this.checkProgress,
    required this.glowRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 * circleScale;

    if (circleScale <= 0) return;

    // ─── 外側パルス波紋（opacity 20%） ───
    if (checkProgress >= 1.0) {
      final pulsePaint = Paint()
        ..color = const Color(0xFF00FFFF).withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawCircle(center, radius + glowRadius * 0.3, pulsePaint);
    }

    // ─── 外円（グロー付き） ───
    final circlePaint = Paint()
      ..color = const Color(0xFF00FFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowRadius * 0.5);
    canvas.drawCircle(center, radius - 2, circlePaint);

    // グロー無しの実線
    final circleSolidPaint = Paint()
      ..color = const Color(0xFF00FFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawCircle(center, radius - 2, circleSolidPaint);

    if (checkProgress <= 0) return;

    // ─── チェックマーク（パスを progress で描画） ───
    // チェックの折れ点：左下→中央下→右上
    final r = radius - 12;
    final p1 = Offset(center.dx - r * 0.4, center.dy);
    final p2 = Offset(center.dx - r * 0.05, center.dy + r * 0.35);
    final p3 = Offset(center.dx + r * 0.45, center.dy - r * 0.35);

    // セグメント1: p1→p2、セグメント2: p2→p3
    final seg1Len = _offsetDistance(p1, p2);
    final seg2Len = _offsetDistance(p2, p3);
    final totalLen = seg1Len + seg2Len;
    final drawn = checkProgress * totalLen;

    final path = Path();
    path.moveTo(p1.dx, p1.dy);

    if (drawn <= seg1Len) {
      final t = drawn / seg1Len;
      path.lineTo(p1.dx + (p2.dx - p1.dx) * t, p1.dy + (p2.dy - p1.dy) * t);
    } else {
      path.lineTo(p2.dx, p2.dy);
      final t = (drawn - seg1Len) / seg2Len;
      path.lineTo(p2.dx + (p3.dx - p2.dx) * t, p2.dy + (p3.dy - p2.dy) * t);
    }

    final checkPaint = Paint()
      ..color = const Color(0xFF00FFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowRadius * 0.3);
    canvas.drawPath(path, checkPaint);

    final checkSolidPaint = Paint()
      ..color = const Color(0xFF00FFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, checkSolidPaint);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter old) =>
      old.circleScale != circleScale ||
      old.checkProgress != checkProgress ||
      old.glowRadius != glowRadius;
}

// dart:math の使用箇所 - Offset間の距離計算に使用
double _offsetDistance(Offset a, Offset b) {
  final dx = a.dx - b.dx;
  final dy = a.dy - b.dy;
  return math.sqrt(dx * dx + dy * dy);
}
