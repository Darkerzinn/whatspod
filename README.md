# WhatsPod

MVP cliente-servidor para mensagens do WhatsApp. O backend Node.js conecta por Baileys, guarda conversas em SQLite e entrega eventos por WebSocket para a interface web. O app para iPod touch usa telas UIKit nativas e consulta o backend por HTTPS.

> **Atenção:** Baileys é uma integração não oficial, não afiliada nem endossada pela Meta/WhatsApp. O uso pode causar desconexões ou bloqueio da conta e envolve tratamento local de mensagens privadas. Use apenas em conta própria, sem spam ou automação em massa. Consulte [docs/SECURITY.md](docs/SECURITY.md).

## Requisitos

- Node.js 20 ou superior no computador que executará o backend.
- FFmpeg no PATH do computador servidor para converter áudios recebidos Ogg/Opus em M4A e imagens WebP em JPEG.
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
- Lista de conversas e histórico local paginado; nomes de contatos/grupos quando sincronizados, além de envio/recebimento de texto.
- Reprodução de áudios recebidos e download de imagens recebidas na interface UIKit; o servidor baixa a mídia sob demanda e converte Ogg/Opus para M4A e WebP para JPEG.
- O envio de texto aguarda até 60 segundos no servidor; se não houver confirmação, a interface informa que o resultado pode ser incerto e orienta conferir a conversa antes de tentar novamente.
- Upload de imagem, vídeo, áudio ou documento está disponível na interface web; a interface UIKit grava e envia notas de voz, mas ainda não seleciona imagens/vídeos da biblioteca.
- Banco SQLite local; credenciais Baileys cifradas com AES-256-GCM e fora da API.
- Interface UIKit nativa para login, QR, conversas e mensagens no iPod touch 5.
- A interface web usa WebSocket com fallback de consulta; o cliente UIKit usa a API HTTPS e consulta periódica de eventos.

As funções não prontas e as limitações do iOS 9 estão listadas em [docs/FEATURES.md](docs/FEATURES.md) e [docs/IPOD_COMPATIBILITY.md](docs/IPOD_COMPATIBILITY.md). A decisão sobre IPA e pacote Theos está em [docs/BUILD_OPTIONS.md](docs/BUILD_OPTIONS.md).

O pacote 0.2.6 é distribuído no Cydia. Esta release reorganiza a conversa, permite baixar e exibir imagens recebidas e gravar/enviar notas de voz; o backend atualizado continua sendo executado separadamente no computador do usuário, acessível pelo iPod via HTTPS ou pelo túnel local já configurado. A instalação e os fluxos reais ainda precisam ser validados em um iPod físico. Veja [instruções e limites de build](native/README.md) e [a fonte Cydia](docs/CYDIA.md).

O repositório Cydia e as instruções para sua publicação estão em [docs/CYDIA.md](docs/CYDIA.md). Instalar o pacote não instala nem inicia o backend: ele precisa ser configurado separadamente em outro computador.

## Testes

```sh
npm test
```

Os 18 testes automatizados cobrem autenticação/API, timeout, migração SQLite, contatos e busca, persistência e download de áudio/imagem, fluxo nativo de gravação e exibição de imagem, além da base ES5 do frontend. Todos passaram na validação desta release. Pareamento, tráfego real, desempenho no iPod e instalação no jailbreak ainda exigem validação manual com conta e aparelho; veja [docs/TESTING.md](docs/TESTING.md).
