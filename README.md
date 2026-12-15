# WhatsPod

MVP cliente-servidor para mensagens do WhatsApp. O backend Node.js conecta por Baileys, guarda conversas em SQLite e entrega eventos por WebSocket para a interface web. O app para iPod touch usa telas UIKit nativas e consulta o backend por HTTPS.

> **Atenção:** Baileys é uma integração não oficial, não afiliada nem endossada pela Meta/WhatsApp. O uso pode causar desconexões ou bloqueio da conta e envolve tratamento local de mensagens privadas. Use apenas em conta própria, sem spam ou automação em massa. Consulte [docs/SECURITY.md](docs/SECURITY.md).

## Requisitos

- Node.js 20 ou superior no computador que executará o backend.
- O iPod touch 5 precisa conseguir acessar o servidor pela rede local.
- Para uso em outro dispositivo, configure HTTPS e uma senha antes de expor a rede; veja [docs/INSTALLATION.md](docs/INSTALLATION.md).

## Instalar e iniciar

```sh
npm install
npm start
```

O servidor escuta em `127.0.0.1:8080` por padrão. Na primeira execução, se `APP_PASSWORD` não foi definida, uma senha aleatória é gravada no arquivo local protegido `.first-run-password` (permissão somente para o usuário do processo). Use-a no login e, para configuração duradoura, defina `APP_PASSWORD` no `.env`.

## Acesso pelo iPod

O modo LAN exige `HOST=0.0.0.0`, senha explícita em `APP_PASSWORD` e HTTPS. No WhatsPod, informe o endereço HTTPS e a senha do painel. Após autenticar, inicie o pareamento e escaneie o QR com **WhatsApp → Dispositivos conectados** no telefone principal. Leia o passo a passo de [instalação](docs/INSTALLATION.md), inclusive a confiança de certificado no iOS 9.

## O que esta versão faz

- Autenticação por senha, cookie HttpOnly/SameSite, API protegida e QR privado.
- Pareamento Baileys com atualização de estado e reconexão controlada.
- Lista de conversas e histórico local paginado; envio/recebimento de texto.
- Upload de imagem, vídeo, áudio ou documento está disponível na interface web; a tela UIKit nativa ainda não oferece envio de mídia.
- Banco SQLite local; credenciais Baileys cifradas com AES-256-GCM e fora da API.
- Interface UIKit nativa para login, QR, conversas e mensagens no iPod touch 5.
- A interface web usa WebSocket com fallback de consulta; o cliente UIKit usa a API HTTPS e consulta periódica de eventos.

As funções não prontas e as limitações do iOS 9 estão listadas em [docs/FEATURES.md](docs/FEATURES.md) e [docs/IPOD_COMPATIBILITY.md](docs/IPOD_COMPATIBILITY.md). A decisão sobre IPA e pacote Theos está em [docs/BUILD_OPTIONS.md](docs/BUILD_OPTIONS.md).

O WhatsPod 0.2.5 é distribuído como `.deb` rootful para Cydia, compilado para armv7 e iOS 9.0. O cliente UIKit nativo autentica no backend/API configurado, abre as conversas se a sessão do WhatsApp já estiver conectada ou retoma/inicia o pareamento por QR; inclui menu para Início, Configurações e saídas separadas do WhatsApp e do painel. O backend Node.js/API é publicado neste repositório e deve ser executado separadamente em um computador acessível pelo iPod — nenhum serviço backend público é hospedado por esta versão. A instalação e os fluxos reais ainda precisam ser testados em um iPod físico. Veja [instruções e limites de build](native/README.md) e [a fonte Cydia](docs/CYDIA.md).

O repositório Cydia e as instruções para sua publicação estão em [docs/CYDIA.md](docs/CYDIA.md). Instalar o pacote não instala nem inicia o backend: ele precisa ser configurado separadamente em outro computador.

## Testes

```sh
npm test
```

Os testes automatizados cobrem controles básicos de autenticação/API e a base ES5 do frontend. O pareamento, tráfego real de mensagens, desempenho no iPod, mídia e instalação no jailbreak exigem validação manual com conta e aparelho; veja [docs/TESTING.md](docs/TESTING.md).
