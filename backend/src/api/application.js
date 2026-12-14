import express from 'express';
import multer from 'multer';
import path from 'node:path';
import fs from 'node:fs/promises';
import { CallService } from '../whatsapp/calls.js';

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
    const chats = store.listChats(String(req.query.search || '').slice(0, 100));
    res.json({ chats });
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
      const message = await session.sendText(chatId, text);
      return res.json({ ok: true, id: message && message.key ? message.key.id : null });
    } catch (error) {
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
      const result = await session.sendMedia(chatId, Object.assign({}, req.file, { originalname: safeOriginalName }), String(req.body.caption || '').slice(0, 1000));
      if (result && result.key) {
        events.publish('media-sent', { chatId, id: result.key.id });
      }
      return res.json({ ok: true, id: result && result.key ? result.key.id : null });
    } catch (error) {
      const status = /não está conectado/i.test(error.message) ? 409 : 400;
      return res.status(status).json({ error: error.message || 'Falha ao enviar arquivo.' });
    } finally {
      await fs.rm(req.file.path, { force: true });
    }
  });

  app.get('/api/media/:mediaId', function (req, res) {
    return res.status(501).json({ error: 'Download e armazenamento de mídia recebida ainda não implementados.' });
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
