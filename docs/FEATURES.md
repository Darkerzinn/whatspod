# Recursos do WhatsPod

## Recursos da versão 0.3.0

- **Contatos e grupos:** nomes sincronizados pelo Baileys aparecem na lista; os filtros **Todas**, **Pessoas** e **Grupos** separam conversas individuais e grupos já sincronizados.
- **Fotos de perfil:** o backend consulta a miniatura de perfil do contato/grupo, valida e entrega a imagem por uma rota autenticada. A tela UIKit a guarda em cache e mostra iniciais quando a foto não existe ou falha.
- **Ajustes de tela:** as configurações oferecem texto menor/padrão/maior e espaçamento compacto/padrão/amplo. As escolhas ficam no iPod e ajustam texto das mensagens, lista, faixa de conexão, campo e barras da conversa.
- **Armazenamento:** a tela informa o cache local do iPod e o cache baixado do servidor. **Apagar mídia baixada** pede confirmação e remove cópias de imagens/avatares no app e arquivos de mídia derivados no servidor; não apaga conversas, sessão, credenciais nem referências às mídias no banco.
- O cliente mantém envio/recebimento de texto, reprodução de áudio recebido, download de imagens para os balões, gravação e envio de notas de voz, pareamento QR e autenticação do painel.

## Limites importantes

- **Chamadas de voz/vídeo:** ainda não são funcionais. A rota existente do backend devolve `501`; esta combinação de Baileys não implementa o fluxo de chamada de ponta a ponta e o iOS 9 não oferece WebRTC para construir o transporte de áudio no app. Não há botão que finja iniciar uma chamada.
- **Status/Stories:** não são exibidos. A API disponível nesta integração não fornece à interface uma lista completa com mídia, expiração e estado de visualização; `fetchStatus` de perfil não é a mesma coisa que Stories.
- A lista de pessoas representa conversas diretas já sincronizadas, não a agenda completa do iPod. O WhatsPod não cria/edita contatos do telefone.
- Envio de fotos/vídeos da biblioteca, download de vídeos, busca no histórico, respostas, encaminhamentos, exclusões e notificações push continuam fora do cliente UIKit.
- Cópias de áudio baixadas pelo cliente são reproduzidas em memória; o cache de áudio persistente está no servidor. A limpeza do servidor cobre somente nomes de arquivo reconhecidos como cache de mídia, preservando uploads e outros arquivos.

## Versão e validação

A versão pública atual é **0.3.0**. O backend permanece no computador do usuário. A compilação armv7/iOS 9 e os testes automatizados foram validados; a operação em iPod touch 5 real ainda requer instalação e validação física.
