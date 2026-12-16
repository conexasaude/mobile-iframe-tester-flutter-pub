import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'media_permissions.dart';
import 'media_web_view.dart';
import 'target_url.dart';

/// Tela do testador: switch de protocolo, campo de URL e área da WebView.
class IframeTesterPage extends StatefulWidget {
  const IframeTesterPage({
    super.key,
    this.requestPermissions = MediaPermissions.request,
    this.webViewBuilder = _buildMediaWebView,
  });

  /// Substituíveis nos testes, que não têm os plugins nativos.
  final Future<bool> Function() requestPermissions;
  final Widget Function(Key key, Uri url) webViewBuilder;

  static Widget _buildMediaWebView(Key key, Uri url) =>
      MediaWebView(key: key, url: url);

  @override
  State<IframeTesterPage> createState() => _IframeTesterPageState();
}

class _IframeTesterPageState extends State<IframeTesterPage> {
  static const _minHeight = 400.0;

  final _input = TextEditingController();
  bool _isHttps = true;
  bool _invalidUrl = false;
  Uri? _url;
  Key _webViewKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    unawaited(widget.requestPermissions());
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _open() {
    FocusScope.of(context).unfocus();
    final url = buildTargetUrl(_input.text, isHttps: _isHttps);
    setState(() {
      _invalidUrl = url == null;
      _url = url;
      // Chave nova: cada IR recria a WebView e carrega a página do zero.
      _webViewKey = UniqueKey();
    });
  }

  void _close() {
    setState(() {
      _invalidUrl = false;
      _url = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          // Com pouca altura (teclado aberto, paisagem) a tela rola em vez de
          // estourar o layout.
          builder: (context, constraints) => SingleChildScrollView(
            child: SizedBox(
              height: math.max(constraints.maxHeight, _minHeight),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    const Text(
                      'Mobile Iframe Tester',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    _buildControls(),
                    _buildUrlField(),
                    Expanded(child: _buildWebArea()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControls() {
    const active = TextStyle(color: Color(0xFF4ADE80));
    final buttonStyle = FilledButton.styleFrom(
      backgroundColor: const Color(0xFF5B5FD6),
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Switch(
              value: _isHttps,
              onChanged: (value) => setState(() => _isHttps = value),
            ),
            Text.rich(
              TextSpan(
                style: const TextStyle(
                  color: Color(0xFFCCCCCC),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
                children: [
                  TextSpan(text: 'Http', style: _isHttps ? null : active),
                  const TextSpan(text: '/'),
                  TextSpan(text: 'Https', style: _isHttps ? active : null),
                ],
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            FilledButton(
              style: buttonStyle,
              onPressed: _open,
              child: const Text('IR'),
            ),
            FilledButton(
              style: buttonStyle,
              onPressed: _close,
              child: const Text('LIMPAR'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUrlField() {
    return TextField(
      controller: _input,
      keyboardType: TextInputType.url,
      textInputAction: TextInputAction.go,
      autocorrect: false,
      enableSuggestions: false,
      onSubmitted: (_) => _open(),
      decoration: InputDecoration(
        hintText: 'Cole aqui a URL da videochamada',
        hintStyle: const TextStyle(color: Color(0xFFB8C9EC)),
        errorText: _invalidUrl ? 'URL inválida' : null,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF7A7EE5)),
        ),
      ),
    );
  }

  Widget _buildWebArea() {
    final url = _url;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF4B5563)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: url == null
            ? const Center(
                child: Text(
                  'A videochamada vai aparecer aqui.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFB7BDF3),
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            : widget.webViewBuilder(_webViewKey, url),
      ),
    );
  }
}
