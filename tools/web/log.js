// 留著最近的錯誤，給設定頁的「複製診斷資料」用（src/core/diag.gd）。瀏覽器裡的遊戲讀不到主控台，要在引擎載入之前先接起來。
(() => {
  'use strict';
  const last = [], keep = (s) => { last.push(s); if (last.length > 80) last.shift(); };
  for (const k of ['error', 'warn']) {
    const was = console[k].bind(console);
    console[k] = (...a) => { keep((k === 'warn' ? 'WARNING ' : 'ERROR ') + a.map(String).join(' ')); was(...a); };
  }
  window.addEventListener('error', (e) => keep('Uncaught ' + e.message));
  window.addEventListener('unhandledrejection', (e) => keep('Uncaught ' + e.reason));
  window.LunLog = { take: () => last.join('\n') };
})();
