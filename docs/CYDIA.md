# WhatsPod no Cydia

O WhatsPod 0.2.6 é um app rootful para dispositivos `armv7` com iOS 9.0 ou posterior e jailbreak. A interface UIKit reorganiza as conversas, baixa/exibe imagens recebidas e grava/envia notas de voz. O backend Node.js continua sendo executado separadamente no computador do usuário; FFmpeg nesse computador converte imagens WebP para JPEG e áudios Ogg/Opus para M4A.

## Fonte e download

- **Fonte Cydia:** <https://darkerzinn.github.io/whatspod/cydia/>
- **Download direto do `.deb` 0.2.6:** <https://darkerzinn.github.io/whatspod/cydia/debs/com.sixxdesign.ipodwhatsapp_0.2.6_iphoneos-arm.deb>
- **Código-fonte do backend/API e do app:** <https://github.com/Darkerzinn/whatspod>

No iPod, abra **Cydia → Fontes → Editar → Adicionar**, informe a URL da fonte acima incluindo a barra final e aguarde a atualização. Procure por **WhatsPod** e toque em **Instalar**. O pacote é `com.sixxdesign.ipodwhatsapp`, versão `0.2.6`, arquitetura `iphoneos-arm`, dependência mínima iOS 9.0.

O `.deb` inclui somente o cliente; não instala nem inicia o backend. Mantenha a API no computador servidor e informe ao app a URL HTTPS acessível pelo iPod, inclusive via túnel local já configurado. O código usa uma integração não oficial com WhatsApp e pode ocasionar desconexão ou bloqueio da conta. A fonte não tem assinatura OpenPGP e o Cydia pode exibir um aviso; o certificado e a cadeia HTTPS também precisam ser aceitos pelo iOS 9.

## Validação

O pacote 0.2.6 foi compilado para armv7/`iphoneos-arm`, com implantação mínima iOS 9.0, imagens de lançamento para tela de 4″ em retrato e paisagem, `Info.plist` legível em modo 0644 e compressão gzip para compatibilidade com gerenciadores antigos. Os 18 testes automatizados passaram; instalação, abertura, conexão, pareamento e mensagens reais ainda precisam ser validados em um iPod físico.
