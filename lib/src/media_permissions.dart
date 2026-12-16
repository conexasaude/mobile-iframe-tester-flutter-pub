import 'package:permission_handler/permission_handler.dart';

/// Pede ao sistema operacional as permissões de câmera e microfone.
class MediaPermissions {
  const MediaPermissions._();

  static const all = [Permission.camera, Permission.microphone];

  static Future<void> _lastRequest = Future.value();

  /// Retorna `true` se todas as [permissions] foram concedidas.
  ///
  /// Os pedidos são enfileirados porque o `permission_handler` falha quando dois
  /// acontecem ao mesmo tempo (ex.: o da abertura do app e o da página web).
  static Future<bool> request([List<Permission> permissions = all]) {
    final result = _lastRequest.then((_) async {
      final statuses = await permissions.request();
      return statuses.values.every((status) => status.isGranted);
    });
    _lastRequest = result.then((_) {}, onError: (_) {});
    return result;
  }
}
