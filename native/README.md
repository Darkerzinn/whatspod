# WhatsPod nativo — versão 0.4.0

Aplicativo Objective-C/UIKit que acessa o backend WhatsPod por HTTPS com `NSURLSession`. Não usa `WKWebView`. O backend Baileys continua executando no computador existente do usuário.

## Compatibilidade-alvo

- iPod touch 5 (iPod5,1), armv7; mínimo iOS 9.0.
- Tela de 320 × 568 pontos em retrato e 568 × 320 em paisagem.
- Theos e SDK `iPhoneOS16.5.sdk` com stubs armv7.

## Compilar o pacote 0.4.0

```sh
export THEOS="$HOME/theos"
export PATH="$THEOS/toolchain/linux/iphone/bin:$PATH"
cd native
make package FINALPACKAGE=1
```

Com `Version: 0.4.0` em `native/control`, o pacote Debian é gerado em `native/packages/`. O hook do Theos valida a versão do bundle, `UILaunchImages`, orientações e PNGs de 640 × 1136 / 1136 × 640 px.

## Funcionalidades nativas

- Pareamento QR, estado de conexão, conversas e pesquisa; pessoas e grupos podem ser filtrados.
- Nome sincronizado e avatar de perfil em cache, com iniciais como fallback.
- Envio/recebimento de texto, reprodução de áudio, download de imagens e gravação/envio de nota de voz — recursos anteriores preservados.
- Menu de anexos para fotos/vídeos, câmera frontal, música/áudio e documentos; prévia, recorte e legenda antes de enviar. MOV é convertido para MP4 quando possível; limite de 12 MiB.
- Preferências persistentes para tamanho de texto e densidade da lista, balões, faixa de conexão e barra de mensagem.
- Armazenamento com resumo local/remoto e limpeza confirmada de cache reconhecido. Conversas, credenciais, sessão e banco de mensagens são preservados.

Para que uma foto enviada apareça imediatamente no balão, o backend precisa retornar `mediaId` na resposta de `/api/media/upload`; veja [instalação](../docs/INSTALLATION.md).

## Chamadas e Status

Chamadas de voz/vídeo não estão disponíveis: o endpoint do backend responde `501`, Baileys neste projeto não fornece uma chamada completa e iOS 9 não tem WebRTC. Status/Stories também não são exibidos; a API atual não oferece o fluxo completo de mídia, expiração e visualização necessário. O app informa esses limites nas configurações em vez de simular recursos.

## Primeiro uso

Configure o backend seguindo `docs/INSTALLATION.md`, acesse-o por HTTPS confiável no iOS 9 e entre no app com a senha do painel. O app não grava a senha; mantém o cookie da sessão. Para parear, escaneie o QR em **WhatsApp → Dispositivos conectados**. No chat, segure o botão de envio para gravar voz; solte para enviar ou deslize até **Cancelar**.

## Estado

A versão pública é 0.4.0. Os 22 testes automatizados passaram e o pacote armv7/iOS 9 passou pela validação de tela cheia. A instalação, pareamento, câmera e envio real ainda precisam de validação em iPod físico; testes automatizados não enviam mensagens para uma conta WhatsApp.
