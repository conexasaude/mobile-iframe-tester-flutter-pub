import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_iframe_tester/src/media_web_view.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

void main() {
  test('explica a queda do processo web do iOS', () {
    const error = WebResourceError(
      errorCode: 2,
      description: '',
      errorType: WebResourceErrorType.webContentProcessTerminated,
    );
    expect(describeLoadError(error), contains('processo web do iOS'));
  });

  test('mostra descrição e código nos outros erros', () {
    const error = WebResourceError(
      errorCode: -2,
      description: 'net::ERR_NAME_NOT_RESOLVED',
      errorType: WebResourceErrorType.hostLookup,
    );
    expect(describeLoadError(error), 'net::ERR_NAME_NOT_RESOLVED (-2)');
  });

  group('tempo limite de abertura', () {
    late _FakeWebViewPlatform platform;

    setUp(() => WebViewPlatform.instance = platform = _FakeWebViewPlatform());

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaWebView(url: Uri.parse('https://exemplo.com.br')),
        ),
      );
      await tester.pump();
    }

    testWidgets('mostra erro se a página não começa a carregar', (
      tester,
    ) async {
      await open(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(startTimeout);

      expect(find.textContaining('não começou a carregar'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('não interrompe uma página lenta que já começou', (
      tester,
    ) async {
      await open(tester);
      platform.delegate.onPageStarted!('https://exemplo.com.br');

      await tester.pump(startTimeout * 2);

      expect(find.textContaining('Erro na página'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('remove o erro se a página começa depois do limite', (
      tester,
    ) async {
      await open(tester);
      await tester.pump(startTimeout);

      platform.delegate.onPageStarted!('https://exemplo.com.br');
      await tester.pump();

      expect(find.textContaining('Erro na página'), findsNothing);
    });
  });
}

/// Plataforma que aceita todos os comandos e nunca avisa nada sozinha.
class _FakeWebViewPlatform extends WebViewPlatform {
  final delegate = _FakeNavigationDelegate();

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => _FakeController();

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => delegate;

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
    PlatformWebViewCookieManagerCreationParams params,
  ) => _FakeCookieManager();

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _FakeWebViewWidget();
}

class _FakeController
    with MockPlatformInterfaceMixin
    implements PlatformWebViewController {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeNavigationDelegate
    with MockPlatformInterfaceMixin
    implements PlatformNavigationDelegate {
  PageEventCallback? onPageStarted;

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {
    this.onPageStarted = onPageStarted;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeCookieManager
    with MockPlatformInterfaceMixin
    implements PlatformWebViewCookieManager {
  @override
  Future<bool> clearCookies() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeWebViewWidget
    with MockPlatformInterfaceMixin
    implements PlatformWebViewWidget {
  @override
  Widget build(BuildContext context) => const SizedBox();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
