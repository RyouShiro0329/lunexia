// 用真的瀏覽器開網頁版，模擬手機點「開始」進遊戲、走路、揮刀，並留下截圖。由 tools/verify.py 呼叫。
// 用法：node tools/verify_web.js <export/web 的位置> <截圖資料夾>（需要 playwright）
const http = require('http'), fs = require('fs'), path = require('path');
let pw;
try { pw = require('playwright'); } catch (e) { pw = require(path.join(require('child_process').execSync('npm root -g').toString().trim(), 'playwright')); }
const [root, out] = process.argv.slice(2);
const TYPE = { '.html': 'text/html', '.js': 'text/javascript', '.mp3': 'audio/mpeg' };
const errors = [];

(async () => {
  const server = http.createServer((q, r) => {
    const f = path.join(root, decodeURIComponent(q.url.split('?')[0]).replace(/\/$/, '/index.html'));
    fs.readFile(f, (e, d) => { r.writeHead(e ? 404 : 200, { 'Content-Type': TYPE[path.extname(f)] || 'application/octet-stream' }); r.end(e ? '' : d); });
  }).listen(0, '127.0.0.1');
  await new Promise((ok) => server.on('listening', ok));
  const browser = await pw.chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  try {
    const page = await browser.newPage({ viewport: { width: 844, height: 390 }, hasTouch: true, isMobile: true });
    page.on('pageerror', (e) => errors.push('頁面錯誤：' + e.message));
    page.on('console', (m) => { if (m.type() === 'error' || /SCRIPT ERROR|SHADER ERROR/.test(m.text())) errors.push(m.text()); });
    page.on('response', (r) => { if (r.status() >= 400 && !/favicon/.test(r.url())) errors.push(r.status() + ' ' + r.url()); });
    const shot = (n) => page.screenshot({ path: path.join(out, n + '.png'), timeout: 60000 });
    await page.goto(`http://127.0.0.1:${server.address().port}/`);
    await page.waitForFunction(() => !document.getElementById('status') || /失敗/.test(document.getElementById('msg').textContent), null, { timeout: 90000 });
    const bad = await page.evaluate(() => document.getElementById('status') && document.getElementById('msg').textContent);
    if (bad) throw new Error(bad);
    await page.waitForTimeout(4000);
    await shot('web_title');
    await page.touchscreen.tap(125, 214);      // 標題的第一顆按鍵「開始冒險」；版面改了就要跟著改
    await page.waitForTimeout(3000);
    await shot('web_pick');
    await page.touchscreen.tap(105, 319);      // 第一次玩會先選角色：左下角那一顆也是「開始冒險」
    await page.waitForTimeout(5000);
    await shot('web_start');
    await page.keyboard.down('w');
    await page.waitForTimeout(3000);
    await page.keyboard.up('w');
    await page.keyboard.press('j', { delay: 100 });
    await page.waitForTimeout(1500);
    await shot('web_play');
  } catch (e) { errors.push(String(e.message || e)); }
  await browser.close();
  server.close();
  for (const e of [...new Set(errors)].slice(0, 20)) console.log('✗ ' + e);
  console.log(errors.length ? '網頁版有錯誤' : '網頁版通過');
  process.exit(errors.length ? 1 : 0);
})();
