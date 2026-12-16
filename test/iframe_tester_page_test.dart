import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_iframe_tester/src/iframe_tester_page.dart';

void main() {
  const placeholder = 'A videochamada vai aparecer aqui.';
  late int permissionRequests;

  Future<void> pumpPage(WidgetTester tester) async {
    permissionRequests = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: IframeTesterPage(
          requestPermissions: () async {
            permissionRequests++;
            return true;
          },
          webViewBuilder: (key, url) => Text('web:$url', key: key),
        ),
      ),
    );
  }

  testWidgets('pede as permissões uma vez ao abrir', (tester) async {
    await pumpPage(tester);
    expect(permissionRequests, 1);
    expect(find.text(placeholder), findsOneWidget);
  });

  testWidgets('IR abre a URL e LIMPAR limpa a área', (tester) async {
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'site.com');
    await tester.tap(find.text('IR'));
    await tester.pump();
    expect(find.text('web:https://site.com'), findsOneWidget);

    await tester.tap(find.text('LIMPAR'));
    await tester.pump();
    expect(find.text('web:https://site.com'), findsNothing);
    expect(find.text(placeholder), findsOneWidget);
  });

  testWidgets('trocar o protocolo só vale no próximo IR', (tester) async {
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'site.com');
    await tester.tap(find.text('IR'));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(find.text('web:https://site.com'), findsOneWidget);

    await tester.tap(find.text('IR'));
    await tester.pump();
    expect(find.text('web:http://site.com'), findsOneWidget);
  });

  testWidgets('cada IR recria a WebView', (tester) async {
    await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'site.com');
    await tester.tap(find.text('IR'));
    await tester.pump();
    final first = tester.widget(find.text('web:https://site.com')).key;
    await tester.tap(find.text('IR'));
    await tester.pump();
    expect(tester.widget(find.text('web:https://site.com')).key, isNot(first));
  });

  testWidgets('URL vazia mostra erro', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('IR'));
    await tester.pump();
    expect(find.text('URL inválida'), findsOneWidget);
    expect(find.text(placeholder), findsOneWidget);
  });

  testWidgets('não estoura o layout em paisagem com teclado', (tester) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    addTearDown(tester.view.reset);
    await pumpPage(tester);
    expect(tester.takeException(), isNull);
  });
}
