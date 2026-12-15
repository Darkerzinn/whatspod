# Compatibilidade: iPod touch 5 e iOS 9

## Alvo nativo

O app usa Objective-C/UIKit, `NSURLSession` e AVFoundation; não carrega `WKWebView`. O destino é iPod touch 5 (armv7), deployment mínimo iOS 9.0 e tela de 320 × 568 pontos em retrato ou 568 × 320 em paisagem. As preferências de texto e densidade usam `NSUserDefaults` e controles disponíveis no iOS 9.

A compilação Theos usa os stubs armv7 do SDK `iPhoneOS16.5.sdk` com deployment iOS 9.0. O build valida o `Info.plist`, launch images de 4 polegadas e dimensões de retrato/paisagem. Isso valida o binário e o pacote, não substitui instalação num aparelho real.

## Limites de recursos

O iOS 9 não oferece WebRTC no Safari. O app é UIKit nativo, mas chamadas de voz ainda exigiriam sinalização e transporte de mídia compatíveis tanto no backend quanto no cliente. O serviço Baileys utilizado aqui não implementa uma chamada fim a fim; por isso o app não oferece controles falsos de viva-voz/desligar.

Status/Stories requerem sincronização de mídia, expiração e estado de visualização; `fetchStatus` de perfil não equivale a buscar Stories. A integração atual não fornece esse fluxo para o app. Áudio recebido, gravação de nota de voz, imagens e fotos de perfil são recursos distintos e têm os próprios fluxos nativos/backend.

O Safari iOS 9 é legado: scripts do frontend web permanecem ES5, HTTP usa XHR e eventos usam WebSocket com polling de alternativa. O app nativo não depende dessas limitações web para renderizar sua interface.

## Validação pendente

O código pode compilar para armv7/iOS 9, mas precisa ser instalado e testado no iPod touch 5/iOS 9.3.5 para validar certificado TLS, memória, teclado, rotação, microfone, downloads e desempenho. O trust store antigo pode rejeitar certificados atuais. Veja [plano de testes](TESTING.md).

## Referências técnicas

- [ES5](https://caniuse.com/es5)
- [WebRTC no Safari](https://webrtchacks.com/safari-webrtc/)
- [Theos — implantação 32-bit](https://theos.dev/docs/32-bit-deployment)
