import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import http from 'node:http';
import { createHash } from 'node:crypto';
import { EventEmitter } from 'node:events';
import { createHttpAuth } from '../backend/src/security/http-auth.js';
import { createBaileysAuthState } from '../backend/src/security/baileys-auth.js';
import { createStore } from '../backend/src/database/store.js';
import { createApplication, withTimeout } from '../backend/src/api/application.js';
import { WhatsAppConnection } from '../backend/src/whatsapp/connection.js';
import { BufferJSON } from 'baileys';
import Database from 'better-sqlite3';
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
  emitter.downloadReceivedAudio = async function () { return { buffer: Buffer.from('test-audio'), mimetype: 'audio/mpeg' }; };
  return emitter;
}

test('autenticação da API, mutações e respostas explícitas para endpoints não implementados', async function (t) {
  const auth = createHttpAuth({ password: 'test-password' });
  const mediaId = 'b'.repeat(64);
  const store = {
    listChats: function () { return [{ id: '123@s.whatsapp.net', name: 'Contato', last_message: 'Olá', last_message_at: 1000, unread_count: 0 }]; },
    hasChat: function (id) { return id === '123@s.whatsapp.net'; },
    listMessages: function () { return []; },
    getReceivedMedia: function (id) { return id === mediaId ? { media_id: mediaId, mimetype: 'audio/mpeg' } : null; },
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

  const sentMessage = await fetch(base + '/api/messages/send', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({ chatId: '123@s.whatsapp.net', text: 'Oi' })
  });
  assert.equal(sentMessage.status, 200);
  assert.equal((await sentMessage.json()).id, 'out-1');

  let mediaOptions = null;
  session.sendMedia = async function (chatId, file, caption, options) {
    mediaOptions = options;
    return { key: { id: 'voice-out-1' } };
  };
  const voiceForm = new FormData();
  voiceForm.append('chatId', '123@s.whatsapp.net');
  voiceForm.append('voiceNote', 'true');
  voiceForm.append('file', new Blob([Buffer.from('test-m4a-audio')], { type: 'audio/mp4' }), 'voice-message.m4a');
  const voiceUpload = await fetch(base + '/api/media/upload', {
    method: 'POST', headers: { Cookie: cookie, 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: voiceForm
  });
  assert.equal(voiceUpload.status, 200);
  assert.equal((await voiceUpload.json()).id, 'voice-out-1');
  assert.deepEqual(mediaOptions, { voiceNote: true });

  const mediaCalls = [];
  session.sendMedia = async function (chatId, file, caption, options) {
    mediaCalls.push({ chatId, mimetype: file.mimetype, originalname: file.originalname, caption, options });
    return { key: { id: 'attachment-' + mediaCalls.length } };
  };
  const attachmentCases = [
    { name: 'foto.jpg', type: 'image/jpeg', caption: 'Legenda da foto' },
    { name: 'clip.mp4', type: 'video/mp4', caption: 'Legenda do vídeo' },
    { name: 'musica.mp3', type: 'audio/mpeg', caption: '' },
    { name: 'arquivo.pdf', type: 'application/pdf', caption: 'Documento' },
    { name: 'notas.txt', type: 'text/plain', caption: '' },
    { name: 'compactado.zip', type: 'application/zip', caption: '' }
  ];
  const attachmentResults = [];
  for (const item of attachmentCases) {
    const form = new FormData();
    form.append('chatId', '123@s.whatsapp.net');
    form.append('caption', item.caption);
    form.append('file', new Blob([Buffer.from('mock-media')], { type: item.type }), item.name);
    const uploaded = await fetch(base + '/api/media/upload', {
      method: 'POST', headers: { Cookie: cookie, 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: form
    });
    assert.equal(uploaded.status, 200, item.name + ' deve ser aceito pelo endpoint local');
    attachmentResults.push(await uploaded.json());
  }
  assert.equal(attachmentResults[0].id, 'attachment-1');
  assert.equal(attachmentResults[0].mediaId, createHash('sha256').update('123@s.whatsapp.net|attachment-1').digest('hex'));
  assert.match(attachmentResults[0].mediaId, /^[a-f0-9]{64}$/);
  assert.equal(attachmentResults[1].mediaId, null, 'vídeo não usa o cache de imagem/áudio recebido');
  assert.deepEqual(mediaCalls.map(function (call) { return call.mimetype; }), attachmentCases.map(function (item) { return item.type; }));
  assert.deepEqual(mediaCalls.map(function (call) { return call.caption; }), attachmentCases.map(function (item) { return item.caption; }));

  const unsupportedForm = new FormData();
  unsupportedForm.append('chatId', '123@s.whatsapp.net');
  unsupportedForm.append('file', new Blob([Buffer.from('mock-mov')], { type: 'video/quicktime' }), 'video.mov');
  const unsupportedUpload = await fetch(base + '/api/media/upload', {
    method: 'POST', headers: { Cookie: cookie, 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: unsupportedForm
  });
  assert.equal(unsupportedUpload.status, 400);

  session.sendText = async function () { const error = new Error('O WhatsApp não confirmou o envio dentro de 60 segundos. A mensagem pode ter sido enviada; confira a conversa antes de tentar novamente.'); error.code = 'SEND_TIMEOUT'; throw error; };
  const timedOutSend = await fetch(base + '/api/messages/send', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: origin }, body: JSON.stringify({ chatId: '123@s.whatsapp.net', text: 'Ainda enviando?' })
  });
  assert.equal(timedOutSend.status, 504);
  assert.match((await timedOutSend.json()).error, /pode ter sido enviada/);

  const audioResponse = await fetch(base + '/api/media/' + mediaId, { headers: { Cookie: cookie } });
  assert.equal(audioResponse.status, 200);
  assert.match(audioResponse.headers.get('content-type'), /audio\/mpeg/);
  assert.equal(Buffer.from(await audioResponse.arrayBuffer()).toString(), 'test-audio');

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

test('migração do SQLite anterior preserva conversas e adiciona metadados de mídia', async function () {
  const filePath = path.join(root, 'db', 'legacy.sqlite');
  await fs.mkdir(path.dirname(filePath), { recursive: true });
  const legacy = new Database(filePath);
  legacy.exec(`
    CREATE TABLE chats (id TEXT PRIMARY KEY, name TEXT NOT NULL, last_message TEXT NOT NULL DEFAULT '', last_message_at INTEGER NOT NULL DEFAULT 0, unread_count INTEGER NOT NULL DEFAULT 0);
    CREATE TABLE messages (id TEXT NOT NULL, chat_id TEXT NOT NULL, sender TEXT NOT NULL DEFAULT '', text TEXT NOT NULL DEFAULT '', timestamp INTEGER NOT NULL, from_me INTEGER NOT NULL DEFAULT 0, status TEXT NOT NULL DEFAULT 'received', participant TEXT NOT NULL DEFAULT '', PRIMARY KEY (chat_id, id), FOREIGN KEY (chat_id) REFERENCES chats(id) ON DELETE CASCADE);
    INSERT INTO chats (id, name, last_message, last_message_at, unread_count) VALUES ('123@s.whatsapp.net', 'Contato legado', 'Oi', 1000, 0);
    INSERT INTO messages (id, chat_id, sender, text, timestamp, from_me, status, participant) VALUES ('legacy-1', '123@s.whatsapp.net', 'Contato legado', 'Oi', 1000, 0, 'received', '');
  `);
  legacy.close();
  const store = await createStore(filePath);
  assert.equal(store.listChats('')[0].name, 'Contato legado');
  const message = store.listMessages('123@s.whatsapp.net', null, 10)[0];
  assert.equal(message.id, 'legacy-1');
  assert.equal(message.text, 'Oi');
  assert.equal(message.media_id, '');
  const columns = store.db.pragma('table_info(messages)').map(function (column) { return column.name; });
  for (const column of ['media_id', 'media_kind', 'media_mimetype', 'media_duration']) assert.ok(columns.includes(column));
  store.close();
});

test('contatos atualizam o nome da conversa e publicam telefone e username sem sufixo JID', async function () {
  const store = await createStore(path.join(root, 'db', 'contacts.sqlite'));
  store.saveMessage({ id: 'contact-msg', chatId: '15551234567@s.whatsapp.net', name: '15551234567', text: 'Olá', timestamp: 1000, fromMe: false });
  store.saveContact({ id: '15551234567@s.whatsapp.net', phoneNumber: '15551234567@s.whatsapp.net', name: 'Nome salvo', username: 'carlos_user' });
  const chat = store.listChats('')[0];
  assert.equal(chat.name, 'Nome salvo');
  assert.equal(chat.phone_number, '15551234567');
  assert.equal(chat.username, 'carlos_user');
  assert.equal(store.listChats('carlos_user').length, 1);
  store.saveChat({ id: '123@g.us', subject: 'Grupo de teste' });
  assert.equal(store.getChatName('123@g.us'), 'Grupo de teste');
  assert.equal(store.listChats('', 'groups').length, 1);
  assert.equal(store.listChats('', 'contacts').length, 1);
  store.close();
});

test('avatar autenticado e limpeza de armazenamento removem somente cache de mídia conhecido', async function (t) {
  const mediaDir = path.join(root, 'storage-api-media');
  await fs.mkdir(mediaDir, { recursive: true });
  const cachedImage = 'a'.repeat(64) + '.jpg';
  const cachedAudio = 'b'.repeat(64) + '.m4a';
  const unrelatedUpload = '1700000000000-upload.jpg';
  await fs.writeFile(path.join(mediaDir, cachedImage), Buffer.from('img'));
  await fs.writeFile(path.join(mediaDir, cachedAudio), Buffer.from('audio'));
  await fs.writeFile(path.join(mediaDir, unrelatedUpload), Buffer.from('keep'));
  const auth = createHttpAuth({ password: 'storage-password' });
  const avatarBytes = Buffer.from([0xff, 0xd8, 0xff, 0xd9]);
  const store = {
    listChats: function () { return []; },
    hasChat: function (id) { return id === '123@s.whatsapp.net'; }
  };
  const built = createApplication({
    auth,
    session: createFakeSession(),
    store,
    mediaDir,
    frontendDir: path.resolve('frontend'),
    qrCode: QRCode,
    profilePictureFetcher: async function () { return { buffer: avatarBytes, mimetype: 'image/jpeg' }; }
  });
  const server = http.createServer(built.app);
  await new Promise(function (resolve) { server.listen(0, '127.0.0.1', resolve); });
  t.after(async function () { await new Promise(function (resolve) { server.close(resolve); }); });
  const base = 'http://127.0.0.1:' + server.address().port;
  assert.equal((await fetch(base + '/api/storage')).status, 401);
  const login = await fetch(base + '/api/auth/login', {
    method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: base }, body: JSON.stringify({ password: 'storage-password' })
  });
  const cookie = login.headers.get('set-cookie').split(';')[0];

  const avatar = await fetch(base + '/api/chats/123%40s.whatsapp.net/avatar', { headers: { Cookie: cookie } });
  assert.equal(avatar.status, 200);
  assert.match(avatar.headers.get('content-type'), /image\/jpeg/);
  assert.deepEqual(Buffer.from(await avatar.arrayBuffer()), avatarBytes);

  const before = await fetch(base + '/api/storage', { headers: { Cookie: cookie } });
  assert.deepEqual((await before.json()).serverCache, { count: 3, bytes: 12 });
  const cleared = await fetch(base + '/api/storage/clear', {
    method: 'POST', headers: { Cookie: cookie, 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: base }, body: JSON.stringify({})
  });
  assert.deepEqual((await cleared.json()).serverCache, { removed: 3, bytes: 12 });
  assert.equal(await fs.stat(path.join(mediaDir, unrelatedUpload)).then(function () { return true; }), true);
  const after = await fetch(base + '/api/storage', { headers: { Cookie: cookie } });
  assert.deepEqual((await after.json()).serverCache, { count: 0, bytes: 0 });
});

test('o helper encerra um envio sem confirmação no prazo e sinaliza resultado incerto', async function () {
  await assert.rejects(withTimeout(new Promise(function () {}), 20), function (error) {
    assert.equal(error.code, 'SEND_TIMEOUT');
    assert.match(error.message, /dentro de 1 segundo/);
    assert.match(error.message, /pode ter sido enviada/);
    return true;
  });
});

test('áudio recebido é salvo com referência estável e payload privado, sem vazar a chave nos eventos', async function () {
  const store = await createStore(path.join(root, 'db', 'audio.sqlite'));
  const connection = new WhatsAppConnection({ authDirectory: path.join(root, 'audio-auth'), store });
  let eventMessage = null;
  connection.on('message', function (message) { eventMessage = message; });
  const handled = connection.handleMessage({
    key: { remoteJid: '15551234567@s.whatsapp.net', id: 'audio-1', fromMe: false },
    pushName: 'Nome do contato',
    messageTimestamp: 100,
    message: { audioMessage: { mimetype: 'audio/ogg; codecs=opus', seconds: 12, fileLength: 100, mediaKey: Buffer.from('private-media-key'), url: 'https://media.example/audio' } }
  }, 'notify');
  assert.equal(handled, true);
  const saved = store.listMessages('15551234567@s.whatsapp.net', null, 10)[0];
  assert.equal(saved.media_kind, 'audio');
  assert.equal(saved.media_duration, 12);
  assert.match(saved.media_id, /^[a-f0-9]{64}$/);
  const privateRecord = store.getReceivedMedia(saved.media_id);
  const restored = JSON.parse(privateRecord.payload_json, BufferJSON.reviver);
  assert.equal(restored.message.audioMessage.mediaKey.toString(), 'private-media-key');
  assert.equal(JSON.stringify(eventMessage).indexOf('private-media-key'), -1);
  assert.equal(eventMessage.media.id, saved.media_id);
  assert.equal(eventMessage.media.payload, undefined);
  store.close();
});

test('imagem recebida é persistida sem expor o payload privado e entregue pela API autenticada', async function (t) {
  const imageId = 'c'.repeat(64);
  const imageBytes = Buffer.from([0xff, 0xd8, 0xff, 0xd9]);
  const auth = createHttpAuth({ password: 'image-password' });
  const store = {
    listChats: function () { return []; },
    hasChat: function () { return true; },
    getReceivedMedia: function (id) { return id === imageId ? { media_id: imageId, media_kind: 'image', mimetype: 'image/jpeg' } : null; }
  };
  const session = createFakeSession();
  let downloadedID = null;
  session.downloadReceivedImage = async function (id) { downloadedID = id; return { buffer: imageBytes, mimetype: 'image/jpeg' }; };
  const mediaDir = path.join(root, 'image-media');
  await fs.mkdir(mediaDir, { recursive: true });
  const built = createApplication({ auth, session, store, mediaDir, frontendDir: path.resolve('frontend'), qrCode: QRCode });
  const server = http.createServer(built.app);
  await new Promise(function (resolve) { server.listen(0, '127.0.0.1', resolve); });
  t.after(async function () { await new Promise(function (resolve) { server.close(resolve); }); });
  const base = 'http://127.0.0.1:' + server.address().port;
  const login = await fetch(base + '/api/auth/login', {
    method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Requested-With': 'XMLHttpRequest', Origin: base }, body: JSON.stringify({ password: 'image-password' })
  });
  const cookie = login.headers.get('set-cookie').split(';')[0];
  const response = await fetch(base + '/api/media/' + imageId, { headers: { Cookie: cookie } });
  assert.equal(response.status, 200);
  assert.match(response.headers.get('content-type'), /image\/jpeg/);
  assert.deepEqual(Buffer.from(await response.arrayBuffer()), imageBytes);
  assert.equal(downloadedID, imageId);
});

test('imagem recebida fica associada ao histórico para baixar depois', async function () {
  const store = await createStore(path.join(root, 'db', 'image.sqlite'));
  const connection = new WhatsAppConnection({ authDirectory: path.join(root, 'image-auth'), store });
  let eventMessage = null;
  connection.on('message', function (message) { eventMessage = message; });
  const handled = connection.handleMessage({
    key: { remoteJid: '15551234567@s.whatsapp.net', id: 'image-1', fromMe: false },
    pushName: 'Contato',
    messageTimestamp: 200,
    message: { imageMessage: { mimetype: 'image/jpeg', fileLength: 2048, caption: 'Confira esta foto', mediaKey: Buffer.from('private-image-key'), url: 'https://media.example/image' } }
  }, 'notify');
  assert.equal(handled, true);
  const saved = store.listMessages('15551234567@s.whatsapp.net', null, 10)[0];
  assert.equal(saved.media_kind, 'image');
  assert.equal(saved.text, 'Confira esta foto');
  assert.match(saved.media_id, /^[a-f0-9]{64}$/);
  assert.equal(store.getReceivedMedia(saved.media_id).media_kind, 'image');
  assert.equal(JSON.stringify(eventMessage).indexOf('private-image-key'), -1);
  assert.equal(eventMessage.media.kind, 'image');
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
