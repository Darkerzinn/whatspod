(function (global) {
  function request(method, url, data, callback, options) {
    var xhr = new XMLHttpRequest();
    var opts = options || {};
    xhr.open(method, url, true);
    xhr.withCredentials = true;
    xhr.setRequestHeader('X-Requested-With', 'XMLHttpRequest');
    if (!opts.formData && data !== null && typeof data !== 'undefined') xhr.setRequestHeader('Content-Type', 'application/json;charset=UTF-8');
    xhr.onreadystatechange = function () {
      if (xhr.readyState !== 4) return;
      var body = {};
      try { body = xhr.responseText ? JSON.parse(xhr.responseText) : {}; } catch (error) { body = { error: 'Resposta inválida do servidor.' }; }
      callback(xhr.status, body);
    };
    xhr.onerror = function () { callback(0, { error: 'Falha de rede. Verifique a conexão com o servidor.' }); };
    if (opts.formData) xhr.send(data);
    else if (data === null || typeof data === 'undefined') xhr.send();
    else xhr.send(JSON.stringify(data));
    return xhr;
  }

  global.IpodApi = {
    get: function (url, callback) { return request('GET', url, null, callback); },
    post: function (url, data, callback) { return request('POST', url, data, callback); },
    upload: function (url, formData, callback) { return request('POST', url, formData, callback, { formData: true }); }
  };
}(window));
