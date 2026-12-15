# Compatibilidade: iPod touch 5 / Safari iOS 9

## O que a plataforma oferece

Pesquisa de documentação técnica e tabelas de compatibilidade confirmou: o Safari iOS 9 suporta ES5, WebSocket e Flexbox básico. Fetch, WebRTC/getUserMedia, MediaRecorder e Notifications API moderna não estão disponíveis. O iOS 9 também é anterior a Service Workers, push web e PWA moderna. O seletor de arquivos pode funcionar, mas `accept` não deve ser tratado como validação.

## Decisões de implementação

- Frontend sem bundler ou módulos: scripts clássicos em ES5, sem `let`, `const`, arrow functions, `async/await`, optional chaining ou nullish coalescing.
- Transporte HTTP usa `XMLHttpRequest`; eventos usam WebSocket nativo e polling XHR como alternativa.
- CSS tradicional com layout flexível e fallback simples; interface compacta para viewport de 320 × 568 pontos (640 × 1136 pixels em retrato; 1136 × 640 pixels em paisagem, a 2×).
- O wrapper nativo declara launch images de 4 polegadas para retrato e paisagem; isso evita o enquadramento legado de 3,5 polegadas quando o iOS escolhe o modo de compatibilidade.
- Áudio recebido poderá ser tocado apenas por ação explícita; gravação e chamada não são oferecidas.
- Anexos são enviados ao backend depois de selecionados manualmente. O backend valida o MIME/extensão e o tamanho.
- A instalação pode ser feita como atalho da página no Safari, mas não promete notificações, funcionamento offline ou tela cheia confiável em iOS 9.

## Limites do relatório

Compatibilidade de APIs consultada em documentação/tabelas públicas; não houve teste em aparelho iPod touch real. Diferenças entre versões iOS 9.x, certificados HTTPS, bugs de WebSocket, armazenamento e memória precisam de validação manual. Um certificado atual pode não ser aceito pelo trust store antigo.

## Referências técnicas

- [ES5](https://caniuse.com/es5)
- [Fetch](https://caniuse.com/fetch)
- [WebSocket](https://caniuse.com/websockets)
- [MediaRecorder](https://caniuse.com/mediarecorder)
- [WebRTC no Safari](https://webrtchacks.com/safari-webrtc/)
- [Notifications API](https://caniuse.com/notifications)
- [Theos: implantação 32-bit](https://theos.dev/docs/32-bit-deployment)
