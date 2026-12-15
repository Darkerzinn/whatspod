# Instalação e conexão do WhatsPod

## 1. Backend no computador existente

O WhatsPod continua usando o backend Node.js/Baileys no computador escolhido pelo usuário; o pacote Cydia instala somente o app. Requer Node.js 20 ou superior. Na raiz do projeto:

```sh
npm install
npm start
```

O backend abre em `127.0.0.1:8080`. Na primeira inicialização sem `APP_PASSWORD`, uma senha aleatória é criada em `.first-run-password`; depois defina uma senha forte em `.env` para manter o acesso. A sessão WhatsApp só começa quando o operador escolhe iniciar o pareamento.

Se a API já está acessível pelo túnel HTTPS existente, mantenha a configuração atual. Esta release não troca o host, não publica um servidor e não altera o túnel.

## 2. Compatibilidade para fotos enviadas

O endpoint `POST /api/media/upload` recebe `chatId`, `caption` (opcional), o arquivo `file` e, para nota de voz, `voiceNote=true`. O servidor mantém autenticação e validação de origem, aceita um arquivo por vez, limita o upload a 12 MiB e remove o temporário depois do envio.

Para a foto enviada aparecer imediatamente no balão, a resposta precisa conter:

```json
{ "ok": true, "id": "ID da mensagem WhatsApp", "mediaId": "sha256 hexadecimal de 64 caracteres" }
```

`mediaId` é calculado como SHA-256 de `chatId + "|" + id` para imagens e áudios; para vídeo e documento, pode ser `null`. O app usa o valor para localizar a mensagem própria no histórico e colocar a imagem enviada no cache local. A implementação compatível está em `backend/src/api/application.js`, com testes em `tests/backend.test.js`.

Um backend anterior que responde somente `{ "ok": true, "id": ... }` ainda pode concluir o envio do anexo, mas a imagem pode aparecer com a opção **Baixar imagem** em vez de ser exibida de imediato. Atualize a cópia do backend que roda no computador antes de depender da exibição automática.

## 3. Instalar o app no iPod

No Cydia, adicione a fonte `https://darkerzinn.github.io/whatspod/cydia/`, atualize as fontes e instale **WhatsPod 0.4.0**. O pacote é destinado a armv7, jailbreak rootful e iOS 9.0 ou posterior; não instala Node.js nem o backend. Se preferir, baixe o `.deb` pela [página do projeto](https://darkerzinn.github.io/whatspod/).

## 4. Conectar e parear

1. Abra o WhatsPod e informe o endereço HTTPS do servidor e a senha do painel.
2. Toque em **Iniciar vinculação** e aguarde o QR.
3. No telefone principal, abra WhatsApp → **Dispositivos conectados** → **Conectar dispositivo** e escaneie o QR.
4. Quando o app carregar as conversas, abra um chat. Para anexos, toque no clipe, selecione a mídia, confira a prévia/legenda e toque em **Enviar**.

Use um certificado aceito pelo iOS 9 e restrinja o acesso ao servidor. O QR deve ser tratado como credencial de pareamento; não o compartilhe. Leia também [segurança](SECURITY.md) e [compatibilidade](IPOD_COMPATIBILITY.md).
