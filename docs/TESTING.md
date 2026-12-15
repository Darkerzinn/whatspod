# Testes do WhatsPod

Execute `npm test` na raiz do projeto. Os 22 testes automatizados cobrem autenticação e anti-CSRF, upload de fotos/vídeos/áudios/documentos, validação de formatos, limite e resposta `mediaId`, persistência/migração SQLite, mídia recebida e fluxos UIKit, incluindo prévia, legenda, câmera frontal, cache local da foto enviada e proteção dos streams multipart.

## Verificação em iPod touch 5

A build 0.4.0 usa armv7, deployment iOS 9.0 e layout de 320 × 568 pontos. Depois de instalar pelo Cydia em um iPod touch 5 com jailbreak, verificar:

1. Login HTTPS, pareamento QR e reconexão; confirmar que o QR não é compartilhado.
2. Nomes sincronizados, filtros **Todas/Pessoas/Grupos**, avatar ou iniciais e busca por conversa.
3. Envio e recebimento de texto, reprodução de áudio, download de imagem e gravação de nota de voz.
4. No menu de anexos, escolher foto, vídeo, áudio/música e documento; testar a câmera frontal, prévia, recorte, legenda, cancelamento e confirmação de envio.
5. Enviar uma foto com a API compatível e confirmar que ela aparece no balão sem download manual. Para isso, `/api/media/upload` deve responder `{ ok, id, mediaId }`.
6. Confirmar a validação do limite de 12 MiB e que formatos não aceitos geram uma mensagem de erro clara.
7. Alterar texto/densidade, sair/voltar e reiniciar o app; verificar retrato, paisagem e teclado aberto.
8. Consultar armazenamento, limpar o cache pela confirmação e verificar que conversas e sessão continuam.
9. Validar TLS confiável pelo iOS 9, câmera/fototeca, permissões e acesso somente pela rede/túnel já configurado.

## Limites da validação atual

Os testes automatizados não pareiam uma conta nem enviam mensagens reais. A instalação, câmera, desempenho, certificados e envio real ainda precisam ser verificados no hardware. Chamadas e Status/Stories permanecem indisponíveis conforme [recursos](FEATURES.md).
