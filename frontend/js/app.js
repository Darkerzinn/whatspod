(function (global) {
  var currentChat = null;
  var lastEventId = 0;
  var socket = null;
  var pollTimer = null;
  var statusTimer = null;
  var reconnectTimer = null;
  var reconnectDelay = 1000;
  var activeScreen = 'login-screen';
  var knownChats = [];

  function byId(id) { return document.getElementById(id); }
  function show(id) { IpodCompat.removeClass(byId(id), 'hidden'); }
  function hide(id) { IpodCompat.addClass(byId(id), 'hidden'); }
  function toast(message) {
    var node = byId('toast');
    IpodCompat.text(node, message);
    show('toast');
    global.setTimeout(function () { hide('toast'); }, 2800);
  }
  function screen(id, title) {
    var screens = ['login-screen', 'pair-screen', 'chats-screen', 'conversation-screen', 'settings-screen'];
    var i;
    for (i = 0; i < screens.length; i += 1) hide(screens[i]);
    show(id);
    activeScreen = id;
    IpodCompat.text(byId('screen-title'), title || 'WhatsPod');
    if (id === 'conversation-screen' || id === 'settings-screen') show('back-button');
    else hide('back-button');
  }
  function setStatus(status, error) {
    var node = byId('status-strip');
    node.className = 'status-strip status-' + status;
    if (status === 'connected') IpodCompat.text(node, 'Conectado');
    else if (status === 'pairing') IpodCompat.text(node, 'Aguardando leitura do QR');
    else if (status === 'connecting' || status === 'reconnecting') IpodCompat.text(node, 'Conectando…');
    else IpodCompat.text(node, 'Desconectado');
    IpodCompat.text(byId('settings-connection'), 'Estado: ' + status);
    if (error) IpodCompat.text(byId('pair-status'), error);
  }
  function apiError(status, body) {
    if (status === 401) {
      disconnectRealtime();
      screen('login-screen', 'WhatsPod');
      return 'Sessão do painel expirada. Entre novamente.';
    }
    return body && body.error ? body.error : 'Erro ao falar com o servidor.';
  }
  function checkSession() {
    IpodApi.get('/api/session/status', function (status, body) {
      if (status === 401) { screen('login-screen', 'WhatsPod'); return; }
      if (status < 200 || status >= 300) { screen('login-screen', 'WhatsPod'); return; }
      setStatus(body.status, body.lastError);
      if (body.connected) {
        if (activeScreen === 'login-screen' || activeScreen === 'pair-screen') screen('chats-screen', 'WhatsPod');
        if (activeScreen === 'chats-screen') loadChats(byId('search-input').value);
        connectRealtime();
      } else {
        screen('pair-screen', 'Conectar');
        if (body.qrAvailable) loadQr();
        if (body.status === 'pairing') show('refresh-qr');
      }
    });
  }
  function loadQr() {
    IpodApi.get('/api/session/qr', function (status, body) {
      if (status === 401) { apiError(status, body); return; }
      if (status === 200 && body.dataUrl) {
        byId('qr-image').src = body.dataUrl;
        show('qr-image');
        hide('qr-placeholder');
        show('refresh-qr');
      } else {
        hide('qr-image');
        show('qr-placeholder');
      }
    });
  }
  function beginPairing(force) {
    IpodApi.post('/api/session/start', { refresh: Boolean(force) }, function (status, body) {
      if (status < 200 || status >= 300) { toast(apiError(status, body)); return; }
      setStatus(body.status, body.lastError);
      if (body.connected) { screen('chats-screen', 'WhatsPod'); loadChats(); connectRealtime(); }
      else {
        screen('pair-screen', 'Conectar');
        IpodCompat.text(byId('pair-status'), 'Preparando QR…');
        show('refresh-qr');
        global.setTimeout(loadQr, 1200);
      }
    });
  }
  function loadChats(search) {
    var url = '/api/chats';
    if (search) url += '?search=' + encodeURIComponent(search);
    IpodApi.get(url, function (status, body) {
      if (status < 200 || status >= 300) { toast(apiError(status, body)); return; }
      knownChats = body.chats || [];
      renderChats(knownChats);
    });
  }
  function chatTitle(chat) {
    var name = String(chat.name || '').replace(/^\s+|\s+$/g, '');
    var rawId = String(chat.id || '').replace(/@(s\.whatsapp\.net|g\.us|lid)$/, '');
    var phone = String(chat.phone_number || '').replace(/^\s+|\s+$/g, '');
    if (name && name !== rawId && name !== chat.id) return name;
    return chat.username || phone || name || chat.id || 'Conversa';
  }
  function chatSubtitle(chat) {
    if (chat.phone_number) return String(chat.phone_number);
    if (chat.username) return '@' + String(chat.username).replace(/^@/, '');
    return String(chat.id || '');
  }
  function renderChats(chats) {
    var list = byId('chat-list');
    IpodCompat.clear(list);
    if (!chats.length) { show('empty-chats'); return; }
    hide('empty-chats');
    chats.forEach(function (chat) {
      var row = document.createElement('button');
      var avatar = document.createElement('span');
      var content = document.createElement('span');
      var name = document.createElement('span');
      var preview = document.createElement('span');
      var meta = document.createElement('span');
      row.className = 'chat-row';
      row.type = 'button';
      avatar.className = 'avatar';
      IpodCompat.text(avatar, String(chatTitle(chat) || '?').substring(0, 1).toUpperCase());
      content.className = 'chat-content';
      name.className = 'chat-name';
      IpodCompat.text(name, chatTitle(chat));
      preview.className = 'chat-preview';
      IpodCompat.text(preview, chat.last_message || '');
      content.appendChild(name);
      content.appendChild(preview);
      meta.className = 'chat-meta';
      IpodCompat.text(meta, timeLabel(chat.last_message_at));
      if (Number(chat.unread_count) > 0) {
        var badge = document.createElement('span');
        badge.className = 'unread-badge';
        IpodCompat.text(badge, String(chat.unread_count));
        meta.appendChild(badge);
      }
      row.appendChild(avatar);
      row.appendChild(content);
      row.appendChild(meta);
      row.onclick = function () { openChat(chat); };
      list.appendChild(row);
    });
  }
  function timeLabel(timestamp) {
    var date = new Date(Number(timestamp || 0));
    if (!timestamp || isNaN(date.getTime())) return '';
    var hours = date.getHours();
    var minutes = date.getMinutes();
    return (hours < 10 ? '0' : '') + hours + ':' + (minutes < 10 ? '0' : '') + minutes;
  }
  function openChat(chat) {
    currentChat = chat;
    IpodCompat.text(byId('conversation-name'), chatTitle(chat));
    IpodCompat.text(byId('conversation-subtitle'), chatSubtitle(chat));
    screen('conversation-screen', chatTitle(chat));
    loadMessages(chat.id);
    IpodApi.post('/api/messages/' + encodeURIComponent(chat.id) + '/read', {}, function () {});
  }
  function refreshCurrentChatName() {
    if (!currentChat) return;
    var chatId = currentChat.id;
    IpodApi.get('/api/chats?search=' + encodeURIComponent(chatId), function (status, body) {
      if (status !== 200) return;
      var chats = body.chats || [];
      var i;
      for (i = 0; i < chats.length; i += 1) {
        if (chats[i].id === chatId) {
          currentChat = chats[i];
          IpodCompat.text(byId('conversation-name'), chatTitle(currentChat));
          IpodCompat.text(byId('conversation-subtitle'), chatSubtitle(currentChat));
          return;
        }
      }
    });
  }
  function loadMessages(chatId) {
    IpodApi.get('/api/messages/' + encodeURIComponent(chatId) + '?limit=50', function (status, body) {
      if (status < 200 || status >= 300) { toast(apiError(status, body)); return; }
      renderMessages(body.messages || []);
    });
  }
  function renderMessages(messages) {
    var list = byId('message-list');
    IpodCompat.clear(list);
    messages.forEach(function (message) { appendMessage(message, false); });
    list.scrollTop = list.scrollHeight;
  }
  function appendMessage(message, scroll) {
    if (!currentChat || message.chatId !== currentChat.id) return;
    var list = byId('message-list');
    var messageId = message.id || '';
    var existing = list.firstChild;
    while (existing) {
      if (messageId && existing.getAttribute('data-message-id') === String(messageId)) return;
      existing = existing.nextSibling;
    }
    var row = document.createElement('div');
    var bubble = document.createElement('div');
    var body = document.createElement('div');
    var meta = document.createElement('div');
    row.className = 'message-row ' + (message.from_me ? 'outgoing' : 'incoming');
    if (messageId) row.setAttribute('data-message-id', String(messageId));
    bubble.className = 'bubble';
    body.className = 'message-body';
    if (message.media_kind === 'audio' && message.media_id) {
      var audioLabel = 'Áudio';
      if (Number(message.media_duration) > 0) {
        var seconds = Number(message.media_duration);
        audioLabel += ' (' + Math.floor(seconds / 60) + ':' + (seconds % 60 < 10 ? '0' : '') + (seconds % 60) + ')';
      }
      IpodCompat.text(body, audioLabel);
      var player = document.createElement('audio');
      player.className = 'audio-player';
      player.controls = true;
      player.preload = 'none';
      player.src = '/api/media/' + encodeURIComponent(message.media_id);
      body.appendChild(player);
    } else {
      IpodCompat.text(body, message.text || '');
    }
    meta.className = 'message-meta';
    IpodCompat.text(meta, timeLabel(message.timestamp) + (message.from_me ? '  ' + statusMark(message.status) : ''));
    bubble.appendChild(body);
    bubble.appendChild(meta);
    row.appendChild(bubble);
    list.appendChild(row);
    if (scroll !== false) list.scrollTop = list.scrollHeight;
  }
  function statusMark(status) {
    if (status === 'read' || status === 'played') return '✓✓';
    if (status === 'delivered') return '✓✓';
    if (status === 'sent') return '✓';
    return '…';
  }
  function sendMessage(event) {
    event.preventDefault();
    if (!currentChat) return;
    var input = byId('message-input');
    var body = input.value;
    if (!body || !body.replace(/^\s+|\s+$/g, '')) return;
    byId('send-button').disabled = true;
    IpodApi.post('/api/messages/send', { chatId: currentChat.id, text: body }, function (status, response) {
      byId('send-button').disabled = false;
      if (status < 200 || status >= 300) { toast(apiError(status, response)); return; }
      input.value = '';
      loadMessages(currentChat.id);
      loadChats(byId('search-input').value);
    }, { timeout: 75000, timeoutMessage: 'Sem confirmação do servidor. Confira se a mensagem apareceu antes de tentar novamente.' });
  }
  function uploadMedia() {
    var file = byId('media-input').files && byId('media-input').files[0];
    if (!file || !currentChat) { toast('Escolha um arquivo e abra uma conversa.'); return; }
    var form = new FormData();
    form.append('chatId', currentChat.id);
    form.append('file', file, file.name);
    if (typeof global.FileReader === 'undefined') { toast('Este navegador não permite enviar o arquivo selecionado.'); return; }
    IpodCompat.text(byId('upload-status'), 'Enviando…');
    IpodApi.upload('/api/media/upload', form, function (status, body) {
      IpodCompat.text(byId('upload-status'), '');
      if (status < 200 || status >= 300) { toast(apiError(status, body)); return; }
      byId('media-input').value = '';
      toast('Arquivo enviado.');
      loadMessages(currentChat.id);
    });
  }
  function updateStateEvent(data) {
    setStatus(data.status, data.lastError);
    if (data.connected) {
      if (activeScreen === 'login-screen' || activeScreen === 'pair-screen') screen('chats-screen', 'WhatsPod');
      if (activeScreen === 'chats-screen') loadChats(byId('search-input').value);
      else if (activeScreen === 'conversation-screen' && currentChat) loadMessages(currentChat.id);
    } else if (activeScreen !== 'login-screen' && activeScreen !== 'settings-screen') {
      screen('pair-screen', 'Conectar');
      if (data.qrAvailable) loadQr();
    }
  }
  function handleEvent(event) {
    if (!event) return;
    if (event.id) lastEventId = Math.max(lastEventId, Number(event.id));
    if (event.type === 'state') updateStateEvent(event.data);
    else if (event.type === 'qr' && activeScreen === 'pair-screen') loadQr();
    else if (event.type === 'message') {
      if (event.data && currentChat && event.data.chatId === currentChat.id) appendMessage({
        chatId: event.data.chatId,
        id: event.data.id,
        text: event.data.text,
        timestamp: event.data.timestamp,
        from_me: event.data.fromMe,
        status: event.data.status,
        media_id: event.data.media ? event.data.media.id : '',
        media_kind: event.data.media ? event.data.media.kind : '',
        media_mimetype: event.data.media ? event.data.media.mimetype : '',
        media_duration: event.data.media ? event.data.media.duration : 0
      });
      loadChats(byId('search-input').value);
    } else if ((event.type === 'history-sync' || event.type === 'contacts-updated' || event.type === 'chat-updated') && activeScreen === 'chats-screen') loadChats(byId('search-input').value);
    else if ((event.type === 'contacts-updated' || event.type === 'chat-updated') && activeScreen === 'conversation-screen' && currentChat && event.data && event.data.id === currentChat.id) refreshCurrentChatName();
    else if (event.type === 'message-status' && currentChat && event.data.chatId === currentChat.id) loadMessages(currentChat.id);
  }
  function connectRealtime() {
    if (socket) return;
    if (typeof global.WebSocket !== 'undefined') {
      try {
        var scheme = global.location.protocol === 'https:' ? 'wss://' : 'ws://';
        socket = new global.WebSocket(scheme + global.location.host + '/ws');
        socket.onopen = function () {
          reconnectDelay = 1000;
          if (pollTimer) { global.clearInterval(pollTimer); pollTimer = null; }
          if (activeScreen === 'conversation-screen' && currentChat) loadMessages(currentChat.id);
          else if (activeScreen === 'chats-screen') loadChats(byId('search-input').value);
        };
        socket.onmessage = function (event) {
          try { handleEvent(JSON.parse(event.data)); } catch (error) {}
        };
        socket.onclose = function () { socket = null; startPolling(); scheduleReconnect(); };
        socket.onerror = function () { if (socket) socket.close(); };
        return;
      } catch (error) { socket = null; }
    }
    startPolling();
  }
  function startPolling() {
    if (pollTimer) return;
    pollTimer = global.setInterval(function () {
      IpodApi.get('/api/events?since=' + lastEventId, function (status, body) {
        if (status !== 200) return;
        (body.events || []).forEach(handleEvent);
      });
    }, 4000);
  }
  function scheduleReconnect() {
    if (reconnectTimer) return;
    reconnectTimer = global.setTimeout(function () {
      reconnectTimer = null;
      if (activeScreen !== 'login-screen') {
        connectRealtime();
        reconnectDelay = Math.min(reconnectDelay * 2, 30000);
      }
    }, reconnectDelay);
  }
  function disconnectRealtime() {
    if (socket) { socket.onclose = null; socket.close(); socket = null; }
    if (pollTimer) { global.clearInterval(pollTimer); pollTimer = null; }
    if (statusTimer) { global.clearInterval(statusTimer); statusTimer = null; }
    if (reconnectTimer) { global.clearTimeout(reconnectTimer); reconnectTimer = null; }
  }
  function logoutSession() {
    IpodApi.post('/api/session/logout', {}, function (status, body) {
      if (status < 200 || status >= 300) { toast(apiError(status, body)); return; }
      disconnectRealtime();
      currentChat = null;
      screen('pair-screen', 'Conectar');
      setStatus('disconnected');
    });
  }
  function logoutApp() {
    IpodApi.post('/api/auth/logout', {}, function () {
      disconnectRealtime();
      screen('login-screen', 'WhatsPod');
    });
  }
  function installHandlers() {
    byId('login-form').onsubmit = function (event) {
      event.preventDefault();
      IpodApi.post('/api/auth/login', { password: byId('password-input').value }, function (status, body) {
        if (status < 200 || status >= 300) { IpodCompat.text(byId('login-error'), body.error || 'Não foi possível entrar.'); return; }
        byId('password-input').value = '';
        IpodCompat.text(byId('login-error'), '');
        checkSession();
      });
    };
    byId('start-session').onclick = function () { beginPairing(false); };
    byId('refresh-qr').onclick = function () { beginPairing(true); };
    byId('send-form').onsubmit = sendMessage;
    byId('upload-button').onclick = uploadMedia;
    byId('settings-button').onclick = function () {
      if (activeScreen === 'login-screen') return;
      screen('settings-screen', 'Configurações');
    };
    byId('back-button').onclick = function () {
      if (currentChat) { currentChat = null; screen('chats-screen', 'WhatsPod'); loadChats(byId('search-input').value); }
      else screen('chats-screen', 'WhatsPod');
    };
    byId('logout-session').onclick = logoutSession;
    byId('logout-app').onclick = logoutApp;
    byId('search-input').onkeyup = function () { loadChats(this.value); };
  }

  global.onload = function () {
    installHandlers();
    checkSession();
    statusTimer = global.setInterval(function () {
      if (activeScreen !== 'login-screen') checkSession();
    }, 10000);
  };
}(window));
