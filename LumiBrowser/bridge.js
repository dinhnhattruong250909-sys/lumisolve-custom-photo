// Loaded only in LumiSolve's private WKContentWorld.
const lumiNative = data => window.webkit.messageHandlers.lumi.postMessage(data);
const GM_getValue = async (key, fallback) => (await lumiNative({op:'read',key})) ?? fallback;
const GM_setValue = (key, value) => lumiNative({op:'write',key,value});
function GM_xmlhttpRequest(options) {
  const id = crypto.randomUUID();
  let finished = false;
  function finish(handler, value) {
    if (finished) return;
    finished = true;
    handler?.(value);
  }
  lumiNative({op:'request',id,url:options.url,method:options.method,headers:options.headers || {},
    data:options.data || '',responseType:options.responseType || 'text',timeout:options.timeout || 90000})
    .then(result => {
      if (options.responseType === 'blob' && result?.bodyBase64) {
        const binary = atob(result.bodyBase64);
        const bytes = new Uint8Array(binary.length);
        for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
        result.response = new Blob([bytes], {type: result.mimeType || 'application/octet-stream'});
      }
      finish(options.onload, result);
    }, error => finish(options.onerror, error));
  return {abort() {
    if (finished) return;
    lumiNative({op:'abort',id}).catch(() => {});
    finish(options.onabort);
  }};
}
