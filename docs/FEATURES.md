# Recursos do WhatsPod

## Recursos da versão 0.4.0

- **Anexos no app nativo:** o clipe oferece foto/vídeo da biblioteca, câmera frontal, áudio/música e documentos PDF/TXT/ZIP. A câmera e as fotos permitem prévia, recorte e legenda antes do envio.
- **Formatos e limites:** imagens JPEG, PNG, GIF e WebP; vídeo MP4; áudios comuns; PDF, TXT e ZIP. O app tenta converter MOV para MP4 quando possível. O limite é 12 MiB por arquivo.
- **Fotos enviadas no histórico:** a resposta de `POST /api/media/upload` inclui `mediaId`, chave hexadecimal SHA-256 derivada do chat e do ID da mensagem. O app guarda a imagem enviada no cache local com essa chave e a associa ao balão da conversa.
- **Backend anterior:** um servidor que responde somente `{ ok, id }` ainda pode aceitar e enviar o anexo. Sem `mediaId`, a foto enviada não fica em cache automaticamente e aparece com a ação **Baixar imagem**. Para exibição imediata, aplique a atualização da rota `/api/media/upload` descrita no código-fonte do repositório.
- **Conversas e mídia:** filtros **Todas**, **Pessoas** e **Grupos**, nomes sincronizados, avatares com iniciais como fallback, texto, áudio recebido, imagens e notas de voz permanecem disponíveis.
- **Ajustes e armazenamento:** tamanho do texto, densidade da lista e limpeza confirmada de cache continuam no app; a limpeza remove somente cópias conhecidas, não conversas, sessão ou banco de mensagens.

## Limites importantes

- **Chamadas de voz/vídeo:** não estão disponíveis; a rota atual responde `501` e esta combinação de Baileys/iOS 9 não implementa chamada de ponta a ponta.
- **Status/Stories:** não são exibidos porque a API não fornece o fluxo completo de mídia, expiração e visualizações.
- A lista de pessoas corresponde às conversas diretas sincronizadas, não à agenda completa do iPod.
- A instalação e o envio real de anexos precisam ser verificados em um iPod touch 5 físico. O build e os testes automatizados não simulam envio real à conta WhatsApp.

## Versão e distribuição

A versão pública atual é **0.4.0**. O app é UIKit nativo em tela cheia, para armv7/iOS 9.0 ou posterior. O backend continua no computador do usuário e não é instalado pelo pacote Cydia.
