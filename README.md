# WhatsPod

MVP cliente-servidor para experimentar mensagens reais do WhatsApp em um Safari legado. O frontend usa JavaScript ES5, CSS simples e `XMLHttpRequest`; o backend Node.js conecta por Baileys, guarda conversas em SQLite e entrega eventos por WebSocket com fallback de consulta periódica.

> **Atenção:** Baileys é uma integração não oficial, não afiliada nem endossada pela Meta/WhatsApp. O uso pode causar desconexões ou bloqueio da conta e envolve tratamento local de mensagens privadas. Use apenas em conta própria, sem spam ou automação em massa. Consulte [docs/SECURITY.md](docs/SECURITY.md).

## Requisitos

- Node.js 20 ou superior no computador que executará o backend.
- O iPod touch 5 precisa estar na mesma rede local do servidor para acessar a interface.
- Para uso em outro dispositivo, configure HTTPS e uma senha antes de expor a rede; veja [docs/INSTALLATION.md](docs/INSTALLATION.md).

## Instalar e iniciar

```sh
npm install
npm start
```

O servidor escuta em `127.0.0.1:8080` por padrão. Na primeira execução, se `APP_PASSWORD` não foi definida, uma senha aleatória é gravada no arquivo local protegido `.first-run-password` (permissão somente para o usuário do processo). Use-a no login e, para configuração duradoura, defina `APP_PASSWORD` no `.env`.

## Acesso pelo iPod

O modo LAN exige `HOST=0.0.0.0`, senha explícita em `APP_PASSWORD` e HTTPS. Acesse `https://IP-DO-COMPUTADOR:8080` pelo iPod. Leia o passo a passo de [instalação](docs/INSTALLATION.md), inclusive a confiança de certificado no iOS 9.

## O que esta versão faz

- Autenticação por senha, cookie HttpOnly/SameSite, API protegida e QR privado.
- Pareamento Baileys com atualização de estado e reconexão controlada.
- Lista de conversas e histórico local paginado; envio/recebimento de texto.
- Upload de imagem, vídeo, áudio ou documento para envio pelo servidor.
- Banco SQLite local; credenciais Baileys cifradas com AES-256-GCM e fora da API.
- Interface simples adaptável à tela de 4 polegadas.
- WebSocket nativo para eventos e consulta periódica como fallback do navegador.

As funções não prontas e as limitações do iOS 9 estão listadas em [docs/FEATURES.md](docs/FEATURES.md) e [docs/IPOD_COMPATIBILITY.md](docs/IPOD_COMPATIBILITY.md). A decisão sobre IPA e pacote Theos está em [docs/BUILD_OPTIONS.md](docs/BUILD_OPTIONS.md).

O wrapper nativo Objective-C/UIKit com `WKWebView` foi empacotado como `.deb` rootful para Cydia, validado como Mach-O armv7 com mínimo iOS 9.0 e destino `/Applications/iPodWhatsApp.app`. Veja [instruções e limites de build](native/README.md); a instalação e o pareamento ainda precisam ser testados no iPod físico.

O repositório Cydia e as instruções para sua publicação estão em [docs/CYDIA.md](docs/CYDIA.md). Instalar o pacote não instala nem inicia o backend: ele deve ser configurado separadamente em outro computador.

## Testes

```sh
npm test
```

Os testes automatizados cobrem controles básicos de autenticação/API e a base ES5 do frontend. O pareamento, tráfego real de mensagens, desempenho no iPod, mídia e instalação no jailbreak exigem validação manual com conta e aparelho; veja [docs/TESTING.md](docs/TESTING.md).
