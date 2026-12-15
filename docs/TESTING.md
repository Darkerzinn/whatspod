# Testes do WhatsPod

Execute `npm test` na raiz do projeto. Os 20 testes cobrem autenticação e anti-CSRF, filtros de conversas, persistência/migração SQLite, imagens e áudios recebidos, entrega autenticada de avatares, limpeza restrita do cache, fluxos nativos, sintaxe ES5 e gravação/envio de nota de voz.

## Verificação no iPod touch 5

A compilação 0.3.0 usa armv7, deployment iOS 9.0 e layout de 320 × 568 pontos. Depois de instalar pelo Cydia em um iPod touch 5 com iOS 9.3.5, validar:

1. Login HTTPS, pareamento QR e reconexão; confirmar que o QR não é compartilhado.
2. Nomes sincronizados, filtro **Todas/Pessoas/Grupos**, avatar circular ou iniciais e busca por conversa.
3. Abrir chats, enviar/receber texto, tocar áudio, baixar imagem e gravar/cancelar/enviar nota de voz. Não usar mensagens/chamadas reais como teste sem autorização própria.
4. Alterar texto e densidade, sair/voltar e reiniciar o app; confirmar que as preferências são mantidas e que a conversa continua utilizável em retrato/paisagem e com teclado aberto.
5. Consultar armazenamento, confirmar os tamanhos no iPod e servidor, limpar o cache pela confirmação e verificar que conversas/sessão permanecem e imagens podem ser baixadas novamente.
6. Verificar fotos de perfil permitidas e ausência de foto: deve aparecer um avatar com iniciais, sem travar a lista.
7. Em rede local, confirmar TLS confiável pelo iOS 9, senha forte, endpoints privados e porta não exposta à internet.

## Limites da validação atual

A suíte automatizada não pareia uma conta nem envia mensagens/chamadas. A instalação e o funcionamento em hardware ainda não foram verificados. A interface de chamadas e Stories permanece indisponível conforme `FEATURES.md`; validar no iPod a instalação, memória, certificados e permissões de microfone.
