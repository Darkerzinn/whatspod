# WhatsPod

Cliente leve para usar o WhatsApp pelo backend local do projeto. O servidor Node.js/Baileys fornece a API; no iPod touch 5, o cliente é um app Objective-C/UIKit nativo, sem WebView.

> **Atenção:** Baileys é uma integração não oficial, não afiliada nem endossada pela Meta/WhatsApp. O uso pode desconectar ou bloquear uma conta e processa mensagens privadas no computador escolhido. Use somente sua própria conta. Veja [segurança](docs/SECURITY.md).

## WhatsPod 0.4.0

O cliente nativo adiciona um menu de anexos para escolher fotos e vídeos, capturar com a câmera frontal, recortar e pré-visualizar antes de enviar, escrever legenda, anexar música/áudio e selecionar documentos PDF/TXT/ZIP. MOV é convertido para MP4 quando possível; o limite de upload é 12 MiB por arquivo.

O app continua com UIKit em tela cheia para armv7/iOS 9, mensagens, notas de voz, filtros de conversas, avatares e preferências de tela. Consulte [recursos e limites](docs/FEATURES.md), [compatibilidade](docs/IPOD_COMPATIBILITY.md) e [instruções nativas](native/README.md).

### Compatibilidade do backend para imagens enviadas

A rota `POST /api/media/upload` deve preservar `id` (ID da mensagem do WhatsApp) e retornar também `mediaId`, um identificador SHA-256 hexadecimal estável. Com esse campo, o app associa a foto enviada ao balão da conversa. A implementação compatível está no código-fonte deste repositório. Com um backend antigo, o envio ainda pode ser aceito, mas a foto aparece como ação **Baixar imagem**, em vez de entrar imediatamente no balão.

O backend permanece no computador escolhido pelo usuário. O pacote Cydia instala somente o cliente; esta publicação não hospeda nem migra o servidor e não altera um túnel já existente. Para configurar o servidor, veja [instalação](docs/INSTALLATION.md).

## Instalar pelo Cydia

Adicione `https://darkerzinn.github.io/whatspod/cydia/`, atualize as fontes e instale **WhatsPod 0.4.0**. As versões anteriores continuam no feed. O pacote exige iPod touch/iPhone armv7 com jailbreak rootful e iOS 9.0 ou posterior. Veja [instruções da fonte](docs/CYDIA.md).

## Executar o backend

Requer Node.js 20 ou superior. No computador que já executa o servidor:

```sh
npm install
npm start
```

O padrão é `127.0.0.1:8080`. Para acesso pelo iPod, use a conexão HTTPS já configurada e informe no app o endereço do servidor e a senha do painel. Leia [instalação e conexão](docs/INSTALLATION.md); não exponha uma porta sem autenticação e TLS.

## Testes

```sh
npm test
```

Os 22 testes automatizados cobrem autenticação/API, anexos aceitos e rejeitados, retorno `mediaId`, SQLite, mídia recebida, regressões do fluxo UIKit e compatibilidade do frontend legado. A build 0.4.0 foi compilada para armv7 e passou na validação de tela cheia/iOS 9. A instalação e o uso em um iPod físico ainda precisam ser verificados no aparelho; veja [testes](docs/TESTING.md).
