# Funcionalidades e limitações

## Implementadas no backend/API

- Login local e sessão autenticada por cookie.
- Início, estado, QR e logout da sessão Baileys; o QR fica disponível apenas para operador autenticado.
- Reconexão controlada e persistência cifrada de credenciais e chaves.
- Conversas persistidas em SQLite; mensagens recebidas/enviadas, histórico paginado e recibos básicos.
- Envio e recebimento de texto; pesquisa simples em conversas.
- Upload local de mídia para envio a partir da interface web, com validação de tipo e limite de tamanho.
- WebSocket autenticado para a interface web e endpoint de eventos consultável para clientes nativos.

## Implementadas no cliente UIKit para iPod

- Configuração do endereço HTTPS e login com a senha do painel.
- Após o login, a tela abre as conversas se o WhatsApp já estiver conectado; se não, retoma uma conexão em andamento ou inicia o pareamento por QR.
- Exibição e atualização do QR de pareamento; a leitura é feita no WhatsApp do telefone principal em **Dispositivos conectados**.
- Estado de conexão, lista/pesquisa de conversas, leitura de mensagens, envio de texto e atualização periódica de eventos.
- Menu nativo para Início, Configurações e saídas separadas da sessão WhatsApp e do painel.
- Splash screens e configuração `UILaunchImages` para iPod touch 5 em 640 × 1136 px (retrato) e 1136 × 640 px (paisagem), com validação executada no build e no `.deb` final.

## Ainda não implementadas no cliente UIKit

- Envio de mídia, download/visualização de mídia recebida, miniaturas ou player dedicado.
- Busca dentro do histórico, respostas, encaminhamentos, exclusões e gestão real de contatos.
- Gravação de áudio, notificações push e chamadas de voz/vídeo no iOS 9.

O cliente UIKit substitui a WebView no aplicativo nativo; o frontend web continua disponível para navegadores compatíveis. A versão nativa 0.2.5 é distribuída pelo feed Cydia. O backend/API fica no repositório e deve ser iniciado em separado. O teste de QR e mensagens reais exige um servidor iniciado e pareamento com uma conta própria.

Nenhuma mensagem de conversa fictícia é adicionada pela aplicação. A lista fica vazia até conectar uma conta e receber/sincronizar mensagens.
