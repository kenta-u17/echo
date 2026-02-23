① 壁越しに相対してしまう問題（最短距離AIの罠）
なぜ起きる？

A* で「距離最短」だけを見ると：

自分 ┃壁┃ プレイヤー


ノード的には「近い」

でも 通路が繋がっていない

→ プレイヤー視点では
「透視してる」「壁越しに張り付く」怪物に見える。

解決策：音は直線、移動は通路
音（Echo）の扱いを分ける

Echo感知：ユークリッド距離

移動経路：ナビゲーション距離（ノード距離）

Echoは聞こえる
↓
だが、どう行くかは分からない

実装イメージ
heard = distance(monster, echo) < hearRadius;

if (heard) {
targetNode = nearestReachableNode(echoPosition);
path = findPath(monsterNode, targetNode);
}


👉 Echoの位置に直接向かわないのがポイント。

さらにホラーにする小技（おすすめ）

壁越しに近い場合：

その場で止まらず

壁沿いに動く / 迂回探索

意味的には：

「すぐそこにいるのは分かる…
でも、どう回り込めばいい？」

② Echoが消えたら止まる問題
生物として不自然

捕食者は：

音が消えても

「さっきまで音があった場所」を調べる

完全停止はロボ感が出る。

解決策：記憶＋余韻
Echoは「位置」ではなく「履歴」

怪物はこう考えている：

さっき、ここで音がした

行動分岐
状況	行動
Echo中	明確に接近
Echo消失	最後の音源へ向かう
到達後	周囲を探索
新Echo	即そちらへ切り替え
状態遷移モデル（シンプル）
Idle
↓ Echo感知
Investigate（接近）
↓ Echo消失
Search（周囲探索）
↓ 新Echo
Investigate

Search 状態の動き（超重要）

半径○m以内をランダム移動

分岐点で一瞬停止

壁に向かって首振り（演出）

👉 「そこにいた」感が出る

③ 壁越し相対＋停止の合わせ技対策
絶対やらないこと

❌ Echo消えた瞬間に velocity = 0
❌ target を null にする

推奨ロジック（擬似）
if (echoActive) {
setTarget(lastHeardEchoNode);
} else {
if (!reachedLastEcho) {
continueMoving();
} else {
enterSearchMode();
}
}

④ プレイヤー体験としての改善点
良い挙動

Echoしたら

遠回りしてでも近づいてくる

Echo消しても

「消えた…？」と思ったら

背後から触れられる

悪い挙動

壁越しに赤点がピタッと止まる

完全に動かなくなる

⑤ 一言で修正指針をまとめると

怪物は音を聞くが、
地形は記憶で探る。