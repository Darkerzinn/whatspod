import path from 'node:path';
import fs from 'node:fs/promises';
import fsSync from 'node:fs';
import http from 'node:http';
import https from 'node:https';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { WebSocketServer, WebSocket } from 'ws';
import QRCode from 'qrcode';
import dotenv from 'dotenv';
import { createHttpAuth } from './security/http-auth.js';
import { createStore } from './database/store.js';
import { WhatsAppConnection } from './whatsapp/connection.js';
import { createApplication } from './api/application.js';

const projectRoot = path.resolve(fileURLToPath(new URL('../../', import.meta.url)));
dotenv.config({ path: path.join(projectRoot, '.env') });

function resolveProjectPath(value, fallback) {
  return path.resolve(projectRoot, value || fallback);
}

async function getAppPassword() {
  if (process.env.APP_PASSWORD) return { password: process.env.APP_PASSWORD, explicit: true };
  const filePath = path.join(projectRoot, '.first-run-password');
  try {
    const password = (await fs.readFile(filePath, 'utf8')).trim();
    if (password) return { password, explicit: false };
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
  }
  const password = crypto.randomBytes(24).toString('base64url');
  await fs.writeFile(filePath, password + '\n', { mode: 0o600, flag: 'wx' });
  await fs.chmod(filePath, 0o600);
  return { password, explicit: false };
}

function isLoopback(host) {
  return host === '127.0.0.1' || host === '::1' || host === 'localhost';
}

function attachWebSocket(server, auth, events, session) {
  const wss = new WebSocketServer({ noServer: true, maxPayload: 2048 });
  server.on('upgrade', function (request, socket, head) {
    let url;
    try { url = new URL(request.url, 'http://' + request.headers.host); }
    catch (error) { socket.destroy(); return; }
    if (url.pathname !== '/ws') { socket.destroy(); return; }
    const origin = request.headers.origin;
    if (origin) {
      try {
        const parsed = new URL(origin);
        if (parsed.host !== request.headers.host) { socket.write('HTTP/1.1 403 Forbidden\r\n\r\n'); socket.destroy(); return; }
      } catch (error) { socket.write('HTTP/1.1 403 Forbidden\r\n\r\n'); socket.destroy(); return; }
    }
    if (!auth.isAuthenticated(request)) { socket.write('HTTP/1.1 401 Unauthorized\r\n\r\n'); socket.destroy(); return; }
    wss.handleUpgrade(request, socket, head, function (client) {
      wss.emit('connection', client, request);
    });
  });
  wss.on('connection', function (client) {
    function send(event) {
      if (client.readyState === WebSocket.OPEN) client.send(JSON.stringify(event));
    }
    send({ id: 0, type: 'state', data: session.snapshot() });
    const unsubscribe = events.subscribe(send);
    client.on('close', unsubscribe);
    client.on('error', unsubscribe);
    client.on('message', function () { client.close(1008, 'Somente leitura'); });
  });
  return wss;
}

export async function startServer() {
  const host = process.env.HOST || '127.0.0.1';
  const port = Number(process.env.PORT || 8080);
  const tlsKeyPath = process.env.TLS_KEY_PATH;
  const tlsCertPath = process.env.TLS_CERT_PATH;
  const hasTlsKey = Boolean(tlsKeyPath);
  const hasTlsCert = Boolean(tlsCertPath);
  if (hasTlsKey !== hasTlsCert) throw new Error('Configure TLS_KEY_PATH e TLS_CERT_PATH juntos.');
  if (!isLoopback(host) && (!hasTlsKey || !process.env.APP_PASSWORD)) {
    throw new Error('Acesso fora de loopback exige TLS_KEY_PATH, TLS_CERT_PATH e APP_PASSWORD explícita.');
  }

  const appPassword = await getAppPassword();
  const dbPath = resolveProjectPath(process.env.DB_PATH, 'backend/data/app.sqlite');
  const sessionsDir = resolveProjectPath(process.env.SESSIONS_DIR, 'backend/sessions');
  const mediaDir = resolveProjectPath(process.env.MEDIA_DIR, 'backend/data/media');
  const frontendDir = path.join(projectRoot, 'frontend');
  await fs.mkdir(mediaDir, { recursive: true, mode: 0o700 });
  await fs.chmod(mediaDir, 0o700);
  const store = await createStore(dbPath);
  const session = new WhatsAppConnection({ authDirectory: sessionsDir, store });
  const auth = createHttpAuth({ password: appPassword.password });
  const built = createApplication({ auth, session, store, mediaDir, frontendDir, qrCode: QRCode });

  let server;
  if (hasTlsKey) {
    const key = fsSync.readFileSync(path.resolve(projectRoot, tlsKeyPath));
    const cert = fsSync.readFileSync(path.resolve(projectRoot, tlsCertPath));
    server = https.createServer({ key, cert }, built.app);
  } else {
    server = http.createServer(built.app);
  }
  attachWebSocket(server, auth, built.events, session);

  server.on('error', function () {
    store.close();
    process.exitCode = 1;
  });
  server.listen(port, host, function () {
    const protocol = hasTlsKey ? 'https' : 'http';
    console.log('iPod WhatsApp ouvindo em ' + protocol + '://' + host + ':' + port);
    if (!appPassword.explicit) console.log('Senha inicial criada em .first-run-password (arquivo local protegido; remova após configurar APP_PASSWORD).');
    console.log('A sessão WhatsApp permanece desligada até o operador iniciar o pareamento.');
  });

  const shutdown = async function () {
    server.close();
    try { await session.logout(); } catch (error) {}
    store.close();
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
  return { server, store, session, auth, events: built.events };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  startServer().catch(function (error) {
    console.error('Inicialização falhou: ' + (error.message || 'verifique configuração, permissões e dependências.'));
    process.exitCode = 1;
  });
}
