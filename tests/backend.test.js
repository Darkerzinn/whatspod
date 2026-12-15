import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import http from 'node:http';
import { EventEmitter } from 'node:events';
import { createHttpAuth } from '../backend/src/security/http-auth.js';
import { createBaileysAuthState } from '../backend/src/security/baileys-auth.js';
import { createStore } from '../backend/src/database/store.js';
import { createApplication } from '../backend/src/api/application.js';
import QRCode from 'qrcode';

const root = await fs.mkdtemp(path.join(os.tmpdir(), 'ipod-whatsapp-test-'));

function createFakeSession() {
  const emitter = new EventEmitter();
  emitter.status = 'disconnected';
  emitter.qr = null;
  emitter.startedWith = [];
  emitter.snapshot = function () { return { status: emitter.status, connected: emitter.status === 'connected', qrAvailable: Boolean(emitter.qr), lastError: null, updatedAt: Date.now() }; };
  emitter.getQr = function () { return emitter.qr; };
  emitter.start = async function (refresh) { emitter.startedWith.push(Boolean(refresh)); emitter.status = 'pairing'; emitter.qr = 'test-qr-data'; return emitter.snapshot(); };
  emitter.logout = async function () { emitter.status = 'disconnected'; emitter.qr = null; return emitter.snapshot(); };
  emitter.sendText = async function () { return { key: { id: 'out-1' } }; };
  emitter.sendMedia = async function () { return { key: { id: 'media-1' } }; };
  return emitter;
}

test('autenticação da API, mutações e respostas explícitas para endpoints não implementados', async function (t) {
  const auth = createHttpAuth({ password: 'test-password' });
  const store = {
    listChats: function () { return [{ id: '123@s.whatsapp.net', name: 'Contato', last_message: 'Olá', last_message_at: 1000, unread_count: 0 }]; },
    hasChat: function (id) { return id === '123@s.whatsapp.net'; },
    listMessages: function () { return []; },
    markRead: function () {},
    setMessageStatus: function () {}
  };
  const session = createFakeSession();
  const built = createApplication({ auth, session, store, mediaDir: root, frontendDir: path.resolve('frontend'), qrCode: QRCode });
  const server = http.createServer(built.app);
  await new Promise(function (resolve) { server.listen(0, '127.0.0.1', resolve); });
  const base = 'http://127.0.0.1:' + server.address().port;
  const origin = base;
  t.after(async function () { await new Promise(function (resolve) { server.close(resolve); }); });

  const unauthorized = await fetch(base + '/api/chats');
  assert.equal(unauthorized.status, 401);

  const badLogin = await fetch(base + '/api/auth/login', {
    method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({ password: 'wrong' })
  });
  assert.equal(badLogin.status, 401);

  const login = await fetch(base + '/api/auth/login', {
    method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({ password: 'test-password' })
  });
  assert.equal(login.status, 200);
  const cookie = login.headers.get('set-cookie').split(';')[0];

  const chats = await fetch(base + '/api/chats', { headers: { Cookie: cookie } });
  assert.equal(chats.status, 200);
  assert.equal((await chats.json()).chats.length, 1);

  const initialStatus = await fetch(base + '/api/session/status', { headers: { Cookie: cookie } });
  assert.equal((await initialStatus.json()).status, 'disconnected');

  const forged = await fetch(base + '/api/session/start', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: 'https://attacker.example' }, body: JSON.stringify({})
  });
  assert.equal(forged.status, 403);

  const started = await fetch(base + '/api/session/start', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({ refresh: false })
  });
  assert.equal(started.status, 200);
  assert.equal((await started.json()).status, 'pairing');
  assert.deepEqual(session.startedWith, [false]);

  const qrResponse = await fetch(base + '/api/session/qr', { headers: { Cookie: cookie } });
  assert.equal(qrResponse.status, 200);
  const qrBody = await qrResponse.json();
  assert.equal(qrBody.expiresInSeconds, 60);
  assert.match(qrBody.dataUrl, /^data:image\/png;base64,/);

  const refreshed = await fetch(base + '/api/session/start', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({ refresh: true })
  });
  assert.equal(refreshed.status, 200);
  assert.deepEqual(session.startedWith, [false, true]);

  const whatsappLogout = await fetch(base + '/api/session/logout', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({})
  });
  assert.equal(whatsappLogout.status, 200);
  assert.equal((await whatsappLogout.json()).ok, true);
  const panelStillAuthenticated = await fetch(base + '/api/session/status', { headers: { Cookie: cookie } });
  assert.equal(panelStillAuthenticated.status, 200);
  assert.equal((await panelStillAuthenticated.json()).status, 'disconnected');

  const calls = await fetch(base + '/api/calls/start', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({})
  });
  assert.equal(calls.status, 501);

  const panelLogout = await fetch(base + '/api/auth/logout', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({})
  });
  assert.equal(panelLogout.status, 200);
  assert.match(panelLogout.headers.get('set-cookie'), /Max-Age=0/);
  const afterPanelLogout = await fetch(base + '/api/session/status', { headers: { Cookie: cookie } });
  assert.equal(afterPanelLogout.status, 401);
});

test('Baileys auth state persiste cifrado e recupera chaves', async function () {
  const directory = path.join(root, 'auth');
  const first = await createBaileysAuthState(directory);
  await first.state.keys.set({ 'pre-key': { 'test-key': { key: Buffer.from('secret-value'), counter: 1 } } });
  const encryptedBytes = await fs.readFile(path.join(directory, 'auth-state.enc'));
  assert.equal(encryptedBytes.subarray(0, 5).toString('ascii'), 'IPWA1');
  assert.equal(encryptedBytes.includes(Buffer.from('secret-value')), false);
  const second = await createBaileysAuthState(directory);
  const restored = await second.state.keys.get('pre-key', ['test-key']);
  assert.equal(restored['test-key'].counter, 1);
  assert.equal(restored['test-key'].key.toString(), 'secret-value');
});

test('SQLite armazena mensagens reais, pagina histórico e atualiza não lidas', async function () {
  const store = await createStore(path.join(root, 'db', 'messages.sqlite'));
  store.saveMessage({ id: 'm1', chatId: '123@s.whatsapp.net', name: 'Contato', sender: 'Contato', text: 'Mensagem de teste', timestamp: 1000, fromMe: false, countUnread: true });
  assert.equal(store.hasChat('123@s.whatsapp.net'), true);
  assert.equal(store.listChats('Contato')[0].unread_count, 1);
  assert.equal(store.listMessages('123@s.whatsapp.net', null, 10)[0].text, 'Mensagem de teste');
  store.markRead('123@s.whatsapp.net');
  assert.equal(store.listChats('Contato')[0].unread_count, 0);
  store.close();
});

test('scripts do frontend não usam sintaxe posterior a ES5', async function () {
  const directory = path.resolve('frontend/js');
  const files = (await fs.readdir(directory)).filter(function (name) { return name.endsWith('.js'); });
  assert.ok(files.length >= 3);
  for (const name of files) {
    const source = await fs.readFile(path.join(directory, name), 'utf8');
    assert.equal(/\b(?:const|let)\b/.test(source), false, name + ' contém let/const');
    assert.equal(/=>|\?\.|\?\?/.test(source), false, name + ' contém sintaxe moderna');
    assert.equal(/\b(?:import|export)\s/.test(source), false, name + ' contém módulos ES');
    assert.equal(/\basync\s+function\b/.test(source), false, name + ' contém async');
  }
});
