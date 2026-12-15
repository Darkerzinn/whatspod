# Aplicativo nativo WhatsPod

Este diretório contém um app Objective-C/UIKit para iPod touch. O app conversa diretamente com o backend por HTTPS usando `NSURLSession`; não carrega uma página web dentro de `WKWebView`.

A interface nativa inclui endereço e senha do servidor, estado de conexão, QR para parear o WhatsApp, lista/pesquisa de conversas e envio/recebimento de mensagens de texto. O backend Node.js continua rodando em outro computador. A interface UIKit ainda não oferece envio de mídia ou chamadas.

## Compatibilidade-alvo

- iPod touch 5 (iPod5,1), armv7.
- iOS 9.0 ou superior; deployment mínimo do binário: iOS 9.0.
- Theos para Linux e toolchain LLVM para iOS.
- Tela: 320 × 568 pontos em retrato e 568 × 320 pontos em paisagem.

## Build local

Com o Theos e o SDK `iPhoneOS16.5.sdk` instalados:

```sh
export THEOS="$HOME/theos"
export PATH="$THEOS/toolchain/linux/iphone/bin:$PATH"
cd native
make package FINALPACKAGE=1
```

O pacote é gerado em `native/packages/`. O hook do Theos executa `scripts/validate_fullscreen.py` durante o stage e sobre o `.deb` final. O build falha se faltar o registro `UILaunchImages`, se uma orientação estiver ausente, ou se os PNGs não tiverem 640 × 1136 px (retrato) e 1136 × 640 px (paisagem).

## Correção de compatibilidade de tela

A inspeção do `.deb` público 0.2.3 confirmou que aquele artefato não tinha `UILaunchImages` nem os dois PNGs de 4″ no bundle, apesar de esses recursos existirem em versões locais anteriores. Sem esse registro e os arquivos no app instalado, o iOS pode iniciar o aplicativo no enquadramento legado de 3,5″ e deixar faixas.

A versão **0.2.5** preserva a correção de tela cheia e adiciona navegação do login direto para conversas ou para o fluxo de QR, com retomada de pareamento em andamento e saídas separadas para WhatsApp e painel. O pacote é distribuído no repositório Cydia.

## Primeiro uso

1. Inicie e configure o backend conforme `docs/INSTALLATION.md`.
2. Garanta que o iPod consegue acessar o servidor pela rede e que o certificado HTTPS é confiável pelo iOS 9.
3. Abra o WhatsPod, informe a URL HTTPS e a senha do painel.
4. Após o login, o app abre as conversas de uma sessão WhatsApp conectada; caso contrário, inicia ou retoma o pareamento e mostra o QR. No telefone principal, abra **WhatsApp → Dispositivos conectados → Conectar dispositivo** e escaneie o QR mostrado no iPod.
5. Depois do pareamento, escolha uma conversa para enviar ou receber mensagens de texto.

O QR dá acesso à sessão da conta: não compartilhe a imagem. A senha do painel é usada apenas para autenticar e não é salva pelo app.

## Limites da validação

O `.deb` 0.2.5 é compilado como armv7, com mínimo iOS 9.0, e inspecionado para confirmar plist, recursos e dependências. A validação automática de tela não substitui a instalação e o teste em um iPod físico. O teste funcional de login, QR e mensagens exige o backend iniciado e uma conta WhatsApp própria pareada. A interface UIKit não implementa download de mídia recebida, envio de arquivos ou chamadas.
