# WhatsPod

MVP cliente-servidor para mensagens do WhatsApp. O backend Node.js conecta por Baileys, guarda conversas em SQLite e entrega eventos por WebSocket para a interface web. O app para iPod touch usa telas UIKit nativas e consulta o backend por HTTPS.

> **Atenção:** Baileys é uma integração não oficial, não afiliada nem endossada pela Meta/WhatsApp. O uso pode causar desconexões ou bloqueio da conta e envolve tratamento local de mensagens privadas. Use apenas em conta própria, sem spam ou automação em massa. Consulte [segurança](docs/SECURITY.md).

## WhatsPod 0.3.0

O app UIKit nativo permite filtrar conversas entre **Todas**, **Pessoas** e **Grupos**, mostra avatares com iniciais como alternativa e mantém preferências de tamanho do texto e densidade da lista. A tela de armazenamento informa o cache de mídia e permite apagar, após confirmação, somente cópias baixadas reconhecidas. Texto, áudio e imagens recebidas continuam disponíveis.

Chamadas de voz/vídeo e Status/Stories não estão disponíveis e não são simulados. A lista de pessoas vem das conversas diretas sincronizadas, não da agenda completa do iPod. Veja [recursos e limites](docs/FEATURES.md), [compatibilidade](docs/IPOD_COMPATIBILITY.md) e [testes](docs/TESTING.md).

O pacote destina-se ao iPod touch 5 (armv7), iOS 9.0 ou posterior, com jailbreak rootful. Ele instala apenas o cliente nativo; o backend precisa continuar configurado e em execução separadamente no computador servidor. Consulte [instalação](docs/INSTALLATION.md) e [build UIKit/Theos](native/README.md).

## Instalar pelo Cydia

Adicione `https://darkerzinn.github.io/whatspod/cydia/`, atualize as fontes e instale **WhatsPod**. As versões anteriores continuam no feed. Consulte [instruções da fonte](docs/CYDIA.md).

## Executar o backend

Requer Node.js 20 ou superior. No computador servidor:

```sh
npm install
npm start
```

O servidor escuta em `127.0.0.1:8080` por padrão. Para acesso remoto, configure senha e HTTPS seguindo [instalação](docs/INSTALLATION.md). No iPod, informe o endereço HTTPS e a senha do painel; para parear, escaneie o QR em **WhatsApp → Dispositivos conectados**.

## Testes

```sh
npm test
```

Os 20 testes automatizados cobrem autenticação/API, timeout, migração SQLite, filtros de conversas, avatar autenticado, limpeza de cache e regressões dos fluxos UIKit, áudio e imagens. O pareamento, desempenho, certificados e instalação ainda precisam de validação em iPod touch 5 real; veja [docs/TESTING.md](docs/TESTING.md).
