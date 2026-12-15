# Funcionalidades e limitações

## Implementadas no backend/API

- Login local e sessão autenticada por cookie.
- Início, estado, QR e logout da sessão Baileys; o QR fica disponível apenas para operador autenticado.
- Reconexão controlada e persistência cifrada de credenciais e chaves.
- Conversas persistidas em SQLite; mensagens recebidas/enviadas, histórico paginado e recibos básicos.
- Sincronização local de nomes de contatos e grupos, com telefone/username usados como alternativas ao JID.
- Envio e recebimento de texto; pesquisa simples em conversas.
- Armazenamento local de metadados de áudio e imagem recebidos, com download sob demanda autenticado; Ogg/Opus é convertido para M4A e imagens WebP para JPEG com FFmpeg no computador servidor.
- Upload de mídia com validação de tipo e limite de tamanho; a API também aceita áudio com `voiceNote=true` para envio nativo como nota de voz.
- WebSocket autenticado para a interface web e endpoint de eventos consultável para clientes nativos.

## Implementadas no cliente UIKit para iPod

- Configuração do endereço HTTPS e login com a senha do painel.
- Após o login, a tela abre as conversas se o WhatsApp já estiver conectado; se não, retoma uma conexão em andamento ou inicia o pareamento por QR.
- Exibição e atualização do QR de pareamento; a leitura é feita no WhatsApp do telefone principal em **Dispositivos conectados**.
- Estado de conexão, lista/pesquisa de conversas, leitura de mensagens, envio de texto e atualização periódica de eventos.
- Balões de conversa reorganizados, nomes sincronizados, reprodução de áudio e download de imagens recebidas; imagens baixadas são guardadas no cache privado do app e aparecem dentro da conversa.
- Pressão longa no botão de envio inicia a gravação de áudio, mostra duração e nível/animação, permite cancelar ao deslizar para “Cancelar” e envia a gravação como nota de voz ao soltar.
- Menu nativo para Início, Configurações e saídas separadas da sessão WhatsApp e do painel.
- Splash screens e configuração `UILaunchImages` para iPod touch 5 em 640 × 1136 px (retrato) e 1136 × 640 px (paisagem), com validação executada no build e no `.deb` final.

## Ainda não implementadas no cliente UIKit

- Envio de imagens/vídeos selecionados da biblioteca, download de vídeos e miniaturas.
- Busca dentro do histórico, respostas, encaminhamentos, exclusões e gestão real de contatos.
- Notificações push e chamadas de voz/vídeo no iOS 9.

O cliente UIKit substitui a WebView no aplicativo nativo; o frontend web continua disponível para navegadores compatíveis. A versão nativa 0.2.6 está no feed Cydia. O backend/API continua sendo iniciado no computador do usuário; FFmpeg no PATH é necessário para converter WebP em JPEG e Ogg/Opus em M4A. O teste de QR, áudio e mensagens reais exige um servidor iniciado e pareamento com uma conta própria.

Nenhuma mensagem de conversa fictícia é adicionada pela aplicação. A lista fica vazia até conectar uma conta e receber/sincronizar mensagens.
