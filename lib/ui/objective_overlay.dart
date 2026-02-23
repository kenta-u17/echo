import 'dart:async';
import 'package:flutter/material.dart';
import '../echo_game.dart';
import '../systems/stage_data.dart';

/// ゲーム中の目的表示オーバーレイ
///
/// 表示フロー：
///   1. ゲーム開始直後（1秒後）→ 中央にうっすら 3秒表示してフェードアウト
///   2. 以降 10秒ごと → ヘッダー部分に短い目的テキストを 2秒表示
///   3. 全鍵収集時 → 中央に「鍵が揃った\n出口へ向かえ」を表示（1度だけ）
///   4. 鍵不足でゴール到達時 → 中央に「鍵が足りない\n引き返せ」を表示
///
/// ホラー演出：
///   - モノスペースフォント・極低輝度・ゆっくりフェード
///   - 中央テキストはプレイヤー（白点）のやや上に重なるよう配置
class ObjectiveOverlay extends StatefulWidget {
  final StageData stageData;
  final EchoGame? game;

  const ObjectiveOverlay({
    super.key,
    required this.stageData,
    this.game,
  });

  @override
  State<ObjectiveOverlay> createState() => ObjectiveOverlayState();
}

class ObjectiveOverlayState extends State<ObjectiveOverlay>
    with TickerProviderStateMixin {
  // ─── 中央表示（初回 + イベント通知） ───
  late AnimationController _centerController;
  late Animation<double> _centerOpacity;

  // ─── ヘッダー周期表示 ───
  late AnimationController _headerController;
  late Animation<double> _headerOpacity;

  Timer? _centerTimer;
  Timer? _headerCycleTimer;
  Timer? _pollTimer;

  bool _showCenter = false;
  bool _showHeader = false;
  bool _allKeysNotified = false;
  bool _goalBlockedCooling = false;

  /// 中央表示中のテキスト（初回目的 or イベント通知）
  String _centerText = '';

  static const int _centerHoldMs = 3000;
  static const int _headerHoldMs = 2000;
  static const int _cycleIntervalSec = 10;

  @override
  void initState() {
    super.initState();

    _centerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _centerOpacity = CurvedAnimation(
      parent: _centerController,
      curve: Curves.easeInOut,
    );

    _headerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _headerOpacity = CurvedAnimation(
      parent: _headerController,
      curve: Curves.easeInOut,
    );

    // ゲーム開始 1秒後に中央表示（ステージ目的）
    _centerTimer = Timer(const Duration(seconds: 1), () {
      _showCenterText(widget.stageData.centerObjective);
    });

    // 中央表示が終わった後にヘッダー周期を開始
    _headerCycleTimer = Timer(
      const Duration(milliseconds: 7000),
      _startHeaderCycle,
    );

    // ゲーム参照がある場合はポーリング開始（200ms間隔）
    if (widget.game != null) {
      _pollTimer = Timer.periodic(
        const Duration(milliseconds: 200),
        (_) => _pollGameEvents(),
      );
    }
  }

  /// ゲームの通知フラグをポーリングしてイベント検知
  void _pollGameEvents() {
    final game = widget.game;
    if (game == null || !mounted) return;

    // 全鍵収集通知（1度だけ）
    if (game.allKeysJustCollected && !_allKeysNotified) {
      _allKeysNotified = true;
      game.allKeysJustCollected = false; // フラグをリセット
      _showCenterText('鍵が揃った\n出口へ向かえ', isEvent: true);
    }

    // 鍵不足でゴール到達通知（クールダウン付き）
    if (game.goalBlockedByKeys && !_goalBlockedCooling) {
      _goalBlockedCooling = true;
      game.goalBlockedByKeys = false; // フラグをリセット
      _showCenterText('鍵が足りない\n引き返せ', isEvent: true);

      // 5秒のクールダウン（連続表示防止）
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted) _goalBlockedCooling = false;
      });
    }
  }

  /// 中央にテキストを表示してフェードアウト
  ///
  /// [isEvent] が true の場合、進行中の中央表示を中断して即座に表示
  void _showCenterText(String text, {bool isEvent = false}) {
    if (!mounted) return;

    // イベント通知は表示中でも割り込む
    if (isEvent && _showCenter) {
      _centerController.stop();
    }

    setState(() {
      _centerText = text;
      _showCenter = true;
    });

    _centerController.forward(from: 0.0).then((_) {
      Future.delayed(const Duration(milliseconds: _centerHoldMs), () {
        if (!mounted) return;
        _centerController.reverse().then((_) {
          if (mounted) setState(() => _showCenter = false);
        });
      });
    });
  }

  void _startHeaderCycle() {
    if (!mounted) return;
    _showHeaderObjective();
    _headerCycleTimer = Timer.periodic(
      const Duration(seconds: _cycleIntervalSec),
      (_) => _showHeaderObjective(),
    );
  }

  void _showHeaderObjective() {
    if (!mounted) return;
    setState(() => _showHeader = true);
    _headerController.forward().then((_) {
      Future.delayed(const Duration(milliseconds: _headerHoldMs), () {
        if (!mounted) return;
        _headerController.reverse().then((_) {
          if (mounted) setState(() => _showHeader = false);
        });
      });
    });
  }

  @override
  void dispose() {
    _centerTimer?.cancel();
    _headerCycleTimer?.cancel();
    _pollTimer?.cancel();
    _centerController.dispose();
    _headerController.dispose();
    super.dispose();
  }

  /// イベント通知か否かでテキストカラーを切り替える
  Color _centerTextColor(String text) {
    // 全鍵収集通知: シアン（達成感）
    if (text.contains('出口へ')) return const Color(0xBB00FFFF);
    // ゴールブロック通知: 赤みがかった白（警告）
    if (text.contains('引き返せ')) return const Color(0xBBFF6B6B);
    // 通常目的: 白
    return const Color(0x99FFFFFF);
  }

  Color _centerShadowColor(String text) {
    if (text.contains('出口へ')) return const Color(0x6000FFFF);
    if (text.contains('引き返せ')) return const Color(0x60FF4444);
    return const Color(0x4000FFFF);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ─── 中央目的テキスト ───
        if (_showCenter)
          Center(
            child: FadeTransition(
              opacity: _centerOpacity,
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 140),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _centerText
                        .split('\n')
                        .map(
                          (line) => Text(
                            line,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Courier',
                              fontSize: 13,
                              letterSpacing: 2.5,
                              height: 2.0,
                              color: _centerTextColor(_centerText),
                              shadows: [
                                Shadow(
                                  color: _centerShadowColor(_centerText),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ),
          ),

        // ─── ヘッダー目的テキスト（周期表示） ───
        if (_showHeader)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: FadeTransition(
                opacity: _headerOpacity,
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 28),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 20,
                          height: 1,
                          color: const Color(0x5500FFFF),
                          margin: const EdgeInsets.only(right: 10),
                        ),
                        Text(
                          widget.stageData.headerObjective,
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontSize: 10,
                            letterSpacing: 3.0,
                            color: Color(0x88FFFFFF),
                            shadows: [
                              Shadow(
                                color: Color(0x3300FFFF),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 20,
                          height: 1,
                          color: const Color(0x5500FFFF),
                          margin: const EdgeInsets.only(left: 10),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
