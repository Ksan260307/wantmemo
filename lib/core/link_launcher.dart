import 'package:url_launcher/url_launcher.dart';

typedef LinkOpener = Future<bool> Function(Uri uri);

/// 外部リンクを開く口。
///
/// 画面から url_launcher を直接叩くとテストでプラットフォームチャネルに
/// 触れてしまうので、ここ1箇所に寄せて差し替え可能にしている。
class LinkLauncher {
  LinkLauncher._();

  static LinkOpener open = _launch;

  static Future<bool> _launch(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  /// テストで差し替えたあとに戻すため。
  static void reset() => open = _launch;
}
