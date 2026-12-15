# Aplicativo nativo WhatsPod

Este diretório contém um app Objective-C/UIKit com `WKWebView`, empacotado como `.deb` rootful para Cydia. O app é uma camada de acesso: o backend Node.js continua rodando em outro computador e a interface web do projeto é carregada a partir dele.

## Compatibilidade-alvo

- iPod touch 5 (iPod5,1), armv7.
- iOS 9.0 ou superior; o binário foi compilado com deployment mínimo iOS 9.0.
- Theos para Linux e toolchain LLVM para iOS.

## Build

Instale o Theos como usuário normal seguindo o guia oficial: <https://theos.dev/docs/installation-linux>. O Makefile usa o SDK `iPhoneOS16.5.sdk` do repositório oficial <https://github.com/theos/sdks/tree/master/iPhoneOS16.5.sdk>; ele contém stubs armv7 que funcionaram com o linker instalado, enquanto o target continua em iOS 9.0.

Depois, na pasta `native/`:

```sh
export THEOS="$HOME/theos"
make package FINALPACKAGE=1
```

O Makefile seleciona gzip para os arquivos internos do `.deb`, mantendo compatibilidade com versões antigas do dpkg/Cydia.

O pacote `.deb` é criado em `packages/`. Este artefato é para aparelho com jailbreak/Cydia, não é uma IPA assinada para App Store. Não instale em um aparelho sem revisar o pacote e validar o backup do dispositivo.

O pacote gerado foi inspecionado com `dpkg-deb`: arquitetura Debian `iphoneos-arm`, app em `/Applications/iPodWhatsApp.app`, executável Mach-O `armv7`, e `LC_VERSION_MIN_IPHONEOS`/`MinimumOSVersion` em 9.0. Isso confirma o formato do artefato, não a execução no aparelho.

## Primeiro uso

1. Inicie o backend em um computador conforme `docs/INSTALLATION.md`.
2. Configure o backend para acesso pela rede e HTTPS.
3. Abra o app no iPod e informe a URL base, por exemplo `https://192.168.1.20:8080`.
4. Faça login e pareie o WhatsApp pela interface web.

O app rejeita URLs HTTP e URLs que embutem usuário/senha. O certificado TLS precisa ser confiável pelo iOS 9; o conjunto de autoridades certificadoras antigo do aparelho pode rejeitar cadeias modernas.

## Limites da validação

Compilar e inspecionar o `.deb` no Linux não confirma instalação, abertura da WKWebView, confiança do certificado, sessão Baileys ou mensagens reais no iPod. Esses testes ainda precisam ser feitos no aparelho físico. O wrapper não implementa chamadas, gravação de áudio ou funções adicionais além das que o backend/frontend já oferecem.
