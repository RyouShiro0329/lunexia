// 把瀏覽器端的聲音（tools/web/audio.js）離線算成檔案，給沒有瀏覽器的 Android 版用。
// 改了 audio.js、sfx.js 或 sfx/*.mp3 之後重跑：node tools/sfx/render_bank.js（需要 playwright 與 ffmpeg，約一分鐘）。
// 產生 assets/audio/bank.bin（一段一段的 Ogg Vorbis 接在一起）與 bank.json（每段的位置、音量）。由 src/core/native_audio.gd 讀取。
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path'), os = require('os'), { execFileSync } = require('child_process');
const WEB = path.join(__dirname, '../web'), OUT = path.join(__dirname, '../../assets/audio');
const RATE = 44100;

// 以下在網頁裡執行。回傳 [名稱, 取樣率, [左聲道, 右聲道]…] 的 16 位元資料
const inPage = async ({ kind, name, RATE }) => {
  const A = window.LunAudio, b64 = (f) => {
    const n = f[0].length, o = new Int16Array(n * f.length);
    f.forEach((c, k) => { for (let i = 0; i < n; i++) o[i * f.length + k] = Math.max(-32768, Math.min(32767, Math.round(c[i] * 32767))); });
    const u = new Uint8Array(o.buffer); let s = ''; for (let i = 0; i < u.length; i += 32768) s += String.fromCharCode.apply(null, u.subarray(i, i + 32768)); return btoa(s);
  };
  const open = (sec) => {      // 不經過總輸出的壓縮器：Android 版在自己的總輸出上壓一次
    const c = new OfflineAudioContext(2, Math.ceil(sec * RATE), RATE); Object.defineProperty(c, 'state', { value: 'running' });
    A._init(c); const b = A._bus(); b.out.disconnect(); b.out.connect(c.destination); return [c, b];
  };
  const chans = (b) => Array.from({ length: b.numberOfChannels }, (_, i) => b.getChannelData(i));
  if (kind === 'sfx') {
    open(1); await A._rec(); const d = A._dump(), res = [];
    for (const k in d.buf) { const rec = Array.isArray(d.buf[k]), l = rec ? d.buf[k] : [d.buf[k]], lv = (rec ? d.rec : d.noise)[k] || .75, top = Math.max(...[].concat(lv)); res.push({ name: k, level: .8 * top, list: l.map((b, i) => ({ rate: b.sampleRate, ch: b.numberOfChannels, pcm: b64(chans(b).map((c) => c.map((v) => v * (Array.isArray(lv) ? lv[i] / top : 1)))) })) }); }
    return res;
  }
  if (kind === 'song') {      // 連續彈兩遍，取第二遍：開頭就帶著前一遍的餘音
    const S = A._song[name], s = 60 / S.bpm / 4, L = S.len * s, [c, b] = open(L * 2 + .1), hot = name === 'battle' || name === 'boss';
    b.mus.gain.value = 1; const g = c.createGain(), w = c.createGain(); g.gain.value = S.vol; w.gain.value = hot ? .10 : .30; g.connect(b.mus); g.connect(w); w.connect(b.send);
    for (let n = 0; n * s < L * 2 + .1; n++) S.step(n % S.len, n * s, s, g);
    const o = chans(await c.startRendering()), i0 = Math.round(L * RATE), n = i0, m = Math.round(.06 * RATE);
    // 接縫：開頭 0.06 秒由第三遍的開頭淡過來，餘音才不會斷
    const cut = o.map((x) => { const q = x.slice(i0, i0 + n); for (let i = 0; i < m; i++) { const k = i / m; q[i] = x[i0 + i] * k + x[i0 + n + i] * (1 - k); } return q; });
    return [{ name, level: 1, loop: true, list: [{ rate: RATE, ch: 2, pcm: b64(cut) }] }];
  }
  // 環境音：頭尾交疊淡入淡出，變成可以循環的一段
  const len = { forest: 44, cave: 44, water: 9, fire: 16 }[name], x = 3, [c] = open(len + x + 2), d = A._dump();
  if (name === 'water') { d.lp.water.g.value = .34; d.lp.wash.g.value = .05; }
  else if (name === 'fire') {
    d.lp.fire.g.value = .22; const b = A._bus();
    for (let t = .1; t < len + x + 1; t += .04 + Math.random() * .35) { const s = c.createBufferSource(), g = c.createGain(); s.buffer = d.buf.tick; s.playbackRate.value = 1.4 + Math.random() * 1.8; g.gain.value = .04 + .1 * Math.random(); s.connect(g); g.connect(b.amb); s.start(t); }
  } else {
    A.volume(1, 0, 1, 1); A.mood(name); A._tick();
    for (let t = .1; t < len + x + 1.8; t += .1) c.suspend(t).then(() => { A._tick(); c.resume(); });
  }
  const o = chans(await c.startRendering()), i0 = Math.round(1.5 * RATE), n = Math.round(len * RATE), m = Math.round(x * RATE);
  const cut = o.map((s) => { const r = s.slice(i0, i0 + n); for (let i = 0; i < m; i++) { const k = i / m; r[i] = s[i0 + i] * Math.sqrt(k) + s[i0 + n + i] * Math.sqrt(1 - k); } return r; });
  return [{ name: 'amb_' + name, level: 1, loop: true, list: [{ rate: RATE, ch: 2, pcm: b64(cut) }] }];
};

(async () => {
  const srv = http.createServer((q, r) => {
    const f = path.join(WEB, path.normalize(q.url.split('?')[0]).replace(/^\/+/, ''));
    if (q.url === '/') { r.setHeader('Content-Type', 'text/html'); r.end('<script src="sfx.js"></script><script src="audio.js"></script>'); } else fs.readFile(f, (e, d) => { r.statusCode = e ? 404 : 200; r.end(d); });
  }).listen(0);
  const url = `http://127.0.0.1:${srv.address().port}/`, br = await chromium.launch(), tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'bank-'));
  const jobs = [['sfx', ''], ...['title', 'forest', 'cave', 'battle', 'boss', 'win'].map((n) => ['song', n]), ...['forest', 'cave', 'water', 'fire'].map((n) => ['amb', n])];
  const got = await Promise.all(jobs.map(async ([kind, name]) => { const p = await br.newPage(); await p.goto(url); const r = await p.evaluate(inPage, { kind, name, RATE }); await p.close(); return r; }));
  await br.close(); srv.close();
  const index = {}, bin = []; let at = 0;
  for (const e of got.flat()) {
    const key = got[0].includes(e) ? e.name : e.name.startsWith('amb_') ? e.name : 'song_' + e.name;
    index[key] = { level: +e.level.toFixed(3), parts: e.list.map((s, i) => {
      const raw = path.join(tmp, 'a.raw'), ogg = path.join(tmp, 'a.ogg'); fs.writeFileSync(raw, Buffer.from(s.pcm, 'base64'));
      execFileSync('ffmpeg', ['-v', 'error', '-y', '-f', 's16le', '-ar', s.rate, '-ac', s.ch, '-i', raw, '-c:a', 'libvorbis', '-q:a', e.loop ? 3 : 4, '-map_metadata', -1, '-fflags', '+bitexact', '-flags:a', '+bitexact', ogg]);
      const d = fs.readFileSync(ogg), r = [at, d.length]; bin.push(d); at += d.length; return r;
    }) };
  }
  fs.mkdirSync(OUT, { recursive: true });
  fs.writeFileSync(path.join(OUT, 'bank.bin'), Buffer.concat(bin)); fs.writeFileSync(path.join(OUT, 'bank.json'), JSON.stringify(index));
  fs.rmSync(tmp, { recursive: true }); console.log(`${Object.keys(index).length} 種聲音，${at} 位元組`);
})().catch((e) => { console.error(e); process.exit(1); });
