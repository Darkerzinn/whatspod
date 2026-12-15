# Plano de testes manuais

Automatizados: executar `npm test`. Os 18 testes cobrem autenticação/API, proteção anti-CSRF, envio e timeout, migração SQLite, contatos e busca, persistência/download autenticado de áudio e imagem, sintaxe ES5, download/renderização inline de imagem e fluxo nativo de gravação/envio.

Com conta e aparelho reais, validar separadamente:

1. Iniciar o servidor e confirmar que escuta em loopback por padrão.
2. Abrir interface, rejeitar senha incorreta, entrar com a correta e confirmar que API/QR sem sessão retorna 401.
3. Iniciar a sessão, escanear o QR antes da expiração e confirmar conexão/limpeza do QR.
4. Reiniciar o servidor e confirmar que a sessão reabre sem expor credenciais ou gerar QR se o WhatsApp mantiver a autorização.
5. Enviar mensagem de texto a conversa escolhida; receber resposta; verificar ordem/horário e eventos ao vivo.
6. Desconectar/reconectar rede e confirmar backoff, polling e ausência de duplicação visível.
7. Enviar anexo permitido e rejeitar arquivo acima do limite/tipo não aceito.
8. Abrir no iPod touch 5 (iOS 9.3.5): login nativo; verificar que sessão conectada abre conversas e que sessão desconectada inicia/retoma QR; testar menu, saídas, lista/histórico, rotação, teclado e envio de texto em portrait/landscape.
9. Receber uma imagem, tocar em **Baixar imagem**, confirmar que ela aparece no balão e permanece após sair/voltar ao app.
10. Segurar o botão de envio por mais de 0,4 s, confirmar permissão do microfone, indicador/duração, cancelar deslizando até **Cancelar**, depois gravar outra mensagem e soltar para enviar como nota de voz; receber e reproduzir essa mensagem.
11. Abrir um áudio recebido no player UIKit; validar no computador servidor a conversão Ogg/Opus com FFmpeg e confirmar que payloads de descriptografia não aparecem nos eventos da API.
12. Confirmar que a interface não recomenda reenvio automático quando o envio ultrapassa o prazo e o resultado fica incerto; observar memória após abrir/alternar conversas.
13. Em modo LAN, validar TLS confiável no dispositivo, porta bloqueada para internet, senha forte, endpoints sem autenticação e isolamento do QR.

O pareamento em WhatsApp, gravação com microfone, renderização em hardware antigo e compatibilidade física não foram executados nesta sessão; trate a lista acima como testes pendentes no iPod real.
