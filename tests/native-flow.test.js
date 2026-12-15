import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import path from 'node:path';

const controllerPath = path.resolve('native/IPWRootViewController.m');
const source = await fs.readFile(controllerPath, 'utf8');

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
  const request = methodBody('- (void)requestPath:(NSString *)path method:(NSString *)method body:(NSDictionary *)body completion:(IPWAPICompletion)completion');
  assert.match(request, /X-Requested-With/);
  assert.match(request, /application\/json/);
  assert.match(request, /NSJSONSerialization dataWithJSONObject:body/);
  assert.doesNotMatch(source, /WKWebView|UIWebView/);
});
