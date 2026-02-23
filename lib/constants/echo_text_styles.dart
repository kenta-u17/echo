import 'package:flutter/material.dart';
import 'echo_colors.dart';

/// Echo デザインシステム テキストスタイル定義
class EchoTextStyles {
  EchoTextStyles._();

  static const title = TextStyle(
    fontFamily: 'Courier',
    fontSize: 48,
    fontWeight: FontWeight.bold,
    letterSpacing: 8.0,
    color: EchoColors.textPrimary,
    shadows: [
      Shadow(color: EchoColors.primaryGlow, blurRadius: 20),
    ],
  );

  static const titleGlitch = TextStyle(
    fontFamily: 'Courier',
    fontSize: 48,
    fontWeight: FontWeight.bold,
    letterSpacing: 8.0,
    color: Color(0xFFEF4444), // グリッチ時は赤
    shadows: [
      Shadow(color: Color(0x80EF4444), blurRadius: 20),
    ],
  );

  static const subtitle = TextStyle(
    fontSize: 12,
    letterSpacing: 3.0,
    color: EchoColors.textTertiary,
  );

  static const stageNumber = TextStyle(
    fontFamily: 'Courier',
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: EchoColors.primary,
    shadows: [
      Shadow(color: EchoColors.primaryGlow, blurRadius: 10),
    ],
  );

  static const stageNumberLocked = TextStyle(
    fontFamily: 'Courier',
    fontSize: 32,
    fontWeight: FontWeight.bold,
    color: EchoColors.locked,
  );

  static const stageName = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: EchoColors.textSecondary,
  );

  static const stageNameLocked = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    color: EchoColors.textDisabled,
  );

  static const stageSubtitle = TextStyle(
    fontFamily: 'Courier',
    fontSize: 12,
    color: EchoColors.textTertiary,
  );

  static const stageSubtitleLocked = TextStyle(
    fontFamily: 'Courier',
    fontSize: 12,
    color: EchoColors.textDisabled,
  );

  static const footer = TextStyle(
    fontSize: 10,
    letterSpacing: 2.0,
    color: EchoColors.textDisabled,
  );
}
