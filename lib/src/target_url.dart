/// Monta a URL a abrir a partir do texto digitado e do protocolo do switch.
///
/// Se o texto já começa com `http://` ou `https://`, esse protocolo prevalece.
/// Retorna `null` quando não há uma URL http(s) válida.
Uri? buildTargetUrl(String input, {required bool isHttps}) {
  final text = input.trim();
  if (text.isEmpty) return null;

  final hasProtocol = RegExp(
    r'^https?://',
    caseSensitive: false,
  ).hasMatch(text);
  final uri = Uri.tryParse(
    hasProtocol ? text : '${isHttps ? 'https' : 'http'}://$text',
  );

  return uri == null || uri.host.isEmpty ? null : uri;
}
