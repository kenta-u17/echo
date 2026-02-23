Echo
Flutter × Flame ゲーム開発 コーディング規約（Ver1）
1. 技術スタック前提

Framework：Flutter（stable）

Game Engine：Flame

State管理：Game内管理（Provider / Riverpodは使用しない）

対象：iOS / Android

画面方向：縦固定

解像度対応：論理解像度ベース（Flameのcamera使用）

2. ディレクトリ構成（厳守）
   lib/
   ├─ main.dart
   ├─ echo_game.dart          // FlameGame本体
   │
   ├─ components/
   │  ├─ player/
   │  │  ├─ player.dart
   │  │  └─ player_movement.dart
   │  │
   │  ├─ enemy/
   │  │  ├─ enemy.dart
   │  │  └─ enemy_ai.dart
   │  │
   │  ├─ ripple/
   │  │  ├─ ripple.dart
   │  │  └─ ripple_renderer.dart
   │  │
   │  ├─ map/
   │  │  ├─ map_data.dart
   │  │  ├─ route_node.dart
   │  │  └─ wall_component.dart
   │  │
   │  └─ common/
   │     ├─ collision.dart
   │     └─ constants.dart
   │
   ├─ systems/
   │  ├─ input_system.dart
   │  ├─ audio_system.dart
   │  └─ vibration_system.dart
   │
   ├─ ui/
   │  ├─ game_over_overlay.dart
   │  └─ debug_overlay.dart
   │
   └─ utils/
   ├─ math_utils.dart
   └─ random_utils.dart

ルール

1ファイル1責務

components は「画面に存在するもの」だけ

ゲーム進行ロジックは systems/

UIは Flame外（Overlay）で管理

3. 命名規則
   クラス

UpperCamelCase

class EchoGame extends FlameGame {}
class PlayerComponent extends PositionComponent {}

ファイル

snake_case

player_movement.dart
ripple_renderer.dart

変数・関数

lowerCamelCase

double rippleRadius;
void spawnRipple();

4. Flame コンポーネント規約
   基本ルール

update() に描画ロジックを書かない

render() に状態変更を書かない

状態更新 → 描画 の分離を徹底

OK例
@override
void update(double dt) {
position += velocity * dt;
}

@override
void render(Canvas canvas) {
canvas.drawCircle(Offset.zero, radius, paint);
}

5. 入力処理ルール

Flameの Detector を使用

GestureDetector は使わない

class EchoGame extends FlameGame
with PanDetector, DoubleTapDetector {}

禁止

Component内で直接ジェスチャーを取る

onPanUpdate で直接移動量を加算

6. Ripple（波紋）実装規約

Rippleは Component として扱う

グローバルフラグ isRippleActive を持つ

波紋の寿命は時間ベースで管理

opacity = 1 - (elapsed / maxDuration);

反響処理

壁情報は MapData から取得

Ripple側がMapを参照する（逆参照禁止）

7. Enemy（赤点）規約

Enemyは常に存在し、常に更新

表示／非表示は render() 側で制御

移動は enemy_ai.dart に分離

if (!game.isRippleActive) return;

8. 衝突判定ルール

円同士の距離判定を使用

FlameのCollisionはMVPでは使わない

bool isHit(Vector2 a, Vector2 b, double r) =>
a.distanceTo(b) < r;

9. ゲーム状態管理
   ゲーム状態Enum
   enum GameState {
   playing,
   gameOver,
   }


EchoGame が唯一の状態管理者

Componentは状態を書き換えない

10. UI（Overlay）規約

ゲーム画面とは完全分離

Flame Overlayを使用

overlays.add('GameOver');

11. パフォーマンス規約

new Paint() を render() 内で作らない

Random() は使い回す

Vector2 の生成は最小限

12. コメント・ドキュメント規約
    必須コメント

複雑な数式

ホラー演出の意図

なぜそうしているか（Why）

// 波紋が完全な円にならないことで
// プレイヤーに空間の歪みを錯覚させる

13. 禁止事項（重要）

神クラス（1000行超え）

UIとゲームロジックの混在

直接 position を外部から書き換える

Component間の直接参照（Game経由のみ）

14. コーディング指針（Echoの思想）

正確さより 不安定さ

見やすさより 誤認

気持ちよさより 緊張感

ClaudeCode用メモ（そのまま貼れる）

This project is a 2D horror exploration game named "Echo",
built with Flutter and Flame.
Follow the directory structure and coding rules strictly.
Prioritize separation of concerns, performance, and horror-oriented design.