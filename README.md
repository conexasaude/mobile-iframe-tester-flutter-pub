# Mobile IFrame Tester (Flutter)

> **Projeto de exemplo.** Serve para testar a videochamada (áudio e vídeo) da Conexa Saúde dentro de um app Flutter e como referência para quem vai fazer essa integração. Não é uma biblioteca nem um app de produção.
>
> Vai integrar? Leia antes [Pra você, desenvolvedor](#pra-você-desenvolvedor).

Versão Flutter do [mobile-iframe-tester-pub](https://github.com/conexasaude/mobile-iframe-tester-pub) (React Native). Você cola a URL da videochamada, toca em **IR** e ela abre em uma WebView com câmera e microfone liberados para WebRTC.

## Requisitos

- Flutter 3.50 ou mais novo (Dart 3.14)
- **Android:** JDK 21 e Android SDK 37
- **iOS:** macOS com Xcode. Não precisa de CocoaPods: o projeto usa Swift Package Manager.

## Rodando o app

```sh
flutter pub get
flutter run
```

Com mais de um aparelho conectado, escolha com `flutter run -d <id>` (veja os ids em `flutter devices`).

Para rodar em um iPhone físico, abra `ios/Runner.xcworkspace` no Xcode e selecione o seu **Team** em *Signing & Capabilities*.

## Como usar

1. Ao abrir o app, aceite os pedidos de câmera e microfone.
2. Cole a URL da videochamada no campo de texto.
   - Se a URL já tem `http://` ou `https://`, esse protocolo é usado.
   - Se não tem, o app usa o protocolo do switch (padrão: `Https`).
3. Toque em **IR**. Cada toque abre a página do zero, em uma sessão limpa.
4. Toque em **LIMPAR** para fechar a página. Isso encerra a chamada e desliga câmera e microfone.

> A web só libera câmera e microfone em um *contexto seguro*: use `https` (ou `localhost`).

### Testando um servidor local

| Onde o app roda | Endereço |
| --- | --- |
| Simulador iOS | `http://localhost:3000` |
| Emulador ou aparelho Android | Rode `adb reverse tcp:3000 tcp:3000` e use `http://localhost:3000` |
| iPhone físico | URL `https` (o IP da rede local em `http` não libera câmera e microfone) |

## Como integrar no seu app

A parte a copiar é [`lib/src/media_web_view.dart`](lib/src/media_web_view.dart), junto com [`lib/src/media_permissions.dart`](lib/src/media_permissions.dart). São três etapas.

### 1. Declarar as permissões nativas

| Plataforma | O que declarar | Onde |
| --- | --- | --- |
| Android | `INTERNET`, `CAMERA`, `RECORD_AUDIO`, `MODIFY_AUDIO_SETTINGS` | `android/app/src/main/AndroidManifest.xml` |
| iOS | `NSCameraUsageDescription`, `NSMicrophoneUsageDescription` | `ios/Runner/Info.plist` |

### 2. Pedir as permissões ao usuário

O app pede ao abrir e, se preciso, de novo quando a página chama `getUserMedia`.

### 3. Configurar a WebView

| Configuração | Plataforma | Efeito |
| --- | --- | --- |
| `onPermissionRequest` com `grant()` | Ambas | Libera câmera e microfone para a página. **Sem isso, `getUserMedia` é negado** |
| `JavaScriptMode.unrestricted` | Ambas | Executa JavaScript |
| `allowsInlineMediaPlayback: true` | iOS | Toca o vídeo na página, sem forçar tela cheia |
| `mediaTypesRequiringUserAction: {}` | iOS | Autoplay de áudio e vídeo |
| `setMediaPlaybackRequiresUserGesture(false)` | Android | Autoplay de áudio e vídeo |
| `loadRequest('about:blank')` no `dispose` | Ambas | Encerra a chamada ao fechar a tela |

### Diferença para a versão React Native

O `webview_flutter` não tem modo anônimo (`incognito`). No lugar dele, o app apaga cookies, cache e `localStorage` antes de abrir cada página. No iOS, dados em IndexedDB não são apagados.

## Pra você, desenvolvedor

Pontos de atenção para quem vai usar esta POC como base.

### Permissões

- **São duas permissões, não uma.** O usuário autoriza o app (sistema operacional) e o app autoriza a página (`onPermissionRequest`). Se faltar qualquer uma, a chamada abre sem câmera ou microfone.
- **O sistema para de perguntar depois que o usuário nega.** No iOS basta uma recusa; no Android, em geral, duas. Trate esse caso no seu app: explique o motivo e leve o usuário aos Ajustes com `openAppSettings()`, do `permission_handler`. Esta POC não faz isso.
- **Não faça dois pedidos ao mesmo tempo.** O `permission_handler` falha. Por isso o `MediaPermissions` enfileira os pedidos.
- **iOS com CocoaPods:** se o seu app ainda usa `Podfile`, habilite nele `PERMISSION_CAMERA=1` e `PERMISSION_MICROPHONE=1`, como explica o [`permission_handler`](https://pub.dev/packages/permission_handler). Sem isso, o pedido é sempre negado. Com Swift Package Manager, como aqui, basta o `Info.plist`.

### Durante a chamada

- **Não recrie a WebView.** Trocar a `key` ou tirar o widget da árvore recarrega a página e derruba a chamada. Cuidado com abas, navegação e rotação de tela.
- **Encerre a chamada ao sair da tela.** Remover o widget não garante que a câmera desligue na hora. Carregue `about:blank` no `dispose`, como no `MediaWebView`.
- **App em segundo plano não está coberto.** O sistema pode cortar câmera e microfone quando o usuário minimiza o app. Manter a chamada ativa exige configuração extra: *background modes* no iOS e *foreground service* no Android.

### Segurança

- **Libere câmera e microfone só para a Conexa.** Esta POC abre qualquer URL e libera mídia para qualquer página. No seu app, restrinja os domínios com `onNavigationRequest`.
- **Trate a URL da chamada como uma senha.** Ela pode conter um token de acesso: não grave em logs, analytics ou relatórios de erro.
- **Remova a liberação de `http`.** `android:usesCleartextTraffic` e `NSAllowsArbitraryLoadsInWebContent` existem aqui só para testes.

### Build e testes

- **Android:** o `permission_handler` 13 exige `compileSdk` 37. Veja `android/app/build.gradle.kts`.
- **Use o JDK 21 no Android.** Com o JDK 17 o build de debug funciona, mas o de release falha no lint (`NoSuchMethodError: List.removeLast()`).
- **Flutter mais antigo:** este projeto importa `package:material_ui`. Se o seu app ainda usa `package:flutter/material.dart`, troque o import ao copiar os arquivos.
- **Teste em aparelho físico.** Simulador e emulador usam câmera simulada e não mostram problemas de eco, fone Bluetooth ou rede móvel.
- **Use o simulador iOS 27.3, não o 26.2.** Em 16/12/2026, em um Mac com macOS 27.3, a sala de homologação derrubou o processo web no simulador iOS 26.2, ao abrir e ao encerrar a chamada. No iOS 27.3, a mesma sala abriu e encerrou sem queda (um teste). Ainda não testamos em iPhone físico. Veja [detalhes](#queda-da-página-no-simulador-ios).
- **Trate a queda do processo web no iOS.** Ela chega em `onWebResourceError` com o tipo `webContentProcessTerminated` e sem descrição. Avise o usuário e ofereça abrir a chamada de novo.
- **Funciona aqui e não no seu app?** Compare as permissões nativas e a configuração da WebView dos dois.

## Gerando um APK

```sh
flutter build apk --release
```

O arquivo fica em `build/app/outputs/flutter-apk/app-release.apk`. Ele é assinado com a chave de debug: serve para distribuição interna, **não para a Play Store**.

## Testes

```sh
flutter analyze
flutter test
```

Os testes cobrem a montagem da URL e a tela. Câmera, microfone e WebRTC precisam ser testados em um aparelho ou emulador.

## Solução de problemas

| Problema | Solução |
| --- | --- |
| Câmera ou microfone não funcionam | Ative as permissões nos Ajustes do aparelho e use uma URL `https` |
| Erro de versão do Java no Gradle | Aponte o `JAVA_HOME` para o JDK 21 ou rode `flutter config --jdk-dir=<caminho do JDK 21>` |
| `SDK location not found` | Defina `ANDROID_HOME` com o caminho do Android SDK |
| Inspecionar a página | No build de debug: `chrome://inspect` (Android) ou Safari → Desenvolvedor (iOS) |
| "O processo web do iOS foi encerrado" | Toque em **IR** de novo. Se repetir no simulador, veja abaixo |
| "A página não começou a carregar" | Toque em **IR** de novo. Se repetir, feche e abra o app |

### Queda da página no simulador iOS

Rode o app em um simulador com **iOS 27.3**. Para instalar essa versão, use *Xcode → Settings → Components*.

Nos relatórios do iOS 26.2, o motor de JavaScript acessa um endereço de memória cortado em 36 bits (por exemplo, `0x74305d0ea0` vira `0x4305d0ea0`). Isso indica um defeito do WebKit nesse simulador, não do app nem da página.

Se precisar usar o iOS 26.2, abra o app já instalado com o JIT do WebKit desligado:

```sh
SIMCTL_CHILD_JSC_useJIT=0 SIMCTL_CHILD___XPC_JSC_useJIT=0 xcrun simctl launch --terminate-running-process booted br.com.conexasaude.mobileIframeTester
```

Isso vale só para aquela abertura e só no simulador. A página fica mais lenta. Com `flutter run` o JIT volta a ficar ligado.

Se a queda acontecer em um iPhone físico, avise o time da Conexa e envie o relatório de *Ajustes → Privacidade e Segurança → Análise e Melhorias → Dados de Análise*, com nome iniciado por `com.apple.WebKit.WebContent`.
