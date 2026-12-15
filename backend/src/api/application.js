import express from 'express';
import multer from 'multer';
import crypto from 'node:crypto';
import path from 'node:path';
import fs from 'node:fs/promises';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { CallService } from '../whatsapp/calls.js';

const execFileAsync = promisify(execFile);
const SEND_TIMEOUT_MS = 60000;

export function withTimeout(promise, milliseconds) {
  let timer;
  const timeout = new Promise(function (resolve, reject) {
    timer = setTimeout(function () {
      const seconds = Math.ceil(milliseconds / 1000);
      const unit = seconds === 1 ? 'segundo' : 'segundos';
      const error = new Error('O WhatsApp não confirmou o envio dentro de ' + seconds + ' ' + unit + '. A mensagem pode ter sido enviada; confira a conversa antes de tentar novamente.');
      error.code = 'SEND_TIMEOUT';
      reject(error);
    }, milliseconds);
  });
  return Promise.race([promise, timeout]).finally(function () { clearTimeout(timer); });
}

function audioAssetInfo(mimetype) {
  const baseType = String(mimetype || '').split(';')[0].trim().toLowerCase();
  if (baseType === 'audio/mp4') return { extension: '.m4a', contentType: 'audio/mp4', convert: false };
  if (baseType === 'audio/mpeg') return { extension: '.mp3', contentType: 'audio/mpeg', convert: false };
  return { extension: '.m4a', contentType: 'audio/mp4', convert: true };
}

function imageAssetInfo(mimetype) {
  const baseType = String(mimetype || '').split(';')[0].trim().toLowerCase();
  const types = {
    'image/jpeg': { extension: '.jpg', contentType: 'image/jpeg' },
    'image/png': { extension: '.png', contentType: 'image/png' },
    'image/gif': { extension: '.gif', contentType: 'image/gif' },
    'image/webp': { extension: '.jpg', contentType: 'image/jpeg', convert: true }
  };
  return types[baseType] || null;
}

async function writeImageAsset(mediaDir, mediaId, media, info) {
  const outputPath = path.join(mediaDir, mediaId + info.extension);
  try {
    const existing = await fs.stat(outputPath);
    if (existing.isFile() && existing.size > 0) return outputPath;
  } catch (error) {}
  if (!media || !media.buffer || !media.buffer.length) throw new Error('A imagem está vazia ou indisponível.');
  if (media.buffer.length > 25 * 1024 * 1024) throw new Error('Esta imagem excede o limite de 25 MB.');
  if (info.convert) {
    const inputPath = path.join(mediaDir, mediaId + '.image.webp');
    await fs.writeFile(inputPath, media.buffer, { mode: 0o600 });
    try {
      await execFileAsync('ffmpeg', [
        '-nostdin', '-hide_banner', '-loglevel', 'error', '-y', '-i', inputPath,
        '-frames:v', '1', '-q:v', '3', outputPath
      ], { timeout: 60000, maxBuffer: 1024 * 1024 });
      const output = await fs.stat(outputPath);
      if (!output.isFile() || output.size === 0) throw new Error('A conversão da imagem não gerou um arquivo visualizável.');
      await fs.chmod(outputPath, 0o600).catch(function () {});
      return outputPath;
    } catch (error) {
      await fs.rm(outputPath, { force: true }).catch(function () {});
      if (error.code === 'ENOENT') throw new Error('Para visualizar imagens WebP no iPod, instale FFmpeg no computador que executa o WhatsPod.');
      throw new Error('Não foi possível converter esta imagem WebP para JPEG. Verifique o FFmpeg no computador servidor.');
    } finally {
      await fs.rm(inputPath, { force: true }).catch(function () {});
    }
  }
  await fs.writeFile(outputPath, media.buffer, { mode: 0o600 });
  await fs.chmod(outputPath, 0o600).catch(function () {});
  return outputPath;
}

async function fetchProfilePicture(session, chatId) {
  if (!session.getProfilePictureUrl) return null;
  const source = await session.getProfilePictureUrl(chatId);
  if (!source) return null;
  const url = new URL(source);
  if (url.protocol !== 'https:' || !(url.hostname === 'whatsapp.net' || url.hostname.endsWith('.whatsapp.net'))) {
    throw new Error('O endereço da foto de perfil não pertence ao CDN HTTPS do WhatsApp.');
  }
  const response = await fetch(url, { redirect: 'error', signal: AbortSignal.timeout(12000) });
  if (!response.ok) throw new Error('Não foi possível carregar a foto de perfil do WhatsApp.');
  const mimetype = String(response.headers.get('content-type') || '').split(';')[0].trim().toLowerCase();
  if (!imageAssetInfo(mimetype)) throw new Error('O formato da foto de perfil não é compatível.');
  const declaredLength = Number(response.headers.get('content-length') || 0);
  if (declaredLength > 5 * 1024 * 1024) throw new Error('A foto de perfil excede o limite de 5 MB.');
  const buffer = Buffer.from(await response.arrayBuffer());
  if (!buffer.length || buffer.length > 5 * 1024 * 1024) throw new Error('A foto de perfil está vazia ou excede o limite de 5 MB.');
  return { buffer, mimetype };
}

const MEDIA_CACHE_FILE = /^(?:[a-f0-9]{64}\.(?:jpg|png|gif|m4a|mp3|input|image\.webp)|avatar-[a-f0-9]{64}\.(?:jpg|png|gif))$/i;

async function mediaCacheSummary(mediaDir) {
  await fs.mkdir(mediaDir, { recursive: true, mode: 0o700 });
  const entries = await fs.readdir(mediaDir, { withFileTypes: true });
  let count = 0;
  let bytes = 0;
  for (const entry of entries) {
    if (!entry.isFile() || !MEDIA_CACHE_FILE.test(entry.name)) continue;
    const info = await fs.stat(path.join(mediaDir, entry.name));
    count += 1;
    bytes += info.size;
  }
  return { count, bytes };
}

async function clearMediaCache(mediaDir) {
  await fs.mkdir(mediaDir, { recursive: true, mode: 0o700 });
  const entries = await fs.readdir(mediaDir, { withFileTypes: true });
  let removed = 0;
  let bytes = 0;
  for (const entry of entries) {
    if (!entry.isFile() || !MEDIA_CACHE_FILE.test(entry.name)) continue;
    const filePath = path.join(mediaDir, entry.name);
    const info = await fs.stat(filePath);
    await fs.rm(filePath, { force: true });
    removed += 1;
    bytes += info.size;
  }
  return { removed, bytes };
}

async function downloadStoredMedia(session, mediaId, kind) {
  if (session.downloadReceivedMedia) return session.downloadReceivedMedia(mediaId);
  if (kind === 'image' && session.downloadReceivedImage) return session.downloadReceivedImage(mediaId);
  if (kind === 'audio' && session.downloadReceivedAudio) return session.downloadReceivedAudio(mediaId);
  throw new Error('O backend não consegue baixar esta mídia.');
}

async function writeAudioAsset(mediaDir, mediaId, media, info) {
  const outputPath = path.join(mediaDir, mediaId + info.extension);
  try {
    const existing = await fs.stat(outputPath);
    if (existing.isFile() && existing.size > 0) return outputPath;
  } catch (error) {}

  if (!media || !media.buffer || !media.buffer.length) throw new Error('O áudio está vazio ou indisponível.');
  if (!info.convert) {
    await fs.writeFile(outputPath, media.buffer, { mode: 0o600 });
    await fs.chmod(outputPath, 0o600).catch(function () {});
    return outputPath;
  }

  const inputPath = path.join(mediaDir, mediaId + '.input');
  await fs.writeFile(inputPath, media.buffer, { mode: 0o600 });
  try {
    await execFileAsync('ffmpeg', [
      '-nostdin', '-hide_banner', '-loglevel', 'error', '-y', '-i', inputPath,
      '-vn', '-c:a', 'aac', '-b:a', '96k', '-movflags', '+faststart', '-f', 'ipod', outputPath
    ], { timeout: 60000, maxBuffer: 1024 * 1024 });
    const output = await fs.stat(outputPath);
    if (!output.isFile() || output.size === 0) throw new Error('A conversão de áudio não gerou um arquivo reproduzível.');
    await fs.chmod(outputPath, 0o600).catch(function () {});
    return outputPath;
  } catch (error) {
    await fs.rm(outputPath, { force: true }).catch(function () {});
    if (error.code === 'ENOENT') throw new Error('Para reproduzir áudios Ogg/Opus no iPod, instale FFmpeg no computador que executa o WhatsPod.');
    throw new Error('Não foi possível converter este áudio para M4A. Verifique o FFmpeg no computador servidor.');
  } finally {
    await fs.rm(inputPath, { force: true }).catch(function () {});
  }
}

const ALLOWED_FILES = {
  'image/jpeg': ['.jpg', '.jpeg'],
  'image/png': ['.png'],
  'image/gif': ['.gif'],
  'image/webp': ['.webp'],
  'video/mp4': ['.mp4'],
  'audio/ogg': ['.ogg', '.opus'],
  'audio/mpeg': ['.mp3'],
  'audio/mp4': ['.m4a', '.mp4'],
  'audio/aac': ['.aac'],
  'audio/wav': ['.wav'],
  'application/pdf': ['.pdf'],
  'text/plain': ['.txt'],
  'application/zip': ['.zip']
};

function makeEventHub(session) {
  let nextId = 1;
  const history = [];
  const listeners = new Set();
  function publish(type, data) {
    const event = { id: nextId++, type, data };
    history.push(event);
    if (history.length > 300) history.shift();
    listeners.forEach(function (listener) { listener(event); });
  }
  session.on('state', function (state) { publish('state', state); });
  session.on('qr', function () { publish('qr', session.snapshot()); });
  session.on('qr-expired', function () { publish('qr-expired', {}); });
  session.on('message', function (message) { publish('message', message); });
  session.on('history-sync', function (data) { publish('history-sync', data); });
  session.on('contacts-updated', function (data) { publish('contacts-updated', data); });
  session.on('chat-updated', function (data) { publish('chat-updated', data); });
  session.on('message-status', function (data) { publish('message-status', data); });
  return {
    publish,
    subscribe: function (listener) { listeners.add(listener); return function () { listeners.delete(listener); }; },
    since: function (id) { return history.filter(function (event) { return event.id > id; }); }
  };
}

export function createApplication(options) {
  const app = express();
  const auth = options.auth;
  const session = options.session;
  const store = options.store;
  const events = makeEventHub(session);
  const mediaDir = options.mediaDir;
  const frontendDir = options.frontendDir;
  const qrCode = options.qrCode;
  const callService = options.callService || new CallService();
  const profilePictureFetcher = options.profilePictureFetcher || function (chatId) { return fetchProfilePicture(session, chatId); };

  app.disable('x-powered-by');
  app.set('trust proxy', false);
  app.use(function (req, res, next) {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('Referrer-Policy', 'no-referrer');
    res.setHeader('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');
    res.setHeader('Content-Security-Policy', "default-src 'self'; img-src 'self' data: blob:; style-src 'self'; script-src 'self'; connect-src 'self' ws: wss:; media-src 'self' blob:; object-src 'none'; base-uri 'self'; frame-ancestors 'none'");
    next();
  });
  app.use(express.json({ limit: '32kb', strict: true }));
  app.use(express.urlencoded({ extended: false, limit: '8kb' }));

  app.get('/api/health', function (req, res) { res.json({ ok: true }); });
  app.post('/api/auth/login', auth.requireSameOriginMutation, auth.login);
  app.post('/api/auth/logout', auth.requireAuth, auth.requireSameOriginMutation, auth.logout);

  app.use('/api', function (req, res, next) {
    res.setHeader('Cache-Control', 'no-store, private');
    next();
  });
  app.use('/api', auth.requireAuth);

  app.get('/api/session/status', function (req, res) { res.json(session.snapshot()); });
  app.post('/api/session/start', auth.requireSameOriginMutation, async function (req, res) {
    try {
      const state = await session.start(Boolean(req.body && req.body.refresh));
      res.json(state);
    } catch (error) {
      res.status(500).json({ error: 'Não foi possível iniciar a sessão WhatsApp.' });
    }
  });
  app.get('/api/session/qr', async function (req, res) {
    const qr = session.getQr();
    if (!qr) return res.status(404).json({ error: 'QR temporariamente indisponível ou expirado.' });
    try {
      const dataUrl = await qrCode.toDataURL(qr, { errorCorrectionLevel: 'M', margin: 2, width: 300 });
      res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate, private');
      return res.json({ dataUrl, expiresInSeconds: 60 });
    } catch (error) {
      return res.status(500).json({ error: 'Falha ao gerar QR.' });
    }
  });
  app.post('/api/session/logout', auth.requireSameOriginMutation, async function (req, res) {
    try { await session.logout(); return res.json({ ok: true }); }
    catch (error) { return res.status(500).json({ error: 'Não foi possível encerrar a sessão WhatsApp.' }); }
  });

  app.get('/api/chats', function (req, res) {
    const type = String(req.query.type || 'all');
    if (!['all', 'contacts', 'groups'].includes(type)) return res.status(400).json({ error: 'Filtro de conversas inválido.' });
    const chats = store.listChats(String(req.query.search || '').slice(0, 100), type);
    res.json({ chats });
  });
  app.get('/api/chats/:chatId/avatar', async function (req, res) {
    const chatId = String(req.params.chatId || '');
    if (!chatId || chatId.length > 256 || !store.hasChat(chatId)) return res.status(404).json({ error: 'Conversa não encontrada.' });
    const cacheKey = crypto.createHash('sha256').update(chatId).digest('hex');
    const prefix = 'avatar-' + cacheKey + '.';
    try {
      await fs.mkdir(mediaDir, { recursive: true, mode: 0o700 });
      const now = Date.now();
      const entries = await fs.readdir(mediaDir, { withFileTypes: true });
      for (const entry of entries) {
        if (!entry.isFile() || !entry.name.startsWith(prefix) || !MEDIA_CACHE_FILE.test(entry.name)) continue;
        const filePath = path.join(mediaDir, entry.name);
        const info = await fs.stat(filePath);
        if (now - info.mtimeMs < 24 * 60 * 60 * 1000) {
          const contentType = path.extname(entry.name) === '.png' ? 'image/png' : path.extname(entry.name) === '.gif' ? 'image/gif' : 'image/jpeg';
          res.setHeader('Content-Type', contentType);
          res.setHeader('Cache-Control', 'no-store, private');
          return res.sendFile(filePath);
        }
        await fs.rm(filePath, { force: true });
      }
      const picture = await profilePictureFetcher(chatId);
      if (!picture) return res.status(404).json({ error: 'Este contato não tem foto de perfil disponível.' });
      const info = imageAssetInfo(picture.mimetype);
      if (!info || !picture.buffer || picture.buffer.length > 5 * 1024 * 1024) return res.status(415).json({ error: 'Formato ou tamanho da foto de perfil não compatível.' });
      const outputPath = await writeImageAsset(mediaDir, 'avatar-' + cacheKey, picture, info);
      res.setHeader('Content-Type', info.contentType);
      res.setHeader('Cache-Control', 'no-store, private');
      return res.sendFile(outputPath);
    } catch (error) {
      const status = /não está conectado/i.test(error.message) ? 409 : /FFmpeg/i.test(error.message) ? 503 : 502;
      return res.status(status).json({ error: error.message || 'Não foi possível carregar a foto de perfil.' });
    }
  });
  app.get('/api/storage', async function (req, res) {
    try { return res.json({ serverCache: await mediaCacheSummary(mediaDir) }); }
    catch (error) { return res.status(500).json({ error: 'Não foi possível consultar o armazenamento do servidor.' }); }
  });
  app.post('/api/storage/clear', auth.requireSameOriginMutation, async function (req, res) {
    try { return res.json({ serverCache: await clearMediaCache(mediaDir) }); }
    catch (error) { return res.status(500).json({ error: 'Não foi possível limpar o cache de mídia do servidor.' }); }
  });
  app.get('/api/messages/:chatId', function (req, res) {
    const chatId = String(req.params.chatId || '');
    if (!store.hasChat(chatId)) return res.status(404).json({ error: 'Conversa não encontrada.' });
    const limit = Math.max(1, Math.min(100, Number(req.query.limit) || 50));
    const before = Number(req.query.before) || null;
    res.json({ messages: store.listMessages(chatId, before, limit) });
  });
  app.post('/api/messages/:chatId/read', auth.requireSameOriginMutation, function (req, res) {
    const chatId = String(req.params.chatId || '');
    if (!store.hasChat(chatId)) return res.status(404).json({ error: 'Conversa não encontrada.' });
    store.markRead(chatId);
    events.publish('chat-read', { chatId });
    res.json({ ok: true });
  });
  app.post('/api/messages/send', auth.requireSameOriginMutation, async function (req, res) {
    const chatId = String(req.body && req.body.chatId || '');
    const text = String(req.body && req.body.text || '').trim();
    if (!store.hasChat(chatId)) return res.status(404).json({ error: 'Conversa não encontrada.' });
    if (!text || text.length > 4000) return res.status(400).json({ error: 'A mensagem precisa ter de 1 a 4000 caracteres.' });
    try {
      const message = await withTimeout(session.sendText(chatId, text), SEND_TIMEOUT_MS);
      return res.json({ ok: true, id: message && message.key ? message.key.id : null });
    } catch (error) {
      if (error.code === 'SEND_TIMEOUT') return res.status(504).json({ error: error.message });
      const status = /não está conectado/i.test(error.message) ? 409 : 400;
      return res.status(status).json({ error: error.message || 'Falha ao enviar mensagem.' });
    }
  });

  const upload = multer({
    storage: multer.diskStorage({
      destination: function (req, file, callback) { callback(null, mediaDir); },
      filename: function (req, file, callback) { callback(null, Date.now() + '-' + Math.random().toString(16).slice(2) + path.extname(file.originalname).toLowerCase()); }
    }),
    limits: { fileSize: 12 * 1024 * 1024, files: 1 },
    fileFilter: function (req, file, callback) {
      const extensions = ALLOWED_FILES[file.mimetype];
      const extension = path.extname(file.originalname).toLowerCase();
      if (!extensions || extensions.indexOf(extension) === -1) return callback(new Error('Tipo de arquivo não permitido.'));
      callback(null, true);
    }
  }).single('file');

  app.post('/api/media/upload', auth.requireSameOriginMutation, function (req, res, next) {
    upload(req, res, function (error) {
      if (error) return res.status(error.code === 'LIMIT_FILE_SIZE' ? 413 : 400).json({ error: error.message || 'Upload inválido.' });
      next();
    });
  }, async function (req, res) {
    if (!req.file) return res.status(400).json({ error: 'Selecione um arquivo.' });
    const chatId = String(req.body.chatId || '');
    if (!store.hasChat(chatId)) {
      await fs.rm(req.file.path, { force: true });
      return res.status(404).json({ error: 'Conversa não encontrada.' });
    }
    try {
      const safeOriginalName = path.basename(req.file.originalname).slice(0, 160);
      const voiceNote = String(req.body.voiceNote || '').toLowerCase() === 'true';
      const result = await session.sendMedia(chatId, Object.assign({}, req.file, { originalname: safeOriginalName }), String(req.body.caption || '').slice(0, 1000), { voiceNote });
      const messageId = result && result.key ? String(result.key.id) : null;
      const mediaId = messageId && /^(image|audio)\//i.test(req.file.mimetype)
        ? crypto.createHash('sha256').update(chatId + '|' + messageId).digest('hex')
        : null;
      if (result && result.key) {
        events.publish('media-sent', { chatId, id: messageId, mediaId });
      }
      return res.json({ ok: true, id: messageId, mediaId });
    } catch (error) {
      const status = /não está conectado/i.test(error.message) ? 409 : 400;
      return res.status(status).json({ error: error.message || 'Falha ao enviar arquivo.' });
    } finally {
      await fs.rm(req.file.path, { force: true });
    }
  });

  app.get('/api/media/:mediaId', async function (req, res) {
    const mediaId = String(req.params.mediaId || '');
    if (!/^[a-f0-9]{64}$/.test(mediaId) || !store.getReceivedMedia) return res.status(404).json({ error: 'Mídia não encontrada.' });
    const record = store.getReceivedMedia(mediaId);
    if (!record) return res.status(404).json({ error: 'Mídia não encontrada.' });
    const kind = record.media_kind || (/^image\//i.test(record.mimetype || '') ? 'image' : 'audio');
    const info = kind === 'image' ? imageAssetInfo(record.mimetype) : kind === 'audio' && /^audio\//i.test(record.mimetype || '') ? audioAssetInfo(record.mimetype) : null;
    if (!info) return res.status(415).json({ error: 'Este tipo de mídia ainda não é compatível.' });
    const outputPath = path.join(mediaDir, mediaId + info.extension);
    try {
      let finalPath = outputPath;
      try {
        const existing = await fs.stat(outputPath);
        if (!existing.isFile() || existing.size === 0) finalPath = null;
      } catch (error) { finalPath = null; }
      if (!finalPath) {
        const media = await downloadStoredMedia(session, mediaId, kind);
        finalPath = kind === 'image' ? await writeImageAsset(mediaDir, mediaId, media, info) : await writeAudioAsset(mediaDir, mediaId, media, info);
      }
      res.status(200);
      res.setHeader('Content-Type', info.contentType);
      res.setHeader('Cache-Control', 'no-store, private');
      res.setHeader('X-Content-Type-Options', 'nosniff');
      return res.sendFile(finalPath, function (error) {
        if (error && !res.headersSent) res.status(500).json({ error: 'Não foi possível disponibilizar a mídia.' });
      });
    } catch (error) {
      if (res.headersSent) return;
      const status = /não está conectado/i.test(error.message) ? 409 : /instale FFmpeg/i.test(error.message) ? 503 : 502;
      return res.status(status).json({ error: error.message || 'Não foi possível carregar a mídia.' });
    }
  });
  app.post('/api/calls/start', auth.requireSameOriginMutation, async function (req, res) {
    const result = await callService.start(req.body || {});
    return res.status(result.statusCode).json({ available: result.supported, error: result.error });
  });
  app.post('/api/calls/end', auth.requireSameOriginMutation, async function (req, res) {
    const result = await callService.end(req.body || {});
    return res.status(result.statusCode).json({ available: result.supported, error: result.error });
  });
  app.get('/api/events', function (req, res) {
    const since = Math.max(0, Number(req.query.since) || 0);
    res.json({ events: events.since(since) });
  });

  app.use('/api', function (req, res) { res.status(404).json({ error: 'Endpoint não encontrado.' }); });
  app.use(express.static(frontendDir, { etag: true, maxAge: '1h' }));
  app.get(/.*/, function (req, res) { res.sendFile(path.join(frontendDir, 'index.html')); });
  app.use(function (error, req, res, next) {
    if (res.headersSent) return next(error);
    const status = error.status || 500;
    res.status(status).json({ error: status === 500 ? 'Erro interno do servidor.' : error.message });
  });

  return { app, events };
}
