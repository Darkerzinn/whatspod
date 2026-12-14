(function (global) {
  function hasClass(node, name) {
    return (' ' + node.className + ' ').indexOf(' ' + name + ' ') !== -1;
  }
  function addClass(node, name) {
    if (!hasClass(node, name)) node.className = (node.className ? node.className + ' ' : '') + name;
  }
  function removeClass(node, name) {
    var values = (' ' + node.className + ' ').replace(' ' + name + ' ', ' ');
    node.className = values.replace(/^\s+|\s+$/g, '').replace(/\s+/g, ' ');
  }
  function clear(node) {
    while (node.firstChild) node.removeChild(node.firstChild);
  }
  function text(node, value) {
    node.textContent = value === null || typeof value === 'undefined' ? '' : String(value);
  }

  global.IpodCompat = {
    hasClass: hasClass,
    addClass: addClass,
    removeClass: removeClass,
    clear: clear,
    text: text,
    supportsWebSocket: typeof global.WebSocket !== 'undefined',
    isLegacySafari: /OS 9_/.test(global.navigator.userAgent || '')
  };
}(window));
