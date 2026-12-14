import crypto from 'node:crypto';

const COOKIE_NAME = 'ipod_session';
const SESSION_TTL_MS = 8 * 60 * 60 * 1000;

function equalText(left, right) {
  const a = Buffer.from(String(left || ''), 'utf8');
  const b = Buffer.from(String(right || ''), 'utf8');
  if (a.length !== b.length) return false;
  return crypto.timingSafeEqual(a, b);
}

function parseCookies(header) {
  const result = {};
  String(header || '').split(';').forEach(function (part) {
    const separator = part.indexOf('=');
    if (separator < 0) return;
    const name = part.slice(0, separator).trim();
    const rawValue = part.slice(separator + 1).trim();
    let value = rawValue;
    try { value = decodeURIComponent(rawValue); } catch (error) {}
    if (name) result[name] = value;
  });
  return result;
}

export function createHttpAuth(options) {
  const password = options.password;
  const sessions = new Map();
  const attempts = new Map();

  function clearExpired() {
    const now = Date.now();
    sessions.forEach(function (expiresAt, token) {
      if (expiresAt <= now) sessions.delete(token);
    });
    attempts.forEach(function (entry, ip) {
      if (entry.resetAt <= now) attempts.delete(ip);
    });
  }

  function getSession(req) {
    clearExpired();
    const token = parseCookies(req.headers.cookie)[COOKIE_NAME];
    if (!token) return null;
    const expiresAt = sessions.get(token);
    if (!expiresAt || expiresAt <= Date.now()) {
      sessions.delete(token);
      return null;
    }
    sessions.set(token, Date.now() + SESSION_TTL_MS);
    return token;
  }

  function isAuthenticated(req) {
    return Boolean(getSession(req));
  }

  function requireAuth(req, res, next) {
    if (!isAuthenticated(req)) return res.status(401).json({ error: 'Autenticação necessária.' });
    next();
  }

  function requireSameOriginMutation(req, res, next) {
    if (req.get('X-Requested-With') !== 'XMLHttpRequest') {
      return res.status(403).json({ error: 'Requisição de origem não permitida.' });
    }
    const origin = req.get('Origin');
    if (origin) {
      try {
        const parsed = new URL(origin);
        if (parsed.host !== req.get('host') || (parsed.protocol !== 'https:' && parsed.protocol !== 'http:')) {
          return res.status(403).json({ error: 'Origem não permitida.' });
        }
      } catch (error) {
        return res.status(403).json({ error: 'Origem inválida.' });
      }
    }
    next();
  }

  function login(req, res) {
    const ip = req.ip || req.socket.remoteAddress || 'unknown';
    const now = Date.now();
    const current = attempts.get(ip);
    if (current && current.resetAt > now && current.count >= 10) {
      return res.status(429).json({ error: 'Muitas tentativas. Aguarde alguns minutos.' });
    }
    const submitted = req.body && req.body.password;
    if (!equalText(submitted, password)) {
      const entry = current && current.resetAt > now ? current : { count: 0, resetAt: now + 10 * 60 * 1000 };
      entry.count += 1;
      attempts.set(ip, entry);
      return res.status(401).json({ error: 'Senha incorreta.' });
    }
    attempts.delete(ip);
    const token = crypto.randomBytes(32).toString('base64url');
    sessions.set(token, now + SESSION_TTL_MS);
    const secure = req.secure || req.headers['x-forwarded-proto'] === 'https';
    res.setHeader('Set-Cookie', COOKIE_NAME + '=' + encodeURIComponent(token) + '; Path=/; HttpOnly; SameSite=Strict; Max-Age=' + Math.floor(SESSION_TTL_MS / 1000) + (secure ? '; Secure' : ''));
    return res.json({ ok: true });
  }

  function logout(req, res) {
    const token = parseCookies(req.headers.cookie)[COOKIE_NAME];
    if (token) sessions.delete(token);
    res.setHeader('Set-Cookie', COOKIE_NAME + '=; Path=/; HttpOnly; SameSite=Strict; Max-Age=0' + (req.secure ? '; Secure' : ''));
    return res.json({ ok: true });
  }

  return { requireAuth, requireSameOriginMutation, isAuthenticated, login, logout, sessions };
}

export function cookieSessionFromRequest(req) {
  return parseCookies(req.headers.cookie)[COOKIE_NAME] || null;
}
