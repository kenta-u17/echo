import 'package:flutter/material.dart';

/// 統計カード（クリアタイム・波紋使用回数・遭遇回数）
///
/// 通常カード：シアンボーダー、値はシアン
/// 警告カード（遭遇回数 > 2）：赤ボーダー・赤値、パルスする警告アイコン
class StatCard extends StatefulWidget {
  final String icon;
  final String label;
  final String value;
  final bool isWarning;
  final Duration revealDelay;

  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.isWarning = false,
    this.revealDelay = Duration.zero,
  });

  @override
  State<StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<StatCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<double> _slideY;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideY = Tween<double>(begin: 16.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    Future.delayed(widget.revealDelay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(
            offset: Offset(0, _slideY.value),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: widget.isWarning
              ? const Color(0x1A450A0A) // ダークレッド 10%
              : const Color(0x1E111827), // グレー900 12%
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: widget.isWarning
                ? const Color(0x807F1D1D) // ダークレッド 50%
                : const Color(0xFF1F2937),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            // アイコン
            Text(widget.icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 12),
            // ラベル
            Expanded(
              child: Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  color: Color(0xFF9CA3AF),
                ),
              ),
            ),
            // 警告アイコン
            if (widget.isWarning)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: _PulseWarning(),
              ),
            // 値
            Text(
              widget.value,
              style: TextStyle(
                fontFamily: 'Courier',
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: widget.isWarning
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF00FFFF),
                shadows: [
                  Shadow(
                    color: widget.isWarning
                        ? const Color(0x80EF4444)
                        : const Color(0x8000FFFF),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// パルスする警告アイコン（ホラー演出：点滅で危機感を煽る）
class _PulseWarning extends StatefulWidget {
  const _PulseWarning();

  @override
  State<_PulseWarning> createState() => _PulseWarningState();
}

class _PulseWarningState extends State<_PulseWarning>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: const Text(
        '⚠',
        style: TextStyle(fontSize: 14, color: Color(0xFFEF4444)),
      ),
    );
  }
}
