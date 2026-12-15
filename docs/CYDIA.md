# WhatsPod no Cydia

O WhatsPod 0.3.0 é um app rootful para dispositivos `armv7` com iOS 9.0 ou posterior e jailbreak. A interface UIKit filtra conversas entre Pessoas e Grupos, mostra avatares com fallback e oferece preferências de texto/densidade e gerenciamento confirmado do cache de mídia. Texto, áudio, imagens recebidas e notas de voz continuam disponíveis. Chamadas reais e Status/Stories não são oferecidos.

## Fonte e download

- **Fonte Cydia:** <https://darkerzinn.github.io/whatspod/cydia/>
- **Download direto do `.deb` 0.3.0:** <https://darkerzinn.github.io/whatspod/cydia/debs/com.sixxdesign.ipodwhatsapp_0.3.0_iphoneos-arm.deb>
- **Código-fonte do backend/API e do app:** <https://github.com/Darkerzinn/whatspod>

No iPod, abra **Cydia → Fontes → Editar → Adicionar**, informe a URL da fonte acima incluindo a barra final e aguarde a atualização. Procure por **WhatsPod** e toque em **Instalar**. O pacote é `com.sixxdesign.ipodwhatsapp`, versão `0.3.0`, arquitetura `iphoneos-arm`, dependência mínima iOS 9.0. As versões 0.2.0 a 0.2.6 continuam preservadas no feed.

O `.deb` inclui somente o cliente; não instala nem inicia o backend. Mantenha a API em execução separadamente e informe ao app uma URL HTTPS acessível pelo iPod. O código usa uma integração não oficial com WhatsApp e pode ocasionar desconexão ou bloqueio da conta. A fonte não tem assinatura OpenPGP e o Cydia pode exibir um aviso; o certificado e a cadeia HTTPS também precisam ser aceitos pelo iOS 9.

## Validação

O pacote 0.3.0 foi compilado para armv7/`iphoneos-arm`, com implantação mínima iOS 9.0, imagens de lançamento para tela de 4″ em retrato e paisagem, `Info.plist` legível em modo 0644 e compressão gzip para compatibilidade com gerenciadores antigos. Os 20 testes automatizados passaram; instalação, abertura, conexão, pareamento e mensagens reais ainda precisam ser validados em um iPod físico.
