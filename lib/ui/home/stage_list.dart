import 'package:flutter/material.dart';
import '../../systems/stage_progress.dart';
import 'stage_card.dart';

/// ステージデータ定義（全5ステージ）
const List<StageData> _stages = [
  StageData(id: 1, name: '暗闇の入口',   subtitle: '最初の一歩'),
  StageData(id: 2, name: '迷宮の深淵',   subtitle: '出口は見えるか'),
  StageData(id: 3, name: '囁く回廊',     subtitle: '何かが近づく'),
  StageData(id: 4, name: '忘却の迷宮',   subtitle: '戻る道は消えた'),
  StageData(id: 5, name: '終わりの暗闇', subtitle: 'あなたは一人ではない'),
];

/// ステージリストセクション
/// 5枚のステージカードを縦スクロール可能なリストで表示
class StageList extends StatelessWidget {
  final void Function(int stageId) onStageTap;

  const StageList({super.key, required this.onStageTap});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _stages.length,
      itemBuilder: (context, index) {
        final stage = _stages[index];
        final isUnlocked = StageProgress.isUnlocked(stage.id);
        // 解放済みかつ次のステージが解放されていればクリア済み
        final isCleared =
            isUnlocked && StageProgress.isUnlocked(stage.id + 1);

        return StageCard(
          stage: stage,
          isUnlocked: isUnlocked,
          isCleared: isCleared,
          index: index,
          onTap: () => onStageTap(stage.id),
        );
      },
    );
  }
}
