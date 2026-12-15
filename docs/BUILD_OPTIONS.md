# Opções de empacotamento nativo

## Por que não usar IPA para este alvo

O WindowsIPABuilder não corresponde ao iPod touch 5: seu guia descreve alvo `arm64-apple-ios`, mínimo padrão iOS 16.5 e IPA fakesigned para LiveContainer/TrollStore, não para iOS 9. O iPod touch 5 / iOS 9 usa armv7. O repositório também não declara licença no metadado público do GitHub; por isso não foi incorporado nem usado como dependência.

## Rota escolhida: Theos + Cydia `.deb`

Como o aparelho possui jailbreak, a rota nativa adequada é um app Objective-C/UIKit com `WKWebView`, distribuído como `.deb` rootful para Cydia. O Theos alerta que SDKs/toolchains modernos podem não suportar alvos 32-bit; por isso, a combinação precisa ser validada. A instalação Linux usada aqui inclui `ld64-609` e linkou o target armv7 com sucesso. Um `.deb` não é uma IPA assinada para a App Store.

Foi executado o instalador oficial do Theos como usuário normal no Linux. O ambiente instalou o Theos, Clang 11.1, `ld64-609` e SDKs; o SDK 9.3 foi obtido do repositório oficial. O esqueleto do app foi gerado com o NIC oficial e adaptado para aceitar apenas uma URL HTTPS configurável, carregada em `WKWebView`.

### Resultado e validação

O código Objective-C foi compilado e linkado com o SDK `iPhoneOS16.5.sdk`, target `armv7` e deployment `iOS 9.0`. A tentativa inicial com SDK 9.3 compilava, mas falhava no link: o linker tratava seus stubs `.tbd` como de Simulator e não encontrava `/usr/lib/system/liblaunch.dylib` para armv7. Ao usar stubs TAPI mais novos do SDK 16.5 e apontar os headers/frameworks para o mesmo SDK, o link completou.

Foi gerado `native/packages/com.sixxdesign.ipodwhatsapp_0.2.1_iphoneos-arm.deb`, com ajuste de tela cheia para o iPod touch 5. `dpkg-deb` confirmou a arquitetura Debian `iphoneos-arm` e os arquivos em `/Applications/iPodWhatsApp.app`; o executável extraído é Mach-O armv7 e seu `LC_VERSION_MIN_IPHONEOS` registra mínimo 9.0 (SDK 16.5). O `Info.plist` declara `MinimumOSVersion` 9.0 e bundle ID `com.sixxdesign.ipodwhatsapp`. A instalação, abertura, HTTPS, pareamento Baileys e tráfego real ainda não foram testados no iPod físico.

O pacote 0.2.2 corrigiu as permissões do `Info.plist` do 0.2.1, passando a empacotar o arquivo como 644 para leitura pelo iOS. A versão 0.2.3 mantém essa permissão e usa gzip nos arquivos internos do `.deb`, para compatibilidade com dpkg/Cydia antigos que não extraem os membros zstd.

## Fontes oficiais

- [Theos — instalação Linux/Windows](https://theos.dev/docs/installation-linux)
- [Theos — plataformas suportadas e instalação como usuário normal](https://theos.dev/docs/installation)
- [Theos — templates NIC para aplicativos iOS](https://theos.dev/docs/nic)
- [Theos — deployment 32-bit e limitação de linkers modernos](https://theos.dev/docs/32-bit-deployment)
- [Theos — empacotamento](https://theos.dev/docs/packaging)
- [Repositório oficial do Theos](https://github.com/theos/theos)
- [SDK iPhoneOS 16.5 no repositório oficial Theos SDKs](https://github.com/theos/sdks/tree/master/iPhoneOS16.5.sdk)
- [SDK oficial iPhoneOS 9.3 no repositório Theos SDKs](https://github.com/theos/sdks/tree/master/iPhoneOS9.3.sdk)

## Estado da primeira entrega web

O backend Node.js e a interface ES5 continuam sendo a base funcional do projeto. As funções implementadas e testadas nessa versão estão descritas no [README](../README.md), e as limitações do Safari iOS 9 estão em [IPOD_COMPATIBILITY.md](IPOD_COMPATIBILITY.md). O wrapper nativo não substitui o backend nem amplia as funções disponíveis na interface web.
