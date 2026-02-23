import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../components/home/home_effect_game.dart';
import '../systems/stage_progress.dart';
import '../ui/home/stage_list.dart';
import '../ui/home/footer_section.dart';

/// ホーム画面（ステージ選択）
///
/// アーキテクチャ：
///   Stack
///   ├─ GameWidget（Flameエフェクト層：波紋・グリッチ・ノイズ）
///   └─ Flutter UI層（タイトル・ステージリスト・フッター）
///
/// ゲーム画面への遷移は [onStageTap] コールバックで外部（main.dart）に委譲する
/// → HomeScreen が GameScreen を直接 import せず循環参照を回避
class HomeScreen extends StatefulWidget {
  /// ステージカードタップ時のコールバック（main.dartが提供）
  final void Function(BuildContext context, int stageId) onStageTap;

  const HomeScreen({super.key, required this.onStageTap});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeEffectGame _effectGame;
  bool _glitchActive = false;

  @override
  void initState() {
    super.initState();
    _effectGame = HomeEffectGame(
      onGlitchChanged: (active) {
        // Flameのupdate()ループからsetState()を直接呼ぶとフレーム描画中に
        // セマンティクスの親データが dirty になりアサーションエラーが発生するため
        // addPostFrameCallback で次フレーム先頭に遅延させる
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _glitchActive = active);
        });
      },
    );
  }

  @override
  void dispose() {
    // 画面遷移時にFlameのフレームタイミングコールバックを解除
    _effectGame.pauseEngine();
    super.dispose();
  }

  /// タップ位置に波紋を2重追加（ホラー演出：タップで自分の位置を知らせる行為）
  void _onTap(Offset position) {
    final pos = Vector2(position.dx, position.dy);
    _effectGame.addRipple(pos);

    // 0.1秒遅れで大きめの第2波紋
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _effectGame.addSecondaryRipple(pos);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color(0xFF9CA3AF),
          ),
          onPressed: () {
            debugPrint('🔙 Back button pressed - returning to mode select');
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          'STAGE SELECT',
          style: const TextStyle(
            fontFamily: 'Courier',
            fontSize: 16,
            letterSpacing: 4.0,
            color: Color(0xFF9CA3AF),
          ),
        ),
        centerTitle: true,
      ),
      // Listener: ジェスチャーアリーナに参加せずすべてのポインターダウンを捕捉する
      // → ステージカードのGestureDetectorがタップを処理しても波紋が必ず発生する
      body: Listener(
        onPointerDown: (event) => _onTap(event.localPosition),
        child: Stack(
          children: [
            // ─── Flameエフェクト層（波紋・グリッチ・ノイズ） ───
            // ExcludeSemantics: FlameのCanvasレンダーツリーをセマンティクス対象外にする
            // → GameWidgetの深いRenderObject再帰による parentDataDirty アサーション回避
            ExcludeSemantics(
              child: GameWidget(game: _effectGame),
            ),

          // ─── グリッチオーバーレイ（Flutter側の赤シアン色収差） ───
          if (_glitchActive)
            IgnorePointer(
              child: Container(color: const Color(0x0DEF4444)),
            ),

          // ─── Flutter UI層（ステージリスト / フッター） ───
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 16),
                Expanded(
                  child: StageList(
                    onStageTap: (stageId) =>
                        widget.onStageTap(context, stageId),
                  ),
                ),
                const FooterSection(),
              ],
            ),
          ),

          // ─── DEVボタン：ステージ解放（デバッグビルドのみ） ───
          if (kDebugMode)
            Positioned(
              bottom: 16,
              right: 16,
              child: SafeArea(
                child: GestureDetector(
                  onTap: () {
                    StageProgress.unlockNext();
                    setState(() {});
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'DEV: unlock (${StageProgress.unlockedStages}/5)',
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
        ),
      ),
    );
  }
}
