import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'media_permissions.dart';

/// Tempo máximo para a página começar a carregar.
@visibleForTesting
const startTimeout = Duration(seconds: 15);

/// Texto do erro mostrado no lugar da página.
@visibleForTesting
String describeLoadError(WebResourceError error) {
  // iOS: o processo que roda a página caiu. O WebKit não manda descrição.
  if (error.errorType == WebResourceErrorType.webContentProcessTerminated) {
    return 'O processo web do iOS foi encerrado e a página parou.\n'
        'Toque em IR para abrir de novo.';
  }
  return '${error.description} (${error.errorCode})';
}

/// WebView configurada para videochamada: câmera e microfone liberados, vídeo
/// inline e autoplay. É a parte a copiar para o app que integra a Conexa.
///
/// Cada instância abre [url] em uma sessão limpa. Para abrir outra URL, crie o
/// widget com uma nova [key].
class MediaWebView extends StatefulWidget {
  const MediaWebView({super.key, required this.url});

  final Uri url;

  @override
  State<MediaWebView> createState() => _MediaWebViewState();
}

class _MediaWebViewState extends State<MediaWebView> {
  late final WebViewController _controller = _createController();
  bool _loading = true;
  String? _error;
  Timer? _startTimer;

  @override
  void initState() {
    super.initState();
    // iOS: se o processo web não inicia, o WebKit não avisa e nada mais chega.
    _startTimer = Timer(
      startTimeout,
      () => _update(
        loading: false,
        error:
            'A página não começou a carregar.\n'
            'Toque em IR para tentar de novo. Se repetir, feche e abra o app.',
      ),
    );
    unawaited(_open());
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    // A WebView nativa pode sobreviver ao widget até o garbage collector rodar.
    // Sair da página encerra a chamada e desliga câmera e microfone na hora.
    unawaited(_controller.loadRequest(Uri.parse('about:blank')));
    super.dispose();
  }

  WebViewController _createController() {
    final params = WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(
            // iOS: vídeo inline (sem forçar tela cheia) e autoplay.
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
          )
        : const PlatformWebViewControllerCreationParams();

    return WebViewController.fromPlatformCreationParams(
      params,
      // Sem este callback a WebView nega todo `getUserMedia` da página.
      onPermissionRequest: _onPermissionRequest,
    );
  }

  Future<void> _open() async {
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => _update(loading: true),
          onPageFinished: (_) => _update(loading: false, error: _error),
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? false) {
              _update(loading: false, error: describeLoadError(error));
            }
          },
        ),
      );

      final platform = _controller.platform;
      if (platform is AndroidWebViewController) {
        // Android: autoplay de mídia.
        await platform.setMediaPlaybackRequiresUserGesture(false);
        await AndroidWebViewController.enableDebugging(kDebugMode);
      } else if (platform is WebKitWebViewController) {
        await platform.setInspectable(kDebugMode);
      }

      // O webview_flutter não tem modo anônimo: limpa os dados antes de abrir.
      await WebViewCookieManager().clearCookies();
      await _controller.clearCache();
      await _controller.clearLocalStorage();

      if (mounted) await _controller.loadRequest(widget.url);
    } catch (error) {
      _update(loading: false, error: '$error');
    }
  }

  Future<void> _onPermissionRequest(WebViewPermissionRequest request) async {
    final permissions = <Permission>[];
    for (final type in request.types) {
      if (type == WebViewPermissionResourceType.camera) {
        permissions.add(Permission.camera);
      } else if (type == WebViewPermissionResourceType.microphone) {
        permissions.add(Permission.microphone);
      } else {
        // Só câmera e microfone são liberados.
        return request.deny();
      }
    }

    var granted = false;
    try {
      granted = await MediaPermissions.request(permissions);
    } catch (error) {
      debugPrint('Falha ao pedir permissão: $error');
    }
    await (granted ? request.grant() : request.deny());
  }

  void _update({required bool loading, String? error}) {
    _startTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _loading = loading;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Stack(
      fit: StackFit.expand,
      children: [
        WebViewWidget(
          controller: _controller,
          // A página recebe os gestos antes do scroll da tela do app.
          gestureRecognizers: {
            Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
          },
        ),
        if (error != null)
          ColoredBox(
            color: const Color(0xFF020217),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Erro na página\n$error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFFCA5A5)),
                ),
              ),
            ),
          ),
        if (_loading) const Center(child: CircularProgressIndicator()),
      ],
    );
  }
}
