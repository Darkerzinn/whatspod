# Segurança

## Modelo desta primeira versão

- O padrão é escutar somente em `127.0.0.1`. Para interfaces de rede externas, o servidor exige senha definida e par de certificado/chave TLS.
- A interface usa cookie de sessão `HttpOnly`, `SameSite=Strict`, senha de login, limitação básica de tentativas por IP e checagem de `X-Requested-With`/origem em mutações.
- Endpoints da API, inclusive QR e mídia, exigem sessão. QR não é persistido nem logado. CORS não é aberto.
- Credenciais e chaves de autenticação Baileys são serializadas e cifradas com AES-256-GCM. O segredo de cifragem usa `AUTH_ENCRYPTION_KEY` ou um arquivo local `backend/sessions/master.key`; mantenha cópia/backup do segredo fora do controle de versão e com acesso restrito.
- SQLite e diretórios de sessão/mídia são locais; mensagens não são enviadas a serviços de terceiros por este aplicativo além do tráfego necessário ao WhatsApp/Baileys.
- O texto das mensagens guardadas no SQLite não está cifrado nesta versão; a proteção depende das permissões do sistema de arquivos. Use criptografia de disco no host e proteja também os backups.
- Upload tem limite de tamanho e allowlist de MIME/extensão; o arquivo temporário é removido após o envio.
- Não gravar corpo de mensagens, QR, chaves, cookies ou tokens em logs.

## Antes de usar fora de teste

O adaptador de autenticação do Baileys é implementado localmente porque a documentação oficial alerta para não usar `useMultiFileAuthState` em produção. Esta versão foi pensada para uso privado e ainda precisa de revisão independente antes de uso sensível. Proteja o host, backups, certificado, arquivo `.env` e chave mestra. O cookie de sessão vive em memória e é perdido quando o processo reinicia.

Não exponha o serviço diretamente à internet. Para acesso remoto, prefira VPN privada e TLS, autenticação adicional e firewall; revise limites de taxa para implantação real. Não armazene mais conteúdo do que o necessário e defina política de retenção conforme seu uso.

## Riscos do protocolo não oficial

Baileys simula a interface Web do WhatsApp e não é API oficial. Mudanças de protocolo podem interromper a conexão; o uso pode desconectar ou levar ao bloqueio da conta e as mensagens passam por um cliente de terceiros. Os mantenedores desencorajam spam, stalkerware e mensagens em massa/automatizadas. O operador deve respeitar termos aplicáveis, privacidade e consentimento.
