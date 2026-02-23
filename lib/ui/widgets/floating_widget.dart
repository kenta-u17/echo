import 'package:flutter/material.dart';

/// 浮遊アニメーションラッパー
/// 子ウィジェットを上下に±distance px 揺らし続ける
class FloatingWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double distance;
  final Duration delay;

  const FloatingWidget({
    super.key,
    required this.child,
    this.duration = const Duration(seconds: 3),
    this.distance = 8.0,
    this.delay = Duration.zero,
  });

  @override
  State<FloatingWidget> createState() => _FloatingWidgetState();
}

class _FloatingWidgetState extends State<FloatingWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _animation = Tween<double>(
      begin: -widget.distance,
      end: widget.distance,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // delay後にアニメーション開始
    Future.delayed(widget.delay, () {
      if (mounted) {
        _controller.repeat(reverse: true);
      }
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
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
