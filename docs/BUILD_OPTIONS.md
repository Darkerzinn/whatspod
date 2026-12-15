# Build do WhatsPod nativo

## Alvo e ferramentas

O iPod touch 5 usa armv7 e iOS 9. O pacote Cydia adequado é um `.deb` rootful criado com Theos; IPA assinada para App Store não é compatível com esse alvo. O app é UIKit/Objective-C nativo e não incorpora WebView.

## Compilar a versão pública

Com Theos e SDK `iPhoneOS16.5.sdk` configurados:

```sh
export THEOS="$HOME/theos"
export PATH="$THEOS/toolchain/linux/iphone/bin:$PATH"
cd native
make package FINALPACKAGE=1
```

O Makefile compila armv7 com deployment iOS 9.0. A validação de tela cheia roda durante o stage e no `.deb`. Para a release, `native/control` usa a versão Debian `0.3.0`.

## Cuidado com releases

A compilação 0.3.0 foi validada para armv7/iOS 9 e publicada no feed Cydia. A instalação e o uso em iPod touch 5 real ainda precisam de validação física. O backend permanece no computador configurado pelo usuário. Consulte [README nativo](../native/README.md) e [compatibilidade](IPOD_COMPATIBILITY.md).
