# WhatsPod no Cydia

O WhatsPod **0.4.0** é um app rootful para iPod touch 5 e outros dispositivos armv7 com iOS 9.0 ou posterior. O cliente UIKit inclui envio de fotos, vídeos, áudios e documentos, além de prévia/recorte/legenda e câmera frontal.

## Fonte e download

- **Fonte Cydia:** <https://darkerzinn.github.io/whatspod/cydia/>
- **Download direto do `.deb` 0.4.0:** <https://darkerzinn.github.io/whatspod/cydia/debs/com.sixxdesign.ipodwhatsapp_0.4.0_iphoneos-arm.deb>
- **Código-fonte do app e da API:** <https://github.com/Darkerzinn/whatspod>

No iPod, abra **Cydia → Fontes → Editar → Adicionar**, informe a URL da fonte com a barra final, atualize as fontes e instale **WhatsPod**. O pacote é `com.sixxdesign.ipodwhatsapp`, versão `0.4.0`, arquitetura `iphoneos-arm`, dependência mínima firmware/iOS 9.0. As versões anteriores de `0.2.0` a `0.3.0` permanecem no feed.

## Servidor e mídia

O `.deb` contém somente o cliente; não instala nem inicia o backend. Mantenha a API no computador existente e use a conexão HTTPS configurada para esse servidor. A publicação do app não hospeda nem migra o backend.

Para que uma foto enviada entre automaticamente no balão da conversa, o endpoint `POST /api/media/upload` precisa retornar `mediaId` junto de `id`. A implementação dessa resposta está no código-fonte do projeto. Um backend antigo ainda pode enviar o arquivo, mas a foto pode exigir o toque em **Baixar imagem**. Os detalhes estão em [instalação](INSTALLATION.md).

A integração com WhatsApp é não oficial e pode ocasionar desconexão ou bloqueio da conta. A fonte Cydia não tem assinatura OpenPGP e o gerenciador pode exibir um aviso; o certificado HTTPS também precisa ser aceito pelo iOS 9.

## Validação

O pacote 0.4.0 foi compilado para armv7/`iphoneos-arm`, implantação mínima iOS 9.0, com recursos de lançamento para a tela de 4″ em retrato e paisagem. Os 22 testes automatizados passaram. Instalação, câmera, permissões, certificados e envio com uma conta real ainda precisam ser verificados em um iPod físico.
