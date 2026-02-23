import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:flame/game.dart';
import '../components/home/home_effect_game.dart';
import '../systems/stage_progress.dart';

/// モード選択画面（ホラー強化版）
///
/// デザインコンセプト：「不気味な選択、予測不能な恐怖」
///
/// 2つのモードカードを表示：
/// - ステージモード：5つの闇を踏破する
/// - エンドレスモード：終わりなき深淵
class ModeSelectScreen extends StatefulWidget {
  final VoidCallback onStageMode;
  final VoidCallback onEndlessMode;

  const ModeSelectScreen({
    super.key,
    required this.onStageMode,
    required this.onEndlessMode,
  });

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  late final HomeEffectGame _effectGame;
  bool _glitchActive = false;

  @override
  void initState() {
    super.initState();
    _effectGame = HomeEffectGame(
      onGlitchChanged: (active) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _glitchActive = active);
        });
      },
    );
  }

  @override
  void dispose() {
    _effectGame.pauseEngine();
    super.dispose();
  }

  /// タップ位置に波紋を追加（ホラー演出）
  void _onTap(Offset position) {
    final pos = Vector2(position.dx, position.dy);
    _effectGame.addRipple(pos);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _effectGame.addSecondaryRipple(pos);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        onPointerDown: (event) => _onTap(event.localPosition),
        child: Stack(
          children: [
            // ─── Flameエフェクト層 ───
            ExcludeSemantics(
              child: GameWidget(game: _effectGame),
            ),

            // ─── グリッチオーバーレイ ───
            if (_glitchActive)
              IgnorePointer(
                child: Container(color: const Color(0x0DEF4444)),
              ),

            // ─── 強化されたビネット（70%） ───
            IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.0,
                    colors: [
                      Colors.transparent,
                      Color(0xB3000000), // 黒/70%
                    ],
                    stops: [0.3, 1.0],
                  ),
                ),
              ),
            ),

            // ─── UI層 ───
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  // タイトル
                  _ModeSelectTitle(glitchActive: _glitchActive),
                  const SizedBox(height: 40),
                  // モードカード
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // ステージモードカード
                            HorrorModeCard(
                              mode: GameMode.stage,
                              onTap: widget.onStageMode,
                            ),
                            const SizedBox(height: 24),
                            // エンドレスモードカード
                            HorrorModeCard(
                              mode: GameMode.endless,
                              onTap: widget.onEndlessMode,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// モード選択タイトル
class _ModeSelectTitle extends StatefulWidget {
  final bool glitchActive;

  const _ModeSelectTitle({this.glitchActive = false});

  @override
  State<_ModeSelectTitle> createState() => _ModeSelectTitleState();
}

class _ModeSelectTitleState extends State<_ModeSelectTitle>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  final Random _random = Random();

  // 'ECHO' の各文字ごとのジッター（offset + color tint）
  static const _chars = ['E', 'C', 'H', 'O'];
  List<Offset> _charOffsets = List.filled(4, Offset.zero);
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
  void didUpdateWidget(_ModeSelectTitle oldWidget) {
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
    return Column(
      children: [
        // タイトル「ECHO」（グロー脈動 + グリッチ対応）
        AnimatedBuilder(
          animation: _glowAnimation,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(_chars.length, (i) {
                final offset = _charOffsets[i];
                final color = _charColors[i];
                return Transform.translate(
                  offset: widget.glitchActive ? offset : Offset.zero,
                  child: Text(
                    _chars[i],
                    style: TextStyle(
                      fontFamily: 'Courier',
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 8.0,
                      color: widget.glitchActive
                          ? (color ?? const Color(0xFFEF4444))
                          : const Color(0xFF9CA3AF),
                      shadows: [
                        Shadow(
                          color: widget.glitchActive
                              ? (color ?? const Color(0xFFEF4444))
                                  .withValues(alpha: 0.6)
                              : const Color(0xFF00FFFF).withValues(alpha: 0.6),
                          blurRadius: widget.glitchActive ? 16 : _glowAnimation.value,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            );
          },
        ),
        const SizedBox(height: 8),
        // サブタイトル
        Text(
          widget.glitchActive ? '̴モ̴ー̴ド̴選̴択' : 'MODE SELECT',
          style: TextStyle(
            fontFamily: 'Courier',
            fontSize: 12,
            letterSpacing: 4.0,
            color: const Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }
}

/// ゲームモード定義
enum GameMode {
  stage,
  endless,
}

/// ホラーモードカード
class HorrorModeCard extends StatefulWidget {
  final GameMode mode;
  final VoidCallback onTap;

  const HorrorModeCard({
    super.key,
    required this.mode,
    required this.onTap,
  });

  @override
  State<HorrorModeCard> createState() => _HorrorModeCardState();
}

class _HorrorModeCardState extends State<HorrorModeCard>
    with TickerProviderStateMixin {
  bool _isHovered = false;
  bool _isFlickering = false;
  Timer? _flickerTimer;
  late AnimationController _pulseController;
  late AnimationController _floatController;
  late AnimationController _badgePulseController;

  @override
  void initState() {
    super.initState();

    // 内側ボーダーパルス（ホバー時）
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    // 浮遊アニメーション
    final floatDuration = Duration(
      milliseconds: 4000 + Random().nextInt(500),
    );
    _floatController = AnimationController(
      duration: floatDuration,
      vsync: this,
    )..repeat(reverse: true);

    // 危険バッジパルス
    _badgePulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _startFlickerTimer();
  }

  void _startFlickerTimer() {
    final isDangerous = widget.mode == GameMode.endless;
    final minInterval = isDangerous ? 4 : 7;
    final maxInterval = isDangerous ? 10 : 15;

    _flickerTimer = Timer.periodic(
      Duration(
        seconds: minInterval + Random().nextInt(maxInterval - minInterval),
      ),
      (_) {
        if (!mounted) return;
        setState(() => _isFlickering = true);
        Future.delayed(const Duration(milliseconds: 80), () {
          if (mounted) setState(() => _isFlickering = false);
        });
      },
    );
  }

  @override
  void dispose() {
    _flickerTimer?.cancel();
    _pulseController.dispose();
    _floatController.dispose();
    _badgePulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDangerous = widget.mode == GameMode.endless;

    return AnimatedBuilder(
      animation: _floatController,
      builder: (context, child) {
        final floatOffset = (_floatController.value - 0.5) * 16; // ±8px

        return Transform.translate(
          offset: Offset(0, floatOffset),
          child: AnimatedOpacity(
            opacity: _isFlickering ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 80),
            child: MouseRegion(
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  debugPrint('🎯 Card tapped: ${widget.mode}');
                  debugPrint('🎯 Calling onTap callback...');
                  widget.onTap();
                  debugPrint('🎯 onTap callback completed');
                },
                onTapDown: (_) {
                  debugPrint('🎯 onTapDown detected');
                  setState(() => _isHovered = true);
                },
                onTapUp: (_) {
                  debugPrint('🎯 onTapUp detected');
                  setState(() => _isHovered = false);
                },
                onTapCancel: () {
                  debugPrint('🎯 onTapCancel detected');
                  setState(() => _isHovered = false);
                },
                child: _buildCard(isDangerous),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(bool isDangerous) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      constraints: const BoxConstraints(maxWidth: 400),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _isHovered
              ? (isDangerous
                  ? [const Color(0x991F0D0D), const Color(0xCC110505)]
                  : [const Color(0x660D1F1F), const Color(0x99071111)])
              : [const Color(0xCC000000), const Color(0x66111827)],
        ),
        border: Border.all(
          color: _isHovered
              ? (isDangerous ? const Color(0xFF7F1D1D) : const Color(0xFF0D4F4F))
              : const Color(0xFF111827),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: _isHovered
            ? [
                BoxShadow(
                  color: isDangerous
                      ? const Color(0x4D7F1D1D)
                      : const Color(0x4D0D4F4F),
                  blurRadius: 40,
                ),
                BoxShadow(
                  color: isDangerous
                      ? const Color(0x1A7F1D1D)
                      : const Color(0x1A0D4F4F),
                  blurRadius: 20,
                  spreadRadius: -10,
                ),
              ]
            : null,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ノイズオーバーレイ
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Opacity(
                opacity: 0.05,
                child: CustomPaint(
                  painter: _NoisePainter(),
                ),
              ),
            ),
          ),

          // 内側ボーダーパルス（ホバー時）
          if (_isHovered)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final pulseOpacity = 0.3 + _pulseController.value * 0.3;
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (isDangerous
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF00FFFF))
                            .withValues(alpha: pulseOpacity),
                        width: 2,
                      ),
                    ),
                  );
                },
              ),
            ),

          // カード内容
          Padding(
            padding: const EdgeInsets.all(24),
            child: widget.mode == GameMode.stage
                ? _buildStageContent()
                : _buildEndlessContent(),
          ),

          // 危険バッジ（エンドレスモードのみ）
          if (isDangerous)
            Positioned(
              top: -12,
              right: -12,
              child: AnimatedBuilder(
                animation: _badgePulseController,
                builder: (context, child) {
                  final badgeOpacity = 0.7 + _badgePulseController.value * 0.3;
                  return Opacity(
                    opacity: badgeOpacity,
                    child: const _DangerBadge(level: 'HIGH'),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStageContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // アイコン
        AnimatedScale(
          scale: _isHovered ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 300),
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF00FFFF).withValues(alpha: 0.1),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xCC00FFFF),
                  blurRadius: 20,
                ),
              ],
            ),
            child: const Center(
              child: Text(
                '◆',
                style: TextStyle(
                  fontSize: 24,
                  color: Color(0xFF00FFFF),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // タイトル
        Text(
          'ステージモード',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isHovered ? Colors.white : const Color(0xFF9CA3AF),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'STAGE MODE',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 2.0,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 16),
        // 説明
        const Text(
          '5つの闇を踏破せよ',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 4),
        // 警告メッセージ
        const Text(
          '前に進むほど、深い闇へ',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF4B5563),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 1,
          color: const Color(0xFF111827),
        ),
        const SizedBox(height: 16),
        // 統計
        Row(
          children: [
            const Text(
              '踏破済み',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF00FFFF),
              ),
            ),
            const Spacer(),
            Text(
              '${StageProgress.unlockedStages - 1}/5',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF00FFFF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // プログレスバー
        Container(
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(2),
          ),
          child: FractionallySizedBox(
            widthFactor: (StageProgress.unlockedStages - 1) / 5.0,
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF00FFFF),
                borderRadius: BorderRadius.circular(2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00FFFF).withValues(alpha: 0.5),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEndlessContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // アイコン
        AnimatedScale(
          scale: _isHovered ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 300),
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFEF4444).withValues(alpha: 0.1),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xCCEF4444),
                  blurRadius: 20,
                ),
              ],
            ),
            child: const Center(
              child: Text(
                '∞',
                style: TextStyle(
                  fontSize: 28,
                  color: Color(0xFFEF4444),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // タイトル
        Text(
          'エンドレスモード',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isHovered ? Colors.white : const Color(0xFF9CA3AF),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'ENDLESS MODE',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 2.0,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 16),
        // 説明
        const Text(
          '終わりなき深淵',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 4),
        // 警告メッセージ（赤）
        const Text(
          '戻ることはできない',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFFDC2626),
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 1,
          color: const Color(0xFF111827),
        ),
        const SizedBox(height: 16),
        // 統計（準備中）
        Row(
          children: [
            const Text(
              '準備中',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFFEF4444),
              ),
            ),
            const Spacer(),
            Text(
              'COMING SOON',
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF6B7280),
                letterSpacing: 2.0,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 危険バッジ（エンドレスモード専用）
class _DangerBadge extends StatelessWidget {
  final String level;

  const _DangerBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xCC7F1D1D),
        border: Border.all(
          color: const Color(0xFFEF4444),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '⚠',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFFEF4444),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            level,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFFEF4444),
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

/// ノイズペインター
class _NoisePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    final random = Random(42); // 固定シード

    for (int i = 0; i < 500; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      canvas.drawCircle(Offset(x, y), 0.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
