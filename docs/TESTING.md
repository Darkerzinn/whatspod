# Plano de testes manuais

Automatizados: executar `npm test`. Os 9 testes cobrem autenticação/API, proteção de rotas, mutações com checagem anti-CSRF, sintaxe ES5 e login, retomada de pareamento, menu e logout do cliente UIKit 0.2.5.

Com conta e aparelho reais, validar separadamente:

1. Iniciar o servidor e confirmar que escuta em loopback por padrão.
2. Abrir interface, rejeitar senha incorreta, entrar com a correta e confirmar que API/QR sem sessão retorna 401.
3. Iniciar a sessão, escanear o QR antes da expiração e confirmar conexão/limpeza do QR.
4. Reiniciar o servidor e confirmar que a sessão reabre sem expor credenciais ou gerar QR se o WhatsApp mantiver a autorização.
5. Enviar mensagem de texto a conversa escolhida; receber resposta; verificar ordem/horário e eventos ao vivo.
6. Desconectar/reconectar rede e confirmar backoff, polling e ausência de duplicação visível.
7. Enviar anexo permitido e rejeitar arquivo acima do limite/tipo não aceito.
8. Abrir no iPod touch 5 (iOS 9.3.5): login nativo; verificar que sessão conectada abre conversas e que sessão desconectada inicia/retoma QR; testar menu, saídas, lista/histórico, rotação, teclado e envio de texto em portrait/landscape.
9. Confirmar que o Safari exige toque para reprodução de mídia e não apresenta controles de gravação/chamada.
10. Observar memória após abrir/alternar conversas e confirmar que o histórico é paginado.
11. Em modo LAN, validar TLS confiável no dispositivo, porta bloqueada para internet, senha forte, endpoints sem autenticação e isolamento do QR.

O pareamento em WhatsApp e a compatibilidade física não foram realizados durante a criação deste MVP; não trate a lista acima como resultados de execução.
