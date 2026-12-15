# Build do WhatsPod nativo

## Alvo e ferramentas

O iPod touch 5 usa armv7 e iOS 9. O pacote Cydia é um `.deb` rootful criado com Theos; IPA de App Store não é compatível com esse alvo. O app é UIKit/Objective-C nativo e não incorpora WebView.

## Compilar a versão pública 0.4.0

Com Theos e o SDK `iPhoneOS16.5.sdk` configurados:

```sh
export THEOS="$HOME/theos"
export PATH="$THEOS/toolchain/linux/iphone/bin:$PATH"
cd native
make package FINALPACKAGE=1
```

O Makefile compila armv7 com deployment iOS 9.0. A validação de tela cheia roda no stage e no `.deb`, verificando `Info.plist`, `UILaunchImages` e os PNGs de 640 × 1136 / 1136 × 640 px. A versão estável é definida em `native/control` e em `Info.plist` como `0.4.0`.

## Distribuição

O pacote final é `native/packages/com.sixxdesign.ipodwhatsapp_0.4.0_iphoneos-arm.deb`. Não publique builds marcadas `~local`. O feed do Cydia é gerado em `docs/cydia/` e mantém os pacotes de versões anteriores. O backend permanece no computador do usuário; compilar ou instalar o `.deb` não inicia nem hospeda o servidor.

A validação automatizada não substitui a instalação em iPod touch 5 real. Consulte [testes](TESTING.md), [README nativo](../native/README.md) e [compatibilidade](IPOD_COMPATIBILITY.md).
