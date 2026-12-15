import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import path from 'node:path';

const controllerPath = path.resolve('native/IPWRootViewController.m');
const source = await fs.readFile(controllerPath, 'utf8');
const plistSource = await fs.readFile(path.resolve('native/Resources/Info.plist'), 'utf8');

function methodBody(signature) {
  const start = source.indexOf(signature);
  assert.notEqual(start, -1, `Método não encontrado: ${signature}`);
  const open = source.indexOf('{', start);
  assert.notEqual(open, -1, `Bloco não encontrado: ${signature}`);
  let depth = 0;
  let inString = false;
  let inLineComment = false;
  let inBlockComment = false;
  let escaped = false;
  for (let index = open; index < source.length; index += 1) {
    const current = source[index];
    const next = source[index + 1];
    if (inLineComment) {
      if (current === '\n') inLineComment = false;
      continue;
    }
    if (inBlockComment) {
      if (current === '*' && next === '/') {
        inBlockComment = false;
        index += 1;
      }
      continue;
    }
    if (inString) {
      if (escaped) escaped = false;
      else if (current === '\\') escaped = true;
      else if (current === '"') inString = false;
      continue;
    }
    if (current === '/' && next === '/') {
      inLineComment = true;
      index += 1;
      continue;
    }
    if (current === '/' && next === '*') {
      inBlockComment = true;
      index += 1;
      continue;
    }
    if (current === '"') {
      inString = true;
      continue;
    }
    if (current === '{') depth += 1;
    if (current === '}') {
      depth -= 1;
      if (depth === 0) return source.slice(open, index + 1);
    }
  }
  assert.fail(`Bloco Objective-C não foi fechado: ${signature}`);
}

test('login nativo exige HTTPS, envia a senha no JSON e consulta o estado após autenticar', function () {
  const login = methodBody('- (void)connectToServerTapped');
  assert.match(login, /isEqualToString:@"https"/);
  assert.match(login, /components\.user\.length|hasCredentials/);
  assert.match(login, /@"\/api\/auth\/login"/);
  assert.match(login, /body:@\{@"password": password\}/);
  assert.match(login, /self\.passwordField\.text = @""/);
  assert.match(login, /\[self routeAfterPanelLogin\]/);
  assert.doesNotMatch(login, /NSUserDefaults[^;]*password/i);

  const afterLogin = methodBody('- (void)routeAfterPanelLogin');
  assert.match(afterLogin, /@"\/api\/session\/status"/);
  assert.match(afterLogin, /routeToSessionState:body startIfDisconnected:YES/);
});

test('estado conectado abre conversas; estados em andamento retomam QR sem iniciar outra sessão', function () {
  const route = methodBody('- (void)routeToSessionState:(NSDictionary *)state startIfDisconnected:(BOOL)startIfDisconnected {');
  assert.match(route, /objectForKey:@"connected"/);
  assert.match(route, /\[self showChatsScreen\]/);
  assert.match(route, /\[self showPairScreenWithState:self\.sessionState\]/);
  assert.match(route, /status isEqualToString:@"pairing"/);
  assert.match(route, /status isEqualToString:@"connecting"/);
  assert.match(route, /\[self beginPairingWithRefresh:NO\]/);
  assert.doesNotMatch(route, /@"\/api\/session\/start"/);

  const qr = methodBody('- (void)loadQRCode {');
  assert.match(qr, /@"\/api\/session\/qr"/);
  assert.match(qr, /qrRequestInFlight/);
  assert.match(qr, /qrExpirationTimer/);
  assert.match(qr, /expiresInSeconds/);
  assert.match(qr, /Tentando novamente/);
});

test('menu UIKit lista Inicio, Configurações e opções de saída; navegação preserva o retorno', function () {
  const button = methodBody('- (UIBarButtonItem *)menuBarButtonItem');
  assert.match(button, /initWithCustomView/);
  assert.match(button, /accessibilityLabel/);
  assert.match(button, /@selector\(menuTapped\)/);

  const menu = methodBody('- (void)menuTapped');
  for (const title of ['Início', 'Configurações', 'Sair da sessão do WhatsApp', 'Sair do painel']) {
    assert.ok(menu.includes(`@"${title}"`), `Item ausente no menu: ${title}`);
  }
  assert.match(menu, /UIActionSheet|UIAlertControllerStyleActionSheet/);
  assert.match(methodBody('- (void)backToChatsTapped'), /\[self showChatsScreen\]/);
  const settingsBack = methodBody('- (void)backFromSettingsTapped');
  assert.match(settingsBack, /IPWScreenConversation/);
  assert.match(settingsBack, /self\.sessionState/);
});

test('logout do WhatsApp mantém painel; logout do painel limpa cookie e timers sem desvincular WhatsApp', function () {
  const whatsappConfirmation = methodBody('- (void)logoutWhatsAppTapped');
  assert.match(whatsappConfirmation, /logoutWhatsAppConfirmed/);
  assert.match(whatsappConfirmation, /O login do painel continuará ativo/);
  const whatsappLogout = methodBody('- (void)logoutWhatsAppConfirmed');
  assert.match(whatsappLogout, /@"\/api\/session\/logout"/);
  assert.doesNotMatch(whatsappLogout, /@"\/api\/auth\/logout"/);
  assert.doesNotMatch(whatsappLogout, /panelAuthenticated = NO/);

  const panelLogout = methodBody('- (void)performPanelLogoutWithMessage:(NSString *)successMessage');
  assert.match(panelLogout, /@"\/api\/auth\/logout"/);
  assert.doesNotMatch(panelLogout, /@"\/api\/session\/logout"/);
  assert.match(panelLogout, /\[self stopPolling\]/);
  assert.match(panelLogout, /\[self stopQRActivity\]/);
  assert.match(panelLogout, /\[self clearPanelCookie\]/);
  assert.match(panelLogout, /WhatsApp não foi desvinculado/);
  assert.match(methodBody('- (void)clearPanelCookie {'), /ipod_session/);
});

test('todas as requisições nativas mantêm o cabeçalho anti-CSRF e o corpo JSON', function () {
  const request = methodBody('- (void)requestPath:(NSString *)path method:(NSString *)method body:(NSDictionary *)body timeoutInterval:(NSTimeInterval)timeoutInterval completion:(IPWAPICompletion)completion {');
  assert.match(request, /X-Requested-With/);
  assert.match(request, /application\/json/);
  assert.match(request, /NSJSONSerialization dataWithJSONObject:body/);
  const send = methodBody('- (void)sendMessageTapped {');
  assert.match(send, /timeoutInterval:75\.0/);
  assert.doesNotMatch(source, /WKWebView|UIWebView/);
});

test('conversa usa nome/username e áudio recebido tem ação nativa de reprodução', function () {
  assert.match(methodBody('- (NSString *)displayNameForChat:(NSDictionary *)chat {'), /phone_number/);
  assert.match(methodBody('- (NSString *)subtitleForChat:(NSDictionary *)chat {'), /username/);
  assert.match(methodBody('- (void)playAudioMessageTapped:(UIButton *)sender {'), /\/api\/media\//);
  assert.match(methodBody('- (void)playAudioMessageTapped:(UIButton *)sender {'), /AVAudioPlayer/);
  assert.match(methodBody('- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag {'), /currentAudioButton/);
  assert.match(methodBody('- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag {'), /Ouvir áudio/);
  assert.match(methodBody('- (CGFloat)messageHeightForDictionary:(NSDictionary *)message width:(CGFloat)width {'), /media_kind/);
  assert.match(source, /AVFoundation\/AVFoundation\.h/);
});

test('imagens recebidas oferecem download e são exibidas no balão após salvar no cache local', function () {
  const download = methodBody('- (void)downloadImageTapped:(UIButton *)sender {');
  assert.match(download, /\/api\/media\//);
  assert.match(download, /imageCachePathForMediaID/);
  assert.match(download, /writeToFile:destination options:NSDataWritingAtomic/);
  assert.match(download, /\[self\.tableView reloadData\]/);
  const row = methodBody('- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {');
  assert.match(row, /media_kind.*image/);
  assert.match(row, /Baixar imagem/);
  assert.match(row, /UIImageView/);
  assert.match(row, /imageWithContentsOfFile/);
  assert.match(methodBody('- (CGFloat)messageHeightForDictionary:(NSDictionary *)message width:(CGFloat)width {'), /hasImage/);
});

test('pressão longa grava áudio, exibe estado e envia a nota de voz ao soltar', function () {
  const setup = methodBody('- (void)showConversationScreenForChat:(NSDictionary *)chat {');
  assert.match(setup, /UIControlEventTouchDown/);
  assert.match(setup, /UIControlEventTouchUpInside/);
  assert.match(setup, /sendButtonTouchUpOutside/);
  const hold = methodBody('- (void)sendButtonTouchDown:(UIButton *)sender {');
  assert.match(hold, /recordingHoldTimer/);
  assert.match(methodBody('- (void)sendButtonHoldTimerFired:(NSTimer *)timer {'), /requestRecordPermission/);
  assert.match(methodBody('- (void)startAudioRecording {'), /AVAudioRecorder/);
  assert.match(methodBody('- (void)startAudioRecording {'), /recordingPulse/);
  assert.match(methodBody('- (void)sendButtonTouchUpInside:(UIButton *)sender forEvent:(UIEvent *)event {'), /finishAudioRecordingAndSend/);
  assert.match(methodBody('- (void)uploadRecordedAudioAtPath:(NSString *)path {'), /voiceNote/);
  assert.match(methodBody('- (void)uploadRecordedAudioAtPath:(NSString *)path {'), /audio\/mp4/);
  assert.match(methodBody('- (void)cancelAudioRecordingTapped {'), /cancelAudioRecordingAndDeleteFile/);
  assert.match(plistSource, /NSMicrophoneUsageDescription/);
});

test('listas separadas, avatares e controles de densidade/armazenamento são nativos', function () {
  const chats = methodBody('- (void)showChatsScreen {');
  assert.match(chats, /UISegmentedControl/);
  assert.match(chats, /Todas.*Pessoas.*Grupos/);
  assert.match(methodBody('- (void)loadChatsWithSearch:(NSString *)search {'), /type=%@/);
  assert.match(methodBody('- (void)chatFilterChanged:(UISegmentedControl *)sender {'), /loadChatsWithSearch/);
  assert.match(methodBody('- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {'), /loadAvatarForChatID/);
  assert.match(methodBody('- (void)loadAvatarForChatID:(NSString *)chatID {'), /\/api\/chats\/%@\/avatar/);
  assert.match(methodBody('- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {'), /placeholderAvatarForChat/);

  const settings = methodBody('- (void)showSettingsScreen {');
  for (const text of ['Tamanho do texto', 'Espaçamento e tamanho das barras', 'Ligações: indisponíveis', 'Status/Stories:', 'Armazenamento', 'Apagar mídia baixada']) {
    assert.ok(settings.includes(`@"${text}`), `Configuração ausente: ${text}`);
  }
  assert.match(methodBody('- (void)textScaleChanged:(UISegmentedControl *)sender {'), /IPWTextScaleDefaultsKey/);
  assert.match(methodBody('- (void)densityScaleChanged:(UISegmentedControl *)sender {'), /IPWDensityScaleDefaultsKey/);
  assert.match(methodBody('- (void)refreshStorageSummary {'), /\/api\/storage/);
  assert.match(methodBody('- (void)clearDownloadedMediaTapped {'), /\/api\/storage\/clear/);
  assert.match(methodBody('- (CGFloat)messageHeightForDictionary:(NSDictionary *)message width:(CGFloat)width {'), /textScale/);
  assert.match(methodBody('- (void)viewDidLayoutSubviews {'), /densityScale/);
  assert.match(source, /imageCachePathForMediaID/);
});

test('clipe nativo oferece mídia compatível, câmera frontal e revisão com legenda antes de enviar', function () {
  const menu = methodBody('- (void)attachmentMenuTapped {');
  for (const item of ['Foto ou vídeo', 'Música ou áudio', 'Documento', 'Câmera frontal']) {
    assert.ok(menu.includes(`@"${item}"`), `Opção ausente no clipe: ${item}`);
  }
  const camera = methodBody('- (void)openFrontCamera {');
  assert.match(camera, /UIImagePickerControllerCameraDeviceFront/);
  assert.match(camera, /isCameraDeviceAvailable/);
  assert.match(camera, /IPWUTIImage/);
  const picker = methodBody('- (void)imagePickerController:(UIImagePickerController \*)picker didFinishPickingMediaWithInfo:\(NSDictionary \*)info {');
  assert.match(picker, /UIImagePickerControllerEditedImage/);
  assert.match(picker, /JPEGDataForImage/);
  assert.match(picker, /showAttachmentReviewForPath/);
  assert.match(picker, /startAccessingSecurityScopedResource/);
  const review = methodBody('- (void)showAttachmentReviewForPath:(NSString \*)path mimeType:\(NSString \*)mimeType fileName:\(NSString \*)fileName {');
  assert.match(review, /UITextView/);
  assert.match(review, /@"Enviar"/);
  assert.match(methodBody('- (void)uploadPendingAttachment {'), /\/api\/media\/upload/);
  assert.match(methodBody('- (void)uploadPendingAttachment {'), /loadMessagesForCurrentChat/);
  assert.match(methodBody('- (NSString \*)multipartBodyPathForAttachment:'), /name=\\\"caption/);
  assert.match(source, /12ULL \* 1024ULL \* 1024ULL/);
  assert.match(plistSource, /NSCameraUsageDescription/);
  assert.match(plistSource, /NSPhotoLibraryUsageDescription/);
});

test('upload de anexo valida streams, mantém o chat-alvo e coloca a foto enviada no cache pelo mediaId', function () {
  const upload = methodBody('- (void)uploadPendingAttachment {');
  assert.match(upload, /mediaId/);
  assert.match(upload, /imageCachePathForMediaID/);
  assert.match(upload, /moveItemAtPath:filePath toPath:cachePath/);
  assert.match(upload, /activeChatID isEqualToString:chatID/);
  assert.match(upload, /setAttachmentUploadInProgress/);

  const multipart = methodBody('- (NSString *)multipartBodyPathForAttachment:');
  assert.match(multipart, /output\.streamStatus == NSStreamStatusOpen/);
  assert.match(multipart, /input\.streamStatus != NSStreamStatusOpen/);

  const documentPicker = methodBody('- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentAtURL:(NSURL *)url {');
  assert.match(documentPicker, /startAccessingSecurityScopedResource/);
  assert.match(documentPicker, /fileExistsAtPath:url\.path/);
  assert.match(documentPicker, /copyItemAtURL/);
  assert.match(source, /prepareMovieAtURL:.*securityScoped:/);
  assert.match(source, /releasePendingMovieAccess/);
});
