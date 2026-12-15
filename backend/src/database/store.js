import fs from 'node:fs/promises';
import path from 'node:path';
import Database from 'better-sqlite3';

function phoneFromJid(id) {
  const value = String(id || '');
  return /@s\.whatsapp\.net$/.test(value) ? value.replace(/@s\.whatsapp\.net$/, '') : '';
}

export async function createStore(filePath) {
  const directory = path.dirname(filePath);
  await fs.mkdir(directory, { recursive: true, mode: 0o700 });
  const db = new Database(filePath);
  await fs.chmod(filePath, 0o600).catch(function () {});
  db.pragma('journal_mode = WAL');
  db.pragma('foreign_keys = ON');
  db.exec(`
    CREATE TABLE IF NOT EXISTS chats (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      last_message TEXT NOT NULL DEFAULT '',
      last_message_at INTEGER NOT NULL DEFAULT 0,
      unread_count INTEGER NOT NULL DEFAULT 0
    );
    CREATE TABLE IF NOT EXISTS messages (
      id TEXT NOT NULL,
      chat_id TEXT NOT NULL,
      sender TEXT NOT NULL DEFAULT '',
      text TEXT NOT NULL DEFAULT '',
      timestamp INTEGER NOT NULL,
      from_me INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'received',
      participant TEXT NOT NULL DEFAULT '',
      media_id TEXT NOT NULL DEFAULT '',
      media_kind TEXT NOT NULL DEFAULT '',
      media_mimetype TEXT NOT NULL DEFAULT '',
      media_duration INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (chat_id, id),
      FOREIGN KEY (chat_id) REFERENCES chats(id) ON DELETE CASCADE
    );
    CREATE TABLE IF NOT EXISTS contacts (
      id TEXT PRIMARY KEY,
      phone_number TEXT NOT NULL DEFAULT '',
      name TEXT NOT NULL DEFAULT '',
      notify TEXT NOT NULL DEFAULT '',
      username TEXT NOT NULL DEFAULT '',
      verified_name TEXT NOT NULL DEFAULT '',
      updated_at INTEGER NOT NULL DEFAULT 0
    );
    CREATE TABLE IF NOT EXISTS received_media (
      media_id TEXT PRIMARY KEY,
      chat_id TEXT NOT NULL,
      message_id TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      mimetype TEXT NOT NULL DEFAULT 'audio/ogg',
      duration INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    );
    CREATE INDEX IF NOT EXISTS messages_chat_time ON messages(chat_id, timestamp DESC);
    CREATE INDEX IF NOT EXISTS chats_recent ON chats(last_message_at DESC);
  `);

  const existingMessageColumns = new Set(db.pragma('table_info(messages)').map(function (column) { return column.name; }));
  const migrationColumns = {
    media_id: "TEXT NOT NULL DEFAULT ''",
    media_kind: "TEXT NOT NULL DEFAULT ''",
    media_mimetype: "TEXT NOT NULL DEFAULT ''",
    media_duration: 'INTEGER NOT NULL DEFAULT 0'
  };
  Object.keys(migrationColumns).forEach(function (column) {
    if (!existingMessageColumns.has(column)) db.exec('ALTER TABLE messages ADD COLUMN ' + column + ' ' + migrationColumns[column]);
  });

  const upsertChat = db.prepare(`
    INSERT INTO chats (id, name, last_message, last_message_at, unread_count)
    VALUES (@id, @name, @last_message, @last_message_at, @unread_count)
    ON CONFLICT(id) DO UPDATE SET
      name = CASE WHEN excluded.name != '' THEN excluded.name ELSE chats.name END,
      last_message = CASE WHEN excluded.last_message_at >= chats.last_message_at THEN excluded.last_message ELSE chats.last_message END,
      last_message_at = MAX(chats.last_message_at, excluded.last_message_at),
      unread_count = chats.unread_count + excluded.unread_count
  `);
  const upsertMessage = db.prepare(`
    INSERT INTO messages (id, chat_id, sender, text, timestamp, from_me, status, participant, media_id, media_kind, media_mimetype, media_duration)
    VALUES (@id, @chat_id, @sender, @text, @timestamp, @from_me, @status, @participant, @media_id, @media_kind, @media_mimetype, @media_duration)
    ON CONFLICT(chat_id, id) DO UPDATE SET
      status = excluded.status,
      media_id = CASE WHEN excluded.media_id != '' THEN excluded.media_id ELSE messages.media_id END,
      media_kind = CASE WHEN excluded.media_kind != '' THEN excluded.media_kind ELSE messages.media_kind END,
      media_mimetype = CASE WHEN excluded.media_mimetype != '' THEN excluded.media_mimetype ELSE messages.media_mimetype END,
      media_duration = CASE WHEN excluded.media_duration > 0 THEN excluded.media_duration ELSE messages.media_duration END
  `);
  const upsertContact = db.prepare(`
    INSERT INTO contacts (id, phone_number, name, notify, username, verified_name, updated_at)
    VALUES (@id, @phone_number, @name, @notify, @username, @verified_name, @updated_at)
    ON CONFLICT(id) DO UPDATE SET
      phone_number = CASE WHEN excluded.phone_number != '' THEN excluded.phone_number ELSE contacts.phone_number END,
      name = CASE WHEN excluded.name != '' THEN excluded.name ELSE contacts.name END,
      notify = CASE WHEN excluded.notify != '' THEN excluded.notify ELSE contacts.notify END,
      username = CASE WHEN excluded.username != '' THEN excluded.username ELSE contacts.username END,
      verified_name = CASE WHEN excluded.verified_name != '' THEN excluded.verified_name ELSE contacts.verified_name END,
      updated_at = MAX(contacts.updated_at, excluded.updated_at)
  `);
  const insertMedia = db.prepare(`
    INSERT INTO received_media (media_id, chat_id, message_id, payload_json, mimetype, duration, created_at)
    VALUES (@media_id, @chat_id, @message_id, @payload_json, @mimetype, @duration, @created_at)
    ON CONFLICT(media_id) DO UPDATE SET
      payload_json = CASE WHEN excluded.payload_json != '' THEN excluded.payload_json ELSE received_media.payload_json END,
      mimetype = CASE WHEN excluded.mimetype != '' THEN excluded.mimetype ELSE received_media.mimetype END,
      duration = CASE WHEN excluded.duration > 0 THEN excluded.duration ELSE received_media.duration END
  `);

  const saveTransaction = db.transaction(function (message) {
    const text = String(message.text || '[Mensagem]');
    const media = message.media || null;
    const existing = db.prepare('SELECT 1 FROM messages WHERE chat_id = ? AND id = ?').get(message.chatId, message.id);
    if (existing) {
      upsertMessage.run({
        id: message.id,
        chat_id: message.chatId,
        sender: message.sender || '',
        text,
        timestamp: message.timestamp,
        from_me: message.fromMe ? 1 : 0,
        status: message.status || (message.fromMe ? 'sent' : 'received'),
        participant: message.participant || '',
        media_id: media ? media.id : '',
        media_kind: media ? media.kind : '',
        media_mimetype: media ? media.mimetype : '',
        media_duration: media ? media.duration : 0
      });
      if (media && media.payload) insertMedia.run({
        media_id: media.id,
        chat_id: message.chatId,
        message_id: message.id,
        payload_json: media.payload,
        mimetype: media.mimetype,
        duration: media.duration,
        created_at: Date.now()
      });
      return;
    }
    upsertChat.run({
      id: message.chatId,
      name: message.name || message.chatId,
      last_message: text,
      last_message_at: message.timestamp,
      unread_count: message.fromMe ? 0 : (message.countUnread ? 1 : 0)
    });
    upsertMessage.run({
      id: message.id,
      chat_id: message.chatId,
      sender: message.sender || '',
      text,
      timestamp: message.timestamp,
      from_me: message.fromMe ? 1 : 0,
      status: message.status || (message.fromMe ? 'sent' : 'received'),
      participant: message.participant || '',
      media_id: media ? media.id : '',
      media_kind: media ? media.kind : '',
      media_mimetype: media ? media.mimetype : '',
      media_duration: media ? media.duration : 0
    });
    if (media && media.payload) insertMedia.run({
      media_id: media.id,
      chat_id: message.chatId,
      message_id: message.id,
      payload_json: media.payload,
      mimetype: media.mimetype,
      duration: media.duration,
      created_at: Date.now()
    });
  });

  function saveContact(contact) {
    if (!contact || !contact.id) return;
    const id = String(contact.id);
    const phoneAddress = String(contact.phoneNumber || '');
    const phoneNumber = phoneFromJid(phoneAddress) || phoneAddress || phoneFromJid(id);
    const aliases = [id, contact.phoneNumber, contact.lid].filter(function (value, index, values) {
      return value && values.indexOf(value) === index;
    });
    const data = {
      phone_number: phoneNumber,
      name: String(contact.name || '').slice(0, 120),
      notify: String(contact.notify || '').slice(0, 120),
      username: String(contact.username || '').slice(0, 120),
      verified_name: String(contact.verifiedName || '').slice(0, 120),
      updated_at: Date.now()
    };
    const saveMany = db.transaction(function () {
      aliases.forEach(function (alias) { upsertContact.run(Object.assign({ id: String(alias) }, data)); });
    });
    saveMany();
    const displayName = data.name || data.notify || data.username || data.verified_name;
    if (displayName && !/@g\.us$/.test(id)) {
      aliases.forEach(function (alias) { db.prepare('UPDATE chats SET name = ? WHERE id = ?').run(displayName, String(alias)); });
    }
  }

  function saveChat(chat) {
    if (!chat || !chat.id) return;
    const id = String(chat.id);
    const name = String(chat.subject || chat.name || '').slice(0, 160);
    upsertChat.run({ id, name, last_message: '', last_message_at: 0, unread_count: 0 });
  }

  function saveChatName(chatId, name) {
    if (!chatId || !name) return;
    const id = String(chatId);
    const value = String(name).trim().slice(0, 160);
    if (!value) return;
    upsertChat.run({ id, name: value, last_message: '', last_message_at: 0, unread_count: 0 });
  }

  function getContact(id) {
    return db.prepare('SELECT * FROM contacts WHERE id = ?').get(String(id || '')) || null;
  }

  function getChatName(chatId) {
    const row = db.prepare('SELECT name FROM chats WHERE id = ?').get(String(chatId || ''));
    return row ? row.name : '';
  }

  function listChats(search, type) {
    const term = String(search || '').trim();
    const filters = [];
    const query = `
      SELECT chats.*,
        COALESCE(NULLIF(contacts.phone_number, ''), CASE WHEN chats.id LIKE '%@s.whatsapp.net' THEN substr(chats.id, 1, instr(chats.id, '@') - 1) ELSE '' END, '') AS phone_number,
        COALESCE(contacts.username, '') AS username
      FROM chats LEFT JOIN contacts ON contacts.id = chats.id
    `;
    if (type === 'groups') filters.push("chats.id LIKE '%@g.us'");
    else if (type === 'contacts') filters.push("chats.id NOT LIKE '%@g.us' AND chats.id NOT LIKE '%@broadcast'");
    if (term) filters.push("(chats.name LIKE @term ESCAPE '\\' OR chats.id LIKE @term ESCAPE '\\' OR chats.last_message LIKE @term ESCAPE '\\' OR contacts.username LIKE @term ESCAPE '\\' OR contacts.phone_number LIKE @term ESCAPE '\\')");
    const where = filters.length ? ' WHERE ' + filters.join(' AND ') : '';
    const sql = query + where + ' ORDER BY chats.last_message_at DESC LIMIT 200';
    if (!term) return db.prepare(sql).all();
    return db.prepare(sql).all({ term: '%' + term.replace(/[%_]/g, '\\$&') + '%' });
  }

  function listMessages(chatId, before, limit) {
    const rows = before
      ? db.prepare('SELECT * FROM messages WHERE chat_id = ? AND timestamp < ? ORDER BY timestamp DESC LIMIT ?').all(chatId, before, limit)
      : db.prepare('SELECT * FROM messages WHERE chat_id = ? ORDER BY timestamp DESC LIMIT ?').all(chatId, limit);
    return rows.reverse();
  }

  function getReceivedMedia(mediaId) {
    return db.prepare('SELECT received_media.media_id, received_media.chat_id, received_media.message_id, received_media.payload_json, received_media.mimetype, received_media.duration, received_media.created_at, messages.media_kind FROM received_media LEFT JOIN messages ON messages.chat_id = received_media.chat_id AND messages.id = received_media.message_id WHERE received_media.media_id = ?').get(String(mediaId || '')) || null;
  }

  function markRead(chatId) {
    db.prepare('UPDATE chats SET unread_count = 0 WHERE id = ?').run(chatId);
  }

  function setMessageStatus(chatId, messageId, status) {
    db.prepare('UPDATE messages SET status = ? WHERE chat_id = ? AND id = ?').run(status, chatId, messageId);
  }

  function hasChat(chatId) {
    return Boolean(db.prepare('SELECT 1 FROM chats WHERE id = ?').get(chatId));
  }

  return {
    db,
    saveMessage: saveTransaction,
    saveContact,
    saveChat,
    saveChatName,
    getContact,
    getChatName,
    getReceivedMedia,
    listChats,
    listMessages,
    markRead,
    setMessageStatus,
    hasChat,
    close: function () { db.close(); }
  };
}
