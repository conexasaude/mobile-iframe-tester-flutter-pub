import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_iframe_tester/src/target_url.dart';

void main() {
  String? build(String input, {bool isHttps = true}) =>
      buildTargetUrl(input, isHttps: isHttps)?.toString();

  test('usa o protocolo do switch', () {
    expect(build('site.com/a?token=abc'), 'https://site.com/a?token=abc');
    expect(build('10.0.2.2:3000', isHttps: false), 'http://10.0.2.2:3000');
    expect(build('localhost:3000'), 'https://localhost:3000');
  });

  test('o protocolo digitado prevalece sobre o switch', () {
    expect(build('http://site.com'), 'http://site.com');
    expect(build(' https://site.com ', isHttps: false), 'https://site.com');
  });

  test('preserva token e fragmento', () {
    expect(
      build('site.com/#/sala?t=a%2Bb%3D&x=1'),
      'https://site.com/#/sala?t=a%2Bb%3D&x=1',
    );
  });

  test('rejeita entradas inválidas', () {
    expect(build(''), isNull);
    expect(build('   '), isNull);
    expect(build('https://'), isNull);
    expect(build('site.com:porta'), isNull);
  });
}
