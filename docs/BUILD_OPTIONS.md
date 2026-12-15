# Build e pacote do WhatsPod

## Destino do pacote

A distribuição para iPod touch 5 com jailbreak usa um pacote `.deb` rootful instalado pelo Cydia. O executável Objective-C/UIKit é armv7 e tem iOS 9.0 como versão mínima. A interface instalada é nativa: não carrega uma página web em `WKWebView`. O backend Node.js permanece separado e é acessado por HTTPS.

## WhatsPod 0.2.6

O pacote `docs/cydia/debs/com.sixxdesign.ipodwhatsapp_0.2.6_iphoneos-arm.deb` foi compilado com o SDK `iPhoneOS16.5.sdk`, target `armv7` e deployment `iOS 9.0`. `dpkg-deb` confirma arquitetura `iphoneos-arm`, dependência `firmware (>= 9.0)` e instalação do app em `/Applications/iPodWhatsApp.app`. O build e o `.deb` passaram pela validação das imagens de lançamento 640×1136 e 1136×640 para a tela de 4″. O `Info.plist` do app é empacotado em modo 0644, e o arquivo de dados do `.deb` usa gzip para compatibilidade com Cydia/dpkg antigos.

O app permite configurar o endpoint e a senha do servidor; após o login, abre conversas já conectadas ou inicia/retoma o pareamento. A interface baixa e exibe imagens recebidas e grava/envia notas de voz. Os 18 testes automatizados passaram; instalação, pareamento, gravação e uso funcional ainda exigem teste em um iPod físico.

## Fontes do toolchain

- [Theos — instalação Linux/Windows](https://theos.dev/docs/installation-linux)
- [Theos — deployment 32-bit e limitação de linkers modernos](https://theos.dev/docs/32-bit-deployment)
- [Theos — empacotamento](https://theos.dev/docs/packaging)
- [Theos SDKs — iPhoneOS 16.5](https://github.com/theos/sdks/tree/master/iPhoneOS16.5.sdk)

Para instruções de instalação e limitações de compatibilidade, consulte [native/README.md](../native/README.md), [docs/IPOD_COMPATIBILITY.md](IPOD_COMPATIBILITY.md) e [docs/TESTING.md](TESTING.md).
