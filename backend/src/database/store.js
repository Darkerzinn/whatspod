import fs from 'node:fs/promises';
import path from 'node:path';
import Database from 'better-sqlite3';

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
      PRIMARY KEY (chat_id, id),
      FOREIGN KEY (chat_id) REFERENCES chats(id) ON DELETE CASCADE
    );
    CREATE INDEX IF NOT EXISTS messages_chat_time ON messages(chat_id, timestamp DESC);
    CREATE INDEX IF NOT EXISTS chats_recent ON chats(last_message_at DESC);
  `);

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
    INSERT INTO messages (id, chat_id, sender, text, timestamp, from_me, status, participant)
    VALUES (@id, @chat_id, @sender, @text, @timestamp, @from_me, @status, @participant)
    ON CONFLICT(chat_id, id) DO UPDATE SET status = excluded.status
  `);
  const saveTransaction = db.transaction(function (message) {
    const text = String(message.text || '[Mensagem]');
    const existing = db.prepare('SELECT 1 FROM messages WHERE chat_id = ? AND id = ?').get(message.chatId, message.id);
    if (existing) {
      if (message.status) db.prepare('UPDATE messages SET status = ? WHERE chat_id = ? AND id = ?').run(message.status, message.chatId, message.id);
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
      participant: message.participant || ''
    });
  });

  function listChats(search) {
    const term = String(search || '').trim();
    if (!term) return db.prepare('SELECT * FROM chats ORDER BY last_message_at DESC LIMIT 200').all();
    return db.prepare(`SELECT * FROM chats WHERE name LIKE @term OR id LIKE @term OR last_message LIKE @term ORDER BY last_message_at DESC LIMIT 200`).all({ term: '%' + term.replace(/[%_]/g, '\\$&') + '%' });
  }

  function listMessages(chatId, before, limit) {
    const rows = before
      ? db.prepare('SELECT * FROM messages WHERE chat_id = ? AND timestamp < ? ORDER BY timestamp DESC LIMIT ?').all(chatId, before, limit)
      : db.prepare('SELECT * FROM messages WHERE chat_id = ? ORDER BY timestamp DESC LIMIT ?').all(chatId, limit);
    return rows.reverse();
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

  return { db, saveMessage: saveTransaction, listChats, listMessages, markRead, setMessageStatus, hasChat, close: function () { db.close(); } };
}
