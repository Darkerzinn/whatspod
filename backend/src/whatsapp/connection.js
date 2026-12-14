import { EventEmitter } from 'node:events';
import fs from 'node:fs';
import makeWASocket, { DisconnectReason } from 'baileys';
import { createBaileysAuthState } from '../security/baileys-auth.js';

function messageText(message) {
  if (!message) return '';
  if (message.ephemeralMessage && message.ephemeralMessage.message) return messageText(message.ephemeralMessage.message);
  if (message.viewOnceMessage && message.viewOnceMessage.message) return messageText(message.viewOnceMessage.message);
  if (message.conversation) return message.conversation;
  if (message.extendedTextMessage && message.extendedTextMessage.text) return message.extendedTextMessage.text;
  if (message.imageMessage) return message.imageMessage.caption || '[Imagem]';
  if (message.videoMessage) return message.videoMessage.caption || '[Vídeo]';
  if (message.audioMessage) return '[Áudio]';
  if (message.documentMessage) return message.documentMessage.fileName || '[Documento]';
  if (message.stickerMessage) return '[Figurinha]';
  if (message.contactMessage) return '[Contato]';
  if (message.locationMessage) return '[Localização]';
  return '';
}

function safeName(message, chatId) {
  if (message.pushName) return String(message.pushName).slice(0, 120);
  return String(chatId).replace(/@(s\.whatsapp\.net|g\.us|lid)$/, '');
}

export class WhatsAppConnection extends EventEmitter {
  constructor(options) {
    super();
    this.authDirectory = options.authDirectory;
    this.store = options.store;
    this.socket = null;
    this.auth = null;
    this.qr = null;
    this.status = 'disconnected';
    this.lastError = null;
    this.updatedAt = Date.now();
    this.retryCount = 0;
    this.retryTimer = null;
    this.qrTimer = null;
    this.generation = 0;
  }

  snapshot() {
    return {
      status: this.status,
      connected: this.status === 'connected',
      qrAvailable: Boolean(this.qr),
      lastError: this.lastError,
      updatedAt: this.updatedAt
    };
  }

  setStatus(status, error) {
    this.status = status;
    this.lastError = error || null;
    this.updatedAt = Date.now();
    this.emit('state', this.snapshot());
  }

  async start(forceRefresh) {
    if (this.status === 'connected' || this.status === 'connecting' || this.status === 'reconnecting') return this.snapshot();
    if (this.status === 'pairing' && !forceRefresh) return this.snapshot();
    if (forceRefresh && this.status === 'pairing') {
      this.generation += 1;
      clearTimeout(this.qrTimer);
      if (this.socket) this.socket.end(undefined);
      this.socket = null;
      this.qr = null;
    }
    clearTimeout(this.retryTimer);
    this.retryCount = 0;
    this.setStatus('connecting');
    if (!this.auth) this.auth = await createBaileysAuthState(this.authDirectory);
    await this.openSocket();
    return this.snapshot();
  }

  async openSocket() {
    const generation = ++this.generation;
    const socket = makeWASocket({
      auth: this.auth.state,
      printQRInTerminal: false,
      browser: ['iPod WhatsApp', 'Safari', '1.0'],
      syncFullHistory: false,
      markOnlineOnConnect: false,
      emitOwnEvents: true
    });
    this.socket = socket;

    socket.ev.on('creds.update', () => {
      this.auth.saveCreds().catch(() => {
        this.lastError = 'Falha ao persistir a sessão cifrada.';
      });
    });

    socket.ev.on('connection.update', (update) => {
      if (generation !== this.generation) return;
      if (update.qr) {
        this.qr = update.qr;
        this.setStatus('pairing');
        clearTimeout(this.qrTimer);
        this.qrTimer = setTimeout(() => {
          if (generation === this.generation) {
            this.qr = null;
            this.updatedAt = Date.now();
            this.emit('qr-expired');
            this.emit('state', this.snapshot());
          }
        }, 60 * 1000);
        this.emit('qr');
      }
      if (update.connection === 'open') {
        this.qr = null;
        clearTimeout(this.qrTimer);
        this.retryCount = 0;
        this.setStatus('connected');
      }
      if (update.connection === 'close') this.handleClose(update, generation);
    });

    socket.ev.on('messages.upsert', (event) => {
      if (generation !== this.generation || !event || !Array.isArray(event.messages)) return;
      event.messages.forEach((message) => this.handleMessage(message, event.type));
    });

    socket.ev.on('messaging-history.set', (event) => {
      if (generation !== this.generation || !event || !Array.isArray(event.messages)) return;
      let count = 0;
      event.messages.forEach((message) => {
        if (this.handleMessage(message, 'append', true)) count += 1;
      });
      this.emit('history-sync', { count });
    });

    socket.ev.on('messages.update', (updates) => {
      if (generation !== this.generation || !Array.isArray(updates)) return;
      updates.forEach((entry) => {
        const key = entry.key || {};
        if (!key.remoteJid || !key.id || !entry.update || typeof entry.update.status === 'undefined') return;
        const statusMap = { 1: 'sent', 2: 'delivered', 3: 'read', 4: 'played' };
        const status = statusMap[entry.update.status] || 'sent';
        this.store.setMessageStatus(key.remoteJid, key.id, status);
        this.emit('message-status', { chatId: key.remoteJid, id: key.id, status });
      });
    });
  }

  handleClose(update, generation) {
    if (generation !== this.generation) return;
    const error = update.lastDisconnect && update.lastDisconnect.error;
    const code = error && error.output && error.output.statusCode;
    const loggedOut = code === DisconnectReason.loggedOut;
    this.socket = null;
    this.qr = null;
    clearTimeout(this.qrTimer);
    if (loggedOut) {
      const oldAuth = this.auth;
      this.auth = null;
      if (oldAuth) oldAuth.clear().catch(() => {});
      this.setStatus('disconnected', 'Sessão desvinculada no WhatsApp. Inicie uma nova vinculação.');
      return;
    }
    if (code === DisconnectReason.restartRequired) {
      this.setStatus('connecting');
      this.openSocket().catch(() => this.scheduleReconnect());
      return;
    }
    this.setStatus('reconnecting', 'Conexão interrompida; tentando reconectar.');
    this.scheduleReconnect();
  }

  scheduleReconnect() {
    clearTimeout(this.retryTimer);
    this.retryCount += 1;
    const delay = Math.min(30000, 1000 * Math.pow(2, Math.min(this.retryCount - 1, 5)));
    this.retryTimer = setTimeout(() => {
      if (!this.auth) {
        createBaileysAuthState(this.authDirectory).then((auth) => {
          this.auth = auth;
          return this.openSocket();
        }).catch(() => this.setStatus('disconnected', 'Não foi possível carregar a sessão.'));
        return;
      }
      this.openSocket().catch(() => this.scheduleReconnect());
    }, delay);
  }

  handleMessage(message, eventType, silent) {
    if (!message || !message.key || !message.key.remoteJid || !message.key.id || !message.message) return false;
    const chatId = message.key.remoteJid;
    const text = messageText(message.message);
    if (!text) return false;
    const fromMe = Boolean(message.key.fromMe);
    const timestamp = Number(message.messageTimestamp || Math.floor(Date.now() / 1000)) * 1000;
    const saved = {
      id: String(message.key.id),
      chatId,
      sender: message.pushName || (fromMe ? 'Você' : chatId),
      name: safeName(message, chatId),
      text: String(text).slice(0, 10000),
      timestamp,
      fromMe,
      status: fromMe ? 'sent' : 'received',
      participant: message.key.participant || '',
      countUnread: !fromMe && eventType === 'notify'
    };
    this.store.saveMessage(saved);
    if (!silent) this.emit('message', saved);
    return true;
  }

  async sendText(chatId, text) {
    if (!this.socket || this.status !== 'connected') throw new Error('WhatsApp não está conectado.');
    if (!this.store.hasChat(chatId)) throw new Error('Conversa não encontrada na lista sincronizada.');
    const body = String(text || '').trim();
    if (!body || body.length > 4000) throw new Error('A mensagem deve ter entre 1 e 4000 caracteres.');
    const response = await this.socket.sendMessage(chatId, { text: body });
    if (response && response.key) {
      this.handleMessage({
        key: response.key,
        pushName: 'Você',
        messageTimestamp: response.messageTimestamp || Math.floor(Date.now() / 1000),
        message: response.message
      }, 'notify');
    }
    return response;
  }

  async sendMedia(chatId, file, caption) {
    if (!this.socket || this.status !== 'connected') throw new Error('WhatsApp não está conectado.');
    if (!this.store.hasChat(chatId)) throw new Error('Conversa não encontrada na lista sincronizada.');
    const stream = fs.createReadStream(file.path);
    let content;
    if (file.mimetype.indexOf('image/') === 0) content = { image: { stream, mimetype: file.mimetype }, caption: caption || '' };
    else if (file.mimetype.indexOf('video/') === 0) content = { video: { stream, mimetype: file.mimetype }, caption: caption || '' };
    else if (file.mimetype.indexOf('audio/') === 0) content = { audio: { stream, mimetype: file.mimetype, ptt: false } };
    else content = { document: { stream, mimetype: file.mimetype, fileName: file.originalname } };
    const response = await this.socket.sendMessage(chatId, content);
    if (response && response.key) {
      this.handleMessage({
        key: response.key,
        pushName: 'Você',
        messageTimestamp: response.messageTimestamp || Math.floor(Date.now() / 1000),
        message: response.message
      }, 'notify');
    }
    return response;
  }

  async logout() {
    this.generation += 1;
    clearTimeout(this.retryTimer);
    clearTimeout(this.qrTimer);
    const socket = this.socket;
    this.socket = null;
    this.qr = null;
    if (socket) {
      try { await socket.logout(); } catch (error) { socket.end(undefined); }
    }
    if (this.auth) await this.auth.clear();
    this.auth = null;
    this.retryCount = 0;
    this.setStatus('disconnected');
  }

  getQr() {
    return this.qr;
  }
}
