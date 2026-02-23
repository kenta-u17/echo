/// 開発者モード設定
///
/// 開発・デバッグ専用フラグ。
/// リリース前に isDevMode = false に戻すこと。
class DevConfig {
  DevConfig._();

  /// 開発者モード有効フラグ
  /// true の場合、ゲーム内に開発者メニューが表示される
  static const bool isDevMode = true;

  /// 無敵モード（開発者モード中にトグル可能）
  /// true の場合、敵との接触でゲームオーバーにならない
  static bool isGodMode = false;
}
