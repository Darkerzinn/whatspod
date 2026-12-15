# WhatsPod no Cydia

O WhatsPod 0.2.5 é um app rootful para dispositivos `armv7` com iOS 9.0 ou posterior e jailbreak. O pacote instala uma interface UIKit nativa para conectar à API/backend, abrir conversas de uma sessão já conectada ou iniciar/retomar o pareamento por QR. O backend Node.js está no repositório do projeto e precisa ser executado separadamente em um computador acessível pelo iPod; esta publicação não hospeda um serviço backend.

## Fonte e download

- **Fonte Cydia:** <https://darkerzinn.github.io/whatspod/cydia/>
- **Download direto do `.deb` 0.2.5:** <https://darkerzinn.github.io/whatspod/cydia/debs/com.sixxdesign.ipodwhatsapp_0.2.5_iphoneos-arm.deb>
- **Código-fonte do backend/API e do app:** <https://github.com/Darkerzinn/whatspod>

No iPod, abra **Cydia → Fontes → Editar → Adicionar**, informe a URL da fonte acima incluindo a barra final e aguarde a atualização. Procure por **WhatsPod** e toque em **Instalar**. O pacote é `com.sixxdesign.ipodwhatsapp`, versão `0.2.5`, arquitetura `iphoneos-arm`, dependência mínima iOS 9.0.

O `.deb` inclui somente o cliente; não instala nem inicia o backend. Configure o backend/API separadamente e informe uma URL HTTPS acessível pelo iPod. O código usa uma integração não oficial com WhatsApp e pode ocasionar desconexão ou bloqueio da conta. A fonte não tem assinatura OpenPGP e o Cydia pode exibir um aviso; o certificado e a cadeia HTTPS também precisam ser aceitos pelo iOS 9.

## Validação

O pacote é compilado para armv7/`iphoneos-arm`, com implantação mínima iOS 9.0, imagens de lançamento para tela de 4″ em retrato e paisagem, `Info.plist` legível em modo 0644 e compressão gzip para compatibilidade com gerenciadores antigos. Os testes automatizados cobrem backend/API e navegação nativa; instalação, abertura, conexão, pareamento e mensagens reais ainda precisam ser validados em um iPod físico.
