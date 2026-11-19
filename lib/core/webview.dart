import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

/// Cria o WebViewController do app.
/// No iPhone: vídeos do site tocam dentro da página (não abrem em tela cheia)
/// e só começam se a cliente tocar neles.
WebViewController criarWebView() {
  PlatformWebViewControllerCreationParams params =
      const PlatformWebViewControllerCreationParams();
  if (WebViewPlatform.instance is WebKitWebViewPlatform) {
    params = WebKitWebViewControllerCreationParams(
      allowsInlineMediaPlayback: true,
      mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{
        PlaybackMediaTypes.audio,
        PlaybackMediaTypes.video,
      },
    );
  }
  return WebViewController.fromPlatformCreationParams(params);
}