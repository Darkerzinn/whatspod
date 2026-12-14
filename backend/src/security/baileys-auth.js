import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import path from 'node:path';
import { BufferJSON, initAuthCreds } from 'baileys';

const STATE_FILE = 'auth-state.enc';
const KEY_FILE = 'master.key';

async function readOrCreateKey(directory) {
  const configured = process.env.AUTH_ENCRYPTION_KEY;
  if (configured) {
    if (!/^[0-9a-fA-F]{64}$/.test(configured)) throw new Error('AUTH_ENCRYPTION_KEY deve conter 64 caracteres hexadecimais.');
    return Buffer.from(configured, 'hex');
  }
  const keyPath = path.join(directory, KEY_FILE);
  try {
    const key = await fs.readFile(keyPath);
    if (key.length !== 32) throw new Error('Chave mestra local inválida.');
    return key;
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
    const key = crypto.randomBytes(32);
    await fs.writeFile(keyPath, key, { mode: 0o600, flag: 'wx' });
    await fs.chmod(keyPath, 0o600);
    return key;
  }
}

function encryptJson(value, key) {
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', key, iv);
  const plain = Buffer.from(JSON.stringify(value, BufferJSON.replacer), 'utf8');
  const ciphertext = Buffer.concat([cipher.update(plain), cipher.final()]);
  const tag = cipher.getAuthTag();
  return Buffer.concat([Buffer.from('IPWA1'), iv, tag, ciphertext]);
}

function decryptJson(buffer, key) {
  if (buffer.length < 33 || buffer.subarray(0, 5).toString('ascii') !== 'IPWA1') throw new Error('Formato de auth state desconhecido.');
  const iv = buffer.subarray(5, 17);
  const tag = buffer.subarray(17, 33);
  const ciphertext = buffer.subarray(33);
  const decipher = crypto.createDecipheriv('aes-256-gcm', key, iv);
  decipher.setAuthTag(tag);
  const plain = Buffer.concat([decipher.update(ciphertext), decipher.final()]).toString('utf8');
  return JSON.parse(plain, BufferJSON.reviver);
}

async function atomicWrite(filePath, data) {
  const temporary = filePath + '.' + process.pid + '.tmp';
  await fs.writeFile(temporary, data, { mode: 0o600 });
  await fs.chmod(temporary, 0o600);
  await fs.rename(temporary, filePath);
}

export async function createBaileysAuthState(directory) {
  await fs.mkdir(directory, { recursive: true, mode: 0o700 });
  await fs.chmod(directory, 0o700);
  const key = await readOrCreateKey(directory);
  const statePath = path.join(directory, STATE_FILE);
  let loaded = null;
  try {
    loaded = decryptJson(await fs.readFile(statePath), key);
  } catch (error) {
    if (error.code !== 'ENOENT') throw new Error('Não foi possível descriptografar a sessão Baileys; preserve o arquivo e a chave mestra.');
  }

  const keyData = loaded && loaded.keys && typeof loaded.keys === 'object' ? loaded.keys : {};
  const state = { creds: loaded && loaded.creds ? loaded.creds : initAuthCreds() };
  let saveQueue = Promise.resolve();

  function persist() {
    const snapshot = { creds: state.creds, keys: keyData };
    saveQueue = saveQueue.then(function () {
      return atomicWrite(statePath, encryptJson(snapshot, key));
    });
    return saveQueue;
  }

  state.keys = {
    get: async function (type, ids) {
      const source = keyData[type] || {};
      const result = {};
      ids.forEach(function (id) {
        if (Object.prototype.hasOwnProperty.call(source, id)) result[id] = source[id];
      });
      return result;
    },
    set: async function (data) {
      Object.keys(data || {}).forEach(function (type) {
        if (!keyData[type]) keyData[type] = {};
        const entries = data[type] || {};
        Object.keys(entries).forEach(function (id) {
          if (entries[id] === null || typeof entries[id] === 'undefined') delete keyData[type][id];
          else keyData[type][id] = entries[id];
        });
      });
      await persist();
    }
  };

  return {
    state,
    saveCreds: function () { return persist(); },
    clear: async function () {
      await saveQueue.catch(function () {});
      await fs.rm(statePath, { force: true });
    }
  };
}
