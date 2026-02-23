import 'package:flutter/material.dart';

/// Echo デザインシステム カラー定義
class EchoColors {
  EchoColors._();

  // 背景
  static const background     = Color(0xFF000000);
  static const backgroundNoise = Color(0x0DFFFFFF); // ノイズ用 5%白

  // プライマリ（シアン系）
  static const primary     = Color(0xFF00FFFF);
  static const primaryDark = Color(0xFF0D4F4F);
  static const primaryGlow = Color(0x8000FFFF); // 発光用 50%

  // テキスト
  static const textPrimary   = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFD1D5DB);
  static const textTertiary  = Color(0xFF9CA3AF);
  static const textDisabled  = Color(0xFF4B5563);

  // ステージカード
  static const cardBorder       = Color(0xFF1F4D4D);
  static const cardBorderHover  = Color(0xFF00FFFF);
  static const cardBorderLocked = Color(0xFF1F2937);
  static const cardBackground   = Color(0x80111827);
  static const cardBackgroundLocked = Color(0x4D111827);

  // エフェクト
  static const ripple      = Color(0xFF00FFFF);
  static const glitchRed   = Color(0x0DEF4444); // 5%
  static const glitchCyan  = Color(0x0D00FFFF); // 5%

  // ステータス
  static const success = Color(0xFF00FFFF);
  static const locked  = Color(0xFF4B5563);
}
