# WhatsPod no Cydia

O WhatsPod 0.2.4 é um app rootful para dispositivos `armv7` com iOS 9.0 ou posterior e jailbreak. O pacote instala uma interface UIKit nativa para configurar o servidor, parear pelo QR e consultar conversas e mensagens de texto. O backend Node.js precisa estar funcionando separadamente em um computador acessível pelo iPod.

## Fonte e download

- **Fonte Cydia:** <https://darkerzinn.github.io/whatspod/cydia/>
- **Download direto do `.deb` 0.2.4:** <https://darkerzinn.github.io/whatspod/cydia/debs/com.sixxdesign.ipodwhatsapp_0.2.4_iphoneos-arm.deb>
- **Código-fonte:** <https://github.com/Darkerzinn/whatspod>

No iPod, abra **Cydia → Fontes → Editar → Adicionar**, informe a URL da fonte acima incluindo a barra final e aguarde a atualização. Procure por **WhatsPod** e toque em **Instalar**. O pacote é `com.sixxdesign.ipodwhatsapp`, versão `0.2.4`, arquitetura `iphoneos-arm`, dependência mínima iOS 9.0.

O `.deb` inclui somente o cliente; não instala nem inicia o backend. Configure o backend separadamente e informe uma URL HTTPS acessível pelo iPod. A fonte não tem assinatura OpenPGP e o Cydia pode exibir um aviso. O certificado e a cadeia HTTPS também precisam ser aceitos pelo iOS 9.

## Validação

O pacote foi verificado como armv7/`iphoneos-arm`, com implantação mínima iOS 9.0, e contém as imagens de lançamento para tela de 4″ em retrato e paisagem. O pacote usa gzip e mantém `Info.plist` legível em modo 0644 para compatibilidade com gerenciadores antigos. A instalação, abertura, conexão, pareamento e mensagens reais ainda precisam ser validados em um iPod físico. A integração com WhatsApp é não oficial e pode ocasionar desconexão ou bloqueio da conta.
