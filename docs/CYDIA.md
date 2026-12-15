# WhatsPod no Cydia

O WhatsPod 0.2.3 é um aplicativo rootful para dispositivos armv7 com iOS 9.0 ou posterior e jailbreak, com ajuste de tela cheia para o iPod touch 5. O pacote instala o cliente nativo; o backend Node.js precisa estar funcionando separadamente em um computador, com acesso HTTPS confiável pelo iPod.

A instalação, abertura, comunicação com o servidor e pareamento ainda precisam ser testados no iPod físico. A integração com WhatsApp é não oficial e pode ocasionar desconexão ou bloqueio de conta.

## Fonte Cydia

Repositório do projeto: https://github.com/Darkerzinn/whatspod

Página do projeto: https://darkerzinn.github.io/whatspod/

**Fonte para adicionar no Cydia:** https://darkerzinn.github.io/whatspod/cydia/

No iPod, abra Cydia → Fontes → Editar → Adicionar, cole a URL da fonte acima (incluindo a barra final) e aguarde a atualização. Depois procure por **WhatsPod** e toque em **Instalar**. O pacote é `com.sixxdesign.ipodwhatsapp`, versão 0.2.3, para `iphoneos-arm` e iOS 9.0 ou superior.

A fonte inclui `CydiaIcon.png` e o índice `Packages` informa o endereço público HTTPS do ícone para a listagem do pacote. O aplicativo instalado também recebe os ícones nos tamanhos apropriados para iOS. O pacote 0.2.3 usa compressão gzip nos arquivos internos do `.deb` para compatibilidade com versões antigas do dpkg/Cydia.

O pacote instala apenas o cliente nativo; não instala nem inicia o backend. Configure o backend Node.js separadamente e informe um endereço HTTPS acessível pelo iPod. A fonte não tem assinatura OpenPGP, então o Cydia pode mostrar aviso de repositório não autenticado. O certificado HTTPS e a cadeia do GitHub Pages também precisam funcionar no iOS 9.

O feed fica em `docs/cydia/`, publicado pelo GitHub Pages a partir da pasta `/docs` da branch principal. Para regenerar o índice ao lançar uma versão nova, compile o pacote e gere a fonte com o endereço público:

```sh
python3 cydia-assets/build_repo.py --base-url https://darkerzinn.github.io/whatspod/cydia/
```

Copie os arquivos gerados em `cydia-repo/` para `docs/cydia/`, inclusive `.nojekyll`, e publique a atualização. A pasta `/docs` também contém `.nojekyll` para servir os arquivos estáticos diretamente. Aumente a versão do pacote antes de distribuir uma atualização aos mesmos usuários.

## Atualizar os ícones

O master em PNG, o PSD com as camadas de fundo e símbolo e o script de exportação estão em `cydia-assets/`. O PSD contém duas camadas raster editáveis; o símbolo gerado não está separado em peças vetoriais. Para recriar os arquivos PNG de diversos tamanhos, o script requer Python, Pillow, NumPy e psd-tools:

```sh
python3 cydia-assets/build_icons.py
```

Em seguida, compile o `.deb` conforme `native/README.md` e regenere o índice. Não inclua `.env`, `.first-run-password`, chaves, sessões, bancos de dados privados ou `node_modules/` na publicação.
