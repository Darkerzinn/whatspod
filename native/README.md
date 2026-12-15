# Aplicativo nativo WhatsPod

Este diretório contém um app Objective-C/UIKit para iPod touch. O app conversa diretamente com o backend por HTTPS usando `NSURLSession`; não carrega uma página web dentro de `WKWebView`.

A interface nativa inclui endereço e senha do servidor, estado de conexão, QR para parear o WhatsApp, lista/pesquisa de conversas e envio/recebimento de mensagens de texto. Na conversa, imagens recebidas podem ser baixadas e exibidas no próprio balão; segurar o botão de envio grava uma nota de voz, que é enviada ao soltar. O backend Node.js continua rodando em outro computador.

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

A versão **0.2.6** preserva a correção de tela cheia e acrescenta balões reorganizados, download/exibição de imagens recebidas e gravação/envio de notas de voz. O pacote está publicado no repositório Cydia. O backend precisa ser atualizado em separado e continua rodando no computador do usuário.

## Primeiro uso e conexão nativa

1. Inicie e configure o backend conforme `docs/INSTALLATION.md`.
2. Garanta que o iPod consegue acessar o servidor pela rede e que o certificado HTTPS é confiável pelo iOS 9.
3. Abra o WhatsPod, informe a URL HTTPS e a senha do painel. A senha é enviada somente no JSON de `POST /api/auth/login`; o app a limpa do campo e mantém a sessão por cookie em `NSURLSession`.
4. Após autenticar, o app consulta `GET /api/session/status`: se o WhatsApp já estiver conectado, abre as conversas; se o pareamento estiver em andamento, retoma a tela e consulta o QR; se estiver desconectado, inicia `POST /api/session/start` com `refresh=false` e abre a tela de QR sem uma etapa manual intermediária.
5. Na tela nativa, abra no telefone principal **WhatsApp → Dispositivos conectados → Conectar dispositivo** e escaneie o QR. O app indica o carregamento, consulta o QR enquanto ele é preparado e oferece **Atualizar QR** quando ele expira (aproximadamente 60 segundos) ou ocorre uma falha recuperável.
6. Escolha uma conversa para enviar ou receber texto, baixar imagens ou gravar mensagens de voz. Para voz, segure o botão circular até aparecer o indicador de gravação; solte para enviar ou deslize até **Cancelar** para descartar.

O menu hamburger das telas principais oferece **Início**, **Configurações**, **Sair da sessão do WhatsApp** e **Sair do painel**. Sair da sessão WhatsApp pede confirmação, encerra o pareamento e mantém o login do painel; sair do painel encerra apenas a autenticação local/remota, para os timers e remove o cookie deste servidor, sem desvincular o WhatsApp.

O QR dá acesso à sessão da conta: não compartilhe a imagem. A senha do painel não é salva pelo app; apenas o endereço do servidor pode permanecer nas preferências locais.

## Limites da validação

O pacote 0.2.6 foi compilado para armv7, com mínimo iOS 9.0, e passou pelas validações automatizadas de plist, recursos e tela cheia. Ainda é necessário instalar o pacote em um iPod touch 5 com iOS 9.3.5 para validar foco/pressão do botão, permissão e rota do microfone, qualidade do áudio, downloads de imagem e memória do dispositivo. O teste funcional exige o backend atualizado e uma conta WhatsApp própria pareada. Envio de imagens/vídeos da biblioteca e chamadas não estão incluídos.
