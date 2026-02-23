/// ステージごとのメタデータ
/// 目的テキストなど再利用可能なステージ情報を管理する
class StageData {
  final int id;
  final String name;

  /// ゲーム開始直後に中央表示される目的（2行まで推奨）
  final String centerObjective;

  /// ヘッダーに周期表示される短い指示（1行推奨）
  final String headerObjective;

  const StageData({
    required this.id,
    required this.name,
    required this.centerObjective,
    required this.headerObjective,
  });
}

/// 全ステージのデータ定義
/// ホラー演出：目的は曖昧・不安を煽る表現にする
const List<StageData> kStageDataList = [
  StageData(
    id: 1,
    name: '暗闇の入口',
    centerObjective: '出口を探せ\n波紋だけが道を照らす',
    headerObjective: '出口を探せ',
  ),
  StageData(
    id: 2,
    name: '反響の廊下',
    centerObjective: '鍵を３つ集めろ\n闇の奥に何かが待っている',
    headerObjective: '鍵を探せ',
  ),
  StageData(
    id: 3,
    name: '囁く回廊',
    centerObjective: '鍵を３つ集めろ\nそれは待っている',
    headerObjective: '鍵を探せ',
  ),
  StageData(
    id: 4,
    name: '忘却の迷宮',
    centerObjective: 'ここがどこか、\nもうわからない',
    headerObjective: '戻る道はない',
  ),
  StageData(
    id: 5,
    name: '終わりの暗闇',
    centerObjective: 'それはすぐそこにいる\n逃げろ',
    headerObjective: '終わりに向かえ',
  ),
];

/// ステージIDからデータを取得（存在しない場合はStage 1のデータを返す）
StageData getStageData(int stageId) {
  return kStageDataList.firstWhere(
    (s) => s.id == stageId,
    orElse: () => kStageDataList.first,
  );
}
