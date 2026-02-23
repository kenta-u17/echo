import 'package:flutter/material.dart';
import '../../constants/echo_text_styles.dart';

/// フッターセクション
/// 「画面をタップして波紋を」のヒントを点滅表示
class FooterSection extends StatefulWidget {
  const FooterSection({super.key});

  @override
  State<FooterSection> createState() => _FooterSectionState();
}

class _FooterSectionState extends State<FooterSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: FadeTransition(
        opacity: _opacity,
        child: const Text(
          '画面をタップして波紋を',
          style: EchoTextStyles.footer,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
