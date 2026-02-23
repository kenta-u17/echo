import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'echo_game.dart';
import 'echo_endless_game.dart';
import 'screens/mode_select_screen.dart';
import 'screens/home_screen.dart';
import 'systems/stage_data.dart';
import 'systems/stage_progress.dart';
import 'ui/game_menu_button.dart';
import 'ui/game_over_overlay.dart';
import 'ui/endless_game_over_overlay.dart';
import 'ui/objective_overlay.dart';
import 'ui/stage_clear_overlay.dart';
import 'ui/virtual_joystick.dart';
import 'ui/key_count_display.dart';
import 'constants/dev_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ステージ解放状態を永続ストレージから読み込む
  await StageProgress.initialize();
  runApp(const EchoApp());
}

/// Echoアプリケーション
class EchoApp extends StatelessWidget {
  const EchoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Echo - Horror Exploration Game',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (context) {
          return ModeSelectScreen(
            onStageMode: () {
              debugPrint('🚀 onStageMode callback triggered');
              debugPrint('🚀 Navigating to HomeScreen...');
              Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (_, _, _) {
                    debugPrint('🚀 Building HomeScreen');
                    return HomeScreen(
                      onStageTap: (context, stageId) {
                        debugPrint('🎮 Stage $stageId tapped');
                        Navigator.of(context).push(
                          PageRouteBuilder(
                            pageBuilder: (_, _, _) => GameScreen(stageId: stageId),
                            transitionsBuilder: (_, animation, _, child) {
                              return FadeTransition(opacity: animation, child: child);
                            },
                            transitionDuration: const Duration(milliseconds: 800),
                          ),
                        );
                      },
                    );
                  },
                  transitionsBuilder: (_, animation, _, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  transitionDuration: const Duration(milliseconds: 800),
                ),
              );
              debugPrint('🚀 Navigation completed');
            },
            onEndlessMode: () {
              debugPrint('🚀 onEndlessMode callback triggered');
              debugPrint('🚀 Navigating to EndlessGameScreen...');
              Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (_, _, _) => const EndlessGameScreen(),
                  transitionsBuilder: (_, animation, _, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  transitionDuration: const Duration(milliseconds: 800),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// ゲーム画面
class GameScreen extends StatefulWidget {
  final int stageId;

  const GameScreen({super.key, this.stageId = 1});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late EchoGame game;
  int gameKey = 0;

  // タップのクールダウン管理（負荷対策）
  DateTime? lastTapTime;
  static const Duration tapCooldown = Duration(milliseconds: 200);

  // 無敵モード表示用（DevConfig.isGodMode の変更を UI に反映）
  bool _godModeDisplay = false;

  // 仮想ジョイスティック管理
  Offset? joystickCenter;
  Offset? joystickDragPosition;
  bool isJoystickActive = false;

  @override
  void initState() {
    super.initState();
    game = EchoGame(currentStage: widget.stageId);
  }

  /// ゲームを再起動（同ステージ）
  void restartGame() async {
    await game.stopEnemySound();
    setState(() {
      game.overlays.remove('GameOver');
      game = EchoGame(currentStage: widget.stageId);
      gameKey++;
    });
  }

  /// 次のステージへ進む
  void goToNextStage() async {
    await game.stopEnemySound();
    // ステージクリアで次のステージを解放（永続化）
    await StageProgress.unlockNext();
    final nextStage = game.currentStage + 1;

    setState(() {
      game.overlays.remove('StageClear');
      game = EchoGame(currentStage: nextStage);
      gameKey++;
    });
  }

  /// ホーム画面へ戻る
  void goHome() async {
    await game.stopEnemySound();
    // ステージクリア経由の場合は次のステージを解放
    if (game.isStageClear) {
      await StageProgress.unlockNext();
    }
    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, _, _) => HomeScreen(
            onStageTap: (context, stageId) {
              Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (_, _, _) => GameScreen(stageId: stageId),
                  transitionsBuilder: (_, animation, _, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  transitionDuration: const Duration(milliseconds: 800),
                ),
              );
            },
          ),
          transitionsBuilder: (_, animation, _, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    }
  }

  /// タップで波紋を発生（クールダウン付き）
  void handleTap(Offset position) {
    final now = DateTime.now();
    if (lastTapTime != null && now.difference(lastTapTime!) < tapCooldown) {
      return;
    }
    lastTapTime = now;
    game.createRippleFromPlayer();
  }

  /// ジョイスティックの開始処理
  void handlePanStart(DragStartDetails details) {
    setState(() {
      joystickCenter = details.localPosition;
      joystickDragPosition = details.localPosition;
      isJoystickActive = true;
    });
  }

  /// ジョイスティックのドラッグ処理
  void handlePanUpdate(DragUpdateDetails details) {
    setState(() {
      joystickDragPosition = details.localPosition;
    });

    if (joystickCenter != null) {
      final direction = VirtualJoystick.getDirection(
        joystickCenter!,
        joystickDragPosition,
        80.0,
      );

      if (direction != null) {
        game.player.setVelocity(Vector2(direction.dx, direction.dy));
      } else {
        game.player.stop();
      }
    }
  }

  /// ジョイスティックの終了処理
  void handlePanEnd(DragEndDetails details) {
    setState(() {
      joystickCenter = null;
      joystickDragPosition = null;
      isJoystickActive = false;
    });
    game.player.stop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GestureDetector(
            onPanStart: handlePanStart,
            onPanUpdate: handlePanUpdate,
            onPanEnd: handlePanEnd,
            onTapDown: (details) => handleTap(details.localPosition),
            child: GameWidget(
              key: ValueKey(gameKey),
              game: game,
              overlayBuilderMap: {
                'GameOver': (context, game) {
                  final echoGame = game as EchoGame;
                  return GameOverOverlay(
                    stageId: echoGame.currentStage,
                    survivedTime: echoGame.survivedTime,
                    echoesUsed: echoGame.echoesUsed,
                    distanceInMeters: echoGame.distanceInMeters,
                    onRestart: restartGame,
                    onHome: goHome,
                  );
                },
                'StageClear': (context, game) {
                  final echoGame = game as EchoGame;
                  return StageClearOverlay(
                    clearedStage: echoGame.currentStage,
                    clearTime: echoGame.clearTime,
                    echoesUsed: echoGame.echoesUsed,
                    encounterCount: echoGame.encounterCount,
                    onNextStage: goToNextStage,
                    onRetry: restartGame,
                    onHome: goHome,
                  );
                },
              },
            ),
          ),
          if (isJoystickActive && joystickCenter != null)
            IgnorePointer(
              child: VirtualJoystick(
                center: joystickCenter!,
                dragPosition: joystickDragPosition,
              ),
            ),

          // ─── 目的オーバーレイ（中央初期表示 + ヘッダー周期表示） ───
          // key でステージ切替時にStateをリセットしタイマーを再起動させる
          ObjectiveOverlay(
            key: ValueKey('objective_${widget.stageId}'),
            stageData: getStageData(widget.stageId),
            game: game,
          ),

          // ─── メニューボタン（左上）＋ 鍵カウント（右上） ───
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 左上：メニュー ＋ 開発者モードの無敵トグル
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GameMenuButton(onTap: goHome),
                      if (DevConfig.isDevMode) ...[
                        const SizedBox(height: 8),
                        _GodModeToggle(
                          isActive: _godModeDisplay,
                          onToggle: () {
                            setState(() {
                              DevConfig.isGodMode = !DevConfig.isGodMode;
                              _godModeDisplay = DevConfig.isGodMode;
                            });
                          },
                        ),
                      ],
                    ],
                  ),
                  // ステージ2以降：鍵収集カウントを右上に表示
                  // ホラー演出意図：「残り○個」という焦りを視覚化
                  IgnorePointer(
                    child: KeyCountDisplay(game: game),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 無敵モードトグルボタン（開発者モード専用）
///
/// ON 時：緑の盾アイコン＋"GOD"表示
/// OFF 時：グレーの盾アイコン（半透明）
class _GodModeToggle extends StatelessWidget {
  final bool isActive;
  final VoidCallback onToggle;

  const _GodModeToggle({required this.isActive, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFF052E16).withValues(alpha: 0.85)
              : Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? const Color(0xFF22C55E) // 緑（無敵ON）
                : const Color(0xFF374151), // グレー（無敵OFF）
            width: 1.5,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.35),
                    blurRadius: 10,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shield,
              size: 14,
              color: isActive
                  ? const Color(0xFF22C55E)
                  : const Color(0xFF6B7280),
            ),
            const SizedBox(width: 4),
            Text(
              'GOD',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                color: isActive
                    ? const Color(0xFF22C55E)
                    : const Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// エンドレスモード ゲーム画面
class EndlessGameScreen extends StatefulWidget {
  const EndlessGameScreen({super.key});

  @override
  State<EndlessGameScreen> createState() => _EndlessGameScreenState();
}

class _EndlessGameScreenState extends State<EndlessGameScreen> {
  late EchoEndlessGame game;
  int gameKey = 0;

  // タップのクールダウン管理（負荷対策）
  DateTime? lastTapTime;
  static const Duration tapCooldown = Duration(milliseconds: 200);

  // 無敵モード表示用（DevConfig.isGodMode の変更を UI に反映）
  bool _godModeDisplay = false;

  // 仮想ジョイスティック管理
  Offset? joystickCenter;
  Offset? joystickDragPosition;
  bool isJoystickActive = false;

  @override
  void initState() {
    super.initState();
    game = EchoEndlessGame();
  }

  /// ゲームを再起動
  void restartGame() async {
    await game.stopEnemySound();
    setState(() {
      game.overlays.remove('GameOver');
      game = EchoEndlessGame();
      gameKey++;
    });
  }

  /// モード選択へ戻る
  void goHome() async {
    await game.stopEnemySound();
    if (mounted) {
      Navigator.of(context).pop(); // モード選択画面へ戻る
    }
  }

  /// タップで波紋を発生（クールダウン付き）
  void handleTap(Offset position) {
    final now = DateTime.now();
    if (lastTapTime != null && now.difference(lastTapTime!) < tapCooldown) {
      return;
    }
    lastTapTime = now;
    game.createRippleFromPlayer();
  }

  /// ジョイスティックの開始処理
  void handlePanStart(DragStartDetails details) {
    setState(() {
      joystickCenter = details.localPosition;
      joystickDragPosition = details.localPosition;
      isJoystickActive = true;
    });
  }

  /// ジョイスティックのドラッグ処理
  void handlePanUpdate(DragUpdateDetails details) {
    setState(() {
      joystickDragPosition = details.localPosition;
    });

    if (joystickCenter != null) {
      final direction = VirtualJoystick.getDirection(
        joystickCenter!,
        joystickDragPosition,
        80.0,
      );

      if (direction != null) {
        game.player.setVelocity(Vector2(direction.dx, direction.dy));
      } else {
        game.player.stop();
      }
    }
  }

  /// ジョイスティックの終了処理
  void handlePanEnd(DragEndDetails details) {
    setState(() {
      joystickCenter = null;
      joystickDragPosition = null;
      isJoystickActive = false;
    });
    game.player.stop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GestureDetector(
            onPanStart: handlePanStart,
            onPanUpdate: handlePanUpdate,
            onPanEnd: handlePanEnd,
            onTapDown: (details) => handleTap(details.localPosition),
            child: GameWidget(
              key: ValueKey(gameKey),
              game: game,
              overlayBuilderMap: {
                'GameOver': (context, game) {
                  final endlessGame = game as EchoEndlessGame;
                  return EndlessGameOverOverlay(
                    survivedTime: endlessGame.survivedTime,
                    score: endlessGame.score,
                    echoesUsed: endlessGame.echoesUsed,
                    distanceInMeters: endlessGame.distanceInMeters,
                    onRestart: restartGame,
                    onHome: goHome,
                  );
                },
              },
            ),
          ),

          // 仮想ジョイスティック
          if (isJoystickActive && joystickCenter != null)
            IgnorePointer(
              child: VirtualJoystick(
                center: joystickCenter!,
                dragPosition: joystickDragPosition,
              ),
            ),

          // ─── 生存時間とスコア表示（右上） ───
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 左上：メニュー ＋ 開発者モードの無敵トグル
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GameMenuButton(onTap: goHome),
                      if (DevConfig.isDevMode) ...{
                        const SizedBox(height: 8),
                        _GodModeToggle(
                          isActive: _godModeDisplay,
                          onToggle: () {
                            setState(() {
                              DevConfig.isGodMode = !DevConfig.isGodMode;
                              _godModeDisplay = DevConfig.isGodMode;
                            });
                          },
                        ),
                      },
                    ],
                  ),
                  // 右上：生存時間とスコア
                  _EndlessStats(game: game),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// エンドレスモード 生存時間とスコア表示（リアルタイム更新）
class _EndlessStats extends StatefulWidget {
  final EchoEndlessGame game;

  const _EndlessStats({required this.game});

  @override
  State<_EndlessStats> createState() => _EndlessStatsState();
}

class _EndlessStatsState extends State<_EndlessStats> {
  late Timer _updateTimer;

  @override
  void initState() {
    super.initState();
    // 100msごとに更新（滑らかな表示）
    _updateTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _updateTimer.cancel();
    super.dispose();
  }

  String _formatTime(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String _formatScore(int score) {
    final str = score.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF7F1D1D),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEF4444).withValues(alpha: 0.2),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 生存時間
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF374151).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: Color(0xFF9CA3AF),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatTime(widget.game.survivedTime),
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF9CA3AF),
                  letterSpacing: 2.0,
                  shadows: [
                    Shadow(
                      color: Color(0xFF9CA3AF),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Dot残り表示（残り○/○）
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF7F1D1D).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(
                  Icons.circle,
                  size: 16,
                  color: Color(0xFFFFD700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '残り ${widget.game.totalDots - widget.game.collectedDots}/${widget.game.totalDots}',
                style: const TextStyle(
                  fontFamily: 'Courier',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFFFD700),
                  letterSpacing: 2.0,
                  shadows: [
                    Shadow(
                      color: Color(0xFFFFD700),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
