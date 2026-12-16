import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_iframe_tester/src/media_web_view.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
}
