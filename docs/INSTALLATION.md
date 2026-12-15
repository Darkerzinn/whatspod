# Instalação e conexão do iPod

## 1. Backend no computador

Instale Node.js 20+ e FFmpeg no computador que executará o backend. Na raiz do projeto:

```sh
npm install
npm start
```

O backend abre em `127.0.0.1:8080`. A primeira inicialização sem `APP_PASSWORD` cria uma senha aleatória em `.first-run-password` na raiz, com permissão de arquivo restrita ao usuário do processo. Use-a para entrar; depois configure uma senha forte em `.env` para manter o mesmo acesso. O painel não imprime o valor da senha nos logs. A sessão WhatsApp só começa quando o operador escolhe **Iniciar vinculação**.

FFmpeg deve estar disponível no `PATH`: converte áudios Ogg/Opus recebidos para M4A e imagens WebP para JPEG. Não é necessário hospedar a API em um serviço separado.

## 2. Acesso pela rede local

O modo LAN exige senha e HTTPS. Copie `.env.example` para `.env`, defina `HOST=0.0.0.0`, `APP_PASSWORD` e caminhos para `TLS_KEY_PATH` e `TLS_CERT_PATH`. Use certificado confiável pelo iPod (iOS 9 pode não confiar em autoridades/certificados modernos); um certificado autoassinado tende a exigir instalação manual de confiança no dispositivo. Não encaminhe a porta do roteador para a internet.

Abra no iPod `https://IP-DO-COMPUTADOR:8080`. Libere a porta somente na rede privada e no firewall para os dispositivos necessários. Se já usa um Cloudflare Tunnel local, mantenha-o apontando para o backend que roda neste computador e use a URL HTTPS do túnel no app; não mova a API para Workers. O aplicativo não fornece configuração automática de certificados.

Para carregar `.env`, instale `dotenv` (incluído como dependência); o servidor carrega o arquivo da raiz do projeto. Mantenha `.env`, a chave em `backend/sessions/` e o banco em diretório sem compartilhamento público.

## 3. Vincular o WhatsApp

1. Entre na interface e informe a senha do servidor.
2. Toque em **Iniciar vinculação** e aguarde o QR.
3. No telefone principal, abra WhatsApp > **Dispositivos conectados** > **Conectar dispositivo** e escaneie o QR.
4. O painel muda para a lista quando Baileys reportar conexão.

O QR é servido somente por endpoint autenticado e não é gravado em logs. As credenciais cifradas ficam em `backend/sessions/`; a sessão pode sobreviver a reinicializações. Para desvincular, use **Sair da sessão** nas configurações da interface.

## 4. Início automático

Use um gerenciador de processos do sistema (por exemplo, systemd no Linux, Serviço do Windows ou PM2) configurado para executar `npm start` a partir da raiz do projeto. Restrinja o usuário do serviço e as permissões do diretório. Não configure reinício que exponha o serviço sem TLS.

## 5. iOS 9/jailbreak

O frontend é estático e pode ser servido pelo backend. Abra a URL no Safari e use o recurso de adicionar à Tela de Início quando disponível; o modo standalone/push moderno não é pressuposto. Não há pacote Cydia neste MVP. Uma eventual embalagem Theos requer validar toolchain 32-bit e WebView no aparelho; consulte o relatório de [compatibilidade](IPOD_COMPATIBILITY.md).
