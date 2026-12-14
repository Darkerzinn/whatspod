# Funcionalidades e limitações — v0.1.0

## Implementadas no código

- Login local e sessão de navegador.
- Início/estado/QR/logout de sessão Baileys; QR convertido em imagem somente para operador autenticado.
- Reconexão com atraso progressivo e persistência cifrada de credenciais e chaves.
- Conversas persistidas em SQLite; eventos de mensagens recebidas, mensagens enviadas, histórico paginado e recibos básicos.
- Envio e recebimento de texto; pesquisa simples em conversas.
- Envio de mídia por upload local (imagem, vídeo, áudio e documento) através do backend, com validação e limite.
- WebSocket autenticado e consulta periódica de eventos como fallback.
- Endpoints de chamada explicitamente respondem como não implementados neste MVP.

## Ainda não implementadas

- Sincronização completa/garantida do histórico antigo, busca dentro do histórico, respostas/encaminhamentos/exclusões e gestão real de contatos.
- Download e armazenamento de mídia recebida, galeria, miniaturas ou player dedicado.
- Gravação de áudio no iPod; iOS 9 não oferece MediaRecorder.
- Notificações push/web; iOS 9 não oferece a API moderna.
- Chamadas de voz/vídeo; há pacote experimental de VoIP para Baileys, mas não está integrado aqui e o Safari iOS 9 não possui WebRTC.
- Empacotamento nativo/Theos/Cydia e splash screen.
- Testes de conta real, teste físico no iPod, avaliação de memória e validação de TLS no dispositivo.

Nenhuma mensagem de conversa fictícia é adicionada pela aplicação. A lista fica vazia até conectar uma conta e receber/sincronizar mensagens.
