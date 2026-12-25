// 招式圖示用的特效筆：火、煙、雷、龍捲風、裂痕、法陣，還有會擺姿勢的發光人影。在瀏覽器裡跑，由 pics.js 載入。
// 用法：const fx = picsFx(brush)；brush 是 pics.js 的基本筆（thing、slash、streak…）。
/* exported picsFx */
function picsFx(B) {
  const { S, TAU, RAD, img, paper, filled, thing, slash, streak } = B;
  const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
  const mix = (a, b, t) => a + (b - a) * t;
  const step = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
  const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));

  // ---------- 雜訊 ----------
  const TAB = new Float32Array(65536);
  { let s = 77; for (let i = 0; i < 65536; i++) TAB[i] = (s = s * 16807 % 2147483647) / 2147483647; }
  const cell = (i, j) => TAB[(i & 255) * 256 + (j & 255)];
  const noise = (u, v) => {
    const i = Math.floor(u), j = Math.floor(v), a = u - i, b = v - j, p = a * a * (3 - 2 * a), q = b * b * (3 - 2 * b);
    return mix(mix(cell(i, j), cell(i + 1, j), p), mix(cell(i, j + 1), cell(i + 1, j + 1), p), q);
  };
  const fbm = (u, v, n = 5) => { let r = 0, a = 0.5, t = 0; for (let k = 0; k < n; k++) { r += a * noise(u, v); t += a; a /= 2; u = u * 2.03 + 17; v = v * 2.03 + 9; } return r / t; };

  // 逐點算出來的貼圖，算過就留著
  const kept = {};
  const tex = (key, w, h, fn) => {
    if (kept[key]) return kept[key];
    const c = Object.assign(document.createElement('canvas'), { width: w, height: h }), y = c.getContext('2d'), d = y.createImageData(w, h);
    for (let j = 0, k = 0; j < h; j++) for (let i = 0; i < w; i++, k += 4) {
      const [r, g, b, a] = fn((i + 0.5) / w * 2 - 1, (j + 0.5) / h * 2 - 1);
      d.data[k] = r; d.data[k + 1] = g; d.data[k + 2] = b; d.data[k + 3] = a * 255;
    }
    y.putImageData(d, 0, 0);
    return kept[key] = c;
  };
  const put = (x, c, cx, cy, w, h, rot = 0, mode = 'source-over', a = 1) => {
    x.save();
    x.translate(cx, cy);
    x.rotate(rot * RAD);
    x.globalCompositeOperation = mode;
    x.globalAlpha = a;
    x.drawImage(c, -w / 2, -h / 2, w, h);
    x.restore();
  };

  // ---------- 火 ----------
  const HEAT = {
    fire: ['#1a0200', '#a81a04', '#ff7010', '#ffd050', '#fffbe6'],
    blue: ['#00081a', '#0a3cb0', '#2a96ff', '#9fe0ff', '#ffffff'],
    violet: ['#0c0018', '#5a14b0', '#a050ff', '#e0b0ff', '#ffffff'],
    green: ['#00140c', '#0a7048', '#30d890', '#b0ffd8', '#ffffff'],
    red: ['#140000', '#7a0408', '#e81c20', '#ff8a70', '#fff0ea'],
    gold: ['#140a00', '#8a5008', '#f0a020', '#ffe08a', '#fffdf0'],
  };
  const heat = (pal, t) => {
    const l = HEAT[pal].map(rgb), k = clamp(t) * 3.999, i = Math.floor(k);
    return l[i].map((v, c) => mix(v, l[i + 1][c], k - i));
  };
  // 一條火舌：(cx, cy) 是根部，往上燒；rot 轉方向
  const flame = (x, cx, cy, w, h, { pal = 'fire', rot = 0, seed = 0, a = 1 } = {}) => {
    const c = tex(`flame${pal}${seed}`, 192, 384, (u, q) => {
      const v = (1 - q) / 2, s = seed * 13.7;
      const uu = u + (fbm(u * 1.3 + s, v * 3 - s, 4) - 0.5) * 1.7 * v ** 0.8;
      const wide = 0.86 * Math.max(0.001, 1 - v) ** 0.72 * step(-0.05, 0.16, v);
      const t = 1 - Math.abs(uu) / Math.max(wide, 0.001) + (fbm(u * 2.6 + s, v * 4.2 + s, 5) - 0.52) * (0.9 + 1.3 * v);
      return [...heat(pal, 0.12 + t * 0.95 - v * 0.12), step(0.02, 0.3, t)];
    });
    x.save();
    x.translate(cx, cy);
    x.rotate(rot * RAD);
    x.globalAlpha = a;
    x.globalCompositeOperation = 'screen';
    x.filter = 'blur(18px)';
    x.drawImage(c, -w / 2, -h, w, h);
    x.filter = 'none';
    x.globalCompositeOperation = 'source-over';
    x.drawImage(c, -w / 2, -h, w, h);
    x.restore();
  };
  // 火球：dir 是飛的方向（0 往右、90 往上），tail 是尾巴長度
  const fireball = (x, cx, cy, r, { pal = 'fire', dir = 0, tail = 0, seed = 1 } = {}) => {
    if (tail) flame(x, cx + Math.cos(dir * RAD) * r * 0.5, cy - Math.sin(dir * RAD) * r * 0.5, r * 2.5, tail, { pal, rot: 270 - dir, seed });
    put(x, tex(`ball${pal}${seed}`, 256, 256, (u, v) => {
      const d = Math.hypot(u, v), g = Math.atan2(v, u);
      const t = 1.16 - d * 1.35 + (fbm(u * 3 + seed * 9, v * 3 + Math.cos(g) * 0.4, 5) - 0.5) * 1.1;
      return [...heat(pal, t), step(0.05, 0.3, t)];
    }), cx, cy, r * 2.9, r * 2.9);
  };
  const glowAt = (x, cx, cy, r, col, a = 0.8) => {
    x.save();
    x.globalCompositeOperation = 'screen';
    x.globalAlpha = a;
    const g = x.createRadialGradient(cx, cy, 0, cx, cy, r);
    g.addColorStop(0, col);
    g.addColorStop(1, `rgba(${rgb(col.length === 4 ? '#ffffff' : col)},0)`);
    x.fillStyle = g;
    x.fillRect(cx - r, cy - r, r * 2, r * 2);
    x.restore();
  };

  // ---------- 煙、雲 ----------
  const cloud = (x, cx, cy, w, h, { hi = '#e8ecf4', lo = '#3a4050', a = 1, seed = 0, rot = 0 } = {}) => {
    const A = rgb(hi), D = rgb(lo), s = seed * 7.3;
    put(x, tex(`cloud${hi}${lo}${seed}`, 256, 256, (u, v) => {
      const f = (p, q) => 1 - Math.hypot(p, q) + (fbm(p * 2.4 + s, q * 2.4 + s, 6) - 0.5) * 1.25;
      const t = f(u, v), l = clamp(0.45 + (t - f(u - 0.07, v - 0.09)) * 3.2 - v * 0.28);
      return [...A.map((c, i) => mix(D[i], c, l)), step(0.12, 0.46, t)];
    }), cx, cy, w, h, rot, 'source-over', a);
  };

  // ---------- 雷 ----------
  const zig = (p, q, amp, n) => {
    let l = [p, q];
    for (let k = 0; k < n; k++, amp *= 0.52) {
      const m = [l[0]];
      for (let i = 1; i < l.length; i++) {
        const [a, b] = [l[i - 1], l[i]], d = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, o = (B.rnd() - 0.5) * 2 * amp;
        m.push([(a[0] + b[0]) / 2 - (b[1] - a[1]) / d * o, (a[1] + b[1]) / 2 + (b[0] - a[0]) / d * o], b);
      }
      l = m;
    }
    return l;
  };
  const line = (x, l, w, col, core = '#fff', big = 16) => {
    x.save();
    x.lineCap = x.lineJoin = 'round';
    const go = (k, c, b, mode) => {
      x.globalCompositeOperation = mode;
      x.filter = b ? `blur(${b}px)` : 'none';
      x.strokeStyle = c;
      x.lineWidth = k;
      x.beginPath();
      l.forEach((p) => x.lineTo(...p));
      x.stroke();
    };
    go(w * 2.6, col, big, 'screen');
    go(w * 2.2, col, 6, 'screen');
    go(w * 1.25, col, 0, 'source-over');
    go(w * 0.62, core, 0, 'source-over');
    x.restore();
  };
  const bolt = (x, p, q, w = 12, col = '#6cb8ff', { fork = 3, amp = 0.16 } = {}) => {
    const l = zig(p, q, Math.hypot(q[0] - p[0], q[1] - p[1]) * amp, 5);
    for (let i = 0; i < fork; i++) {
      const k = Math.floor(l.length * (0.25 + 0.5 * (i + B.rnd()) / fork)), a = Math.atan2(q[1] - p[1], q[0] - p[0]) + (i % 2 ? 0.7 : -0.7), d = 60 + B.rnd() * 80;
      line(x, zig(l[k], [l[k][0] + Math.cos(a) * d, l[k][1] + Math.sin(a) * d], 14, 4), w * 0.42, col, '#fff', 8);
    }
    line(x, l, w, col);
  };

  // ---------- 風 ----------
  const twister = (x, cx, y0, y1, w0, w1, col) => {
    const n = 8;
    for (let i = 0; i < n; i++) {
      const t = i / (n - 1), r = mix(w0, w1, t ** 1.3), y = mix(y0, y1, t), o = Math.sin(t * 5) * 14;
      slash(x, cx + o, y, r, 200 + i * 47 % 90, 385 + i * 47 % 90, 12 + r * 0.13, col, 0.27);
      slash(x, cx + o, y + 5, r * 0.96, 10 + i * 31 % 60, 168, 13 + r * 0.15, col, 0.27);
    }
  };

  // ---------- 地面 ----------
  const ground = (x, y, hi = '#5a4630', lo = '#0f0a06', seed = 0) => {
    const A = rgb(hi), D = rgb(lo);
    const c = tex(`gr${hi}${lo}${seed}`, 512, 256, (u, v) => {
      const t = (v + 1) / 2, e = 0.09 + (fbm(u * 3 + seed, 3, 4) - 0.5) * 0.16;
      const z = 1 / (t + 0.12), l = clamp(0.9 - t * 0.9 + (fbm(u * z * 3 + seed, z * 7, 5) - 0.5) * 1.5);
      return [...A.map((k, i) => mix(D[i], k, l)), step(e - 0.015, e + 0.015, t)];
    });
    x.drawImage(c, 0, y - 24, S, S - y + 24);
  };
  // 地上的裂痕：從中間往外裂，sq 是壓扁多少
  const cracks = (x, cx, cy, r, col, { sq = 0.42, n = 9, w = 9, a0 = 0, a1 = 360 } = {}) => {
    for (let i = 0; i < n; i++) {
      const g = (a0 + (a1 - a0) * (i + 0.3 + B.rnd() * 0.4) / n) * RAD, l = r * (0.65 + B.rnd() * 0.4);
      const p = zig([0, 0], [Math.cos(g) * l, Math.sin(g) * l], l * 0.16, 3).map(([u, v]) => [cx + u, cy + v * sq]);
      x.save();
      x.fillStyle = '#080404';
      const taper = (k) => {
        x.beginPath();
        p.forEach(([u, v], j) => x.lineTo(u - Math.sin(g) * k * (1 - j / p.length), v + Math.cos(g) * k * (1 - j / p.length) * 0.7));
        [...p].reverse().forEach(([u, v], j) => x.lineTo(u + Math.sin(g) * k * j / p.length, v - Math.cos(g) * k * j / p.length * 0.7));
        x.fill();
      };
      taper(w * 1.5);
      if (col) {
        x.shadowColor = col;
        x.shadowBlur = 20;
        x.fillStyle = col;
        taper(w * 0.9);
        x.fillStyle = '#fff6e0';
        taper(w * 0.34);
      }
      x.restore();
    }
  };
  // 飛起來的碎塊
  const chunks = (x, n, cx, cy, r0, r1, { a0 = 180, a1 = 360, s = 60, name = 'stone' } = {}) => {
    for (let i = 0; i < n; i++) {
      const a = (a0 + (a1 - a0) * (i + B.rnd() * 0.7) / n) * RAD, r = mix(r0, r1, B.rnd());
      thing(x, name, { s: s * (0.55 + 0.75 * B.rnd()), cx: cx + Math.cos(a) * r, cy: cy + Math.sin(a) * r, rot: B.rnd() * 360, bright: 1.35 });
    }
  };

  // ---------- 法陣、符文 ----------
  const RUNES = [
    [[[0, -1], [0, 1]], [[0, -1], [0.6, -0.4], [0, 0.1]]], [[[-0.5, -1], [-0.5, 1]], [[0.5, -1], [0.5, 1]], [[-0.5, -0.3], [0.5, 0.3]]],
    [[[0, 1], [0, -1]], [[-0.6, -0.4], [0, -1], [0.6, -0.4]]], [[[-0.5, 1], [-0.5, -1], [0.5, -0.3], [-0.5, 0.2], [0.5, 1]]],
    [[[-0.6, -1], [0.6, 1]], [[0.6, -1], [-0.6, 1]]], [[[-0.5, 1], [-0.5, -1], [0.55, 0], [-0.5, 0.6]]], [[[0.4, -1], [-0.45, -0.2], [0.4, 0.2], [-0.4, 1]]],
    [[[0, -1], [0.6, 0], [0, 1], [-0.6, 0], [0, -1]]],
  ];
  const rune = (x, k, cx, cy, s, col, w = 9, rot = 0, core = '#fff') => {
    const c = Math.cos(rot * RAD), d = Math.sin(rot * RAD);
    for (const l of RUNES[k % RUNES.length]) line(x, l.map(([u, v]) => [cx + (u * c - v * d) * s, cy + (u * d + v * c) * s]), w, col, core, 10);
  };
  const sigil = (x, cx, cy, r, col, { sq = 1, rot = 0, n = 8, w = 6, runes = 8 } = {}) => {
    const at = (a, q) => [cx + Math.cos(a * RAD) * q, cy + Math.sin(a * RAD) * q * sq];
    const loop = (q, k) => line(x, Array.from({ length: 73 }, (_, i) => at(i * 5, q)), k, col, '#fff', 12);
    loop(r, w);
    loop(r * 0.76, w * 0.6);
    const star = Array.from({ length: n * 2 + 2 }, (_, i) => at(rot - 90 + i * 360 / n, r * 0.74));
    if (n % 2 || n < 5) line(x, star, w * 0.55, col, '#fff', 8);
    else for (const o of [0, 360 / n]) line(x, Array.from({ length: n / 2 + 1 }, (_, i) => at(rot + o + i * 720 / n, r * 0.74)), w * 0.55, col, '#fff', 8);
    x.save();
    x.translate(cx, cy);
    x.scale(1, sq);
    for (let i = 0; i < runes; i++) {
      const a = rot + (i + 0.5) * 360 / runes;
      rune(x, i, Math.cos(a * RAD) * r * 0.88, Math.sin(a * RAD) * r * 0.88, r * 0.075, col, w * 0.45, a + 90);
    }
    x.restore();
  };

  // ---------- 雜項 ----------
  const drop = (x, cx, cy, s, { hi = '#ff6a5a', mid = '#b00c14', lo = '#3c0206', rot = 0 } = {}) => {
    x.save();
    x.translate(cx, cy);
    x.rotate(rot * RAD);
    x.scale(s, s);
    const P = new Path2D('M0,-1 C.18,-.55 .62,-.12 .62,.36 A.62,.62 0 0 1 -.62,.36 C-.62,-.12 -.18,-.55 0,-1Z');
    x.shadowColor = 'rgba(0,0,0,.9)';
    x.shadowBlur = 20;
    const g = x.createRadialGradient(-0.2, 0.15, 0.03, 0, 0.3, 0.95);
    g.addColorStop(0, hi);
    g.addColorStop(0.45, mid);
    g.addColorStop(1, lo);
    x.fillStyle = g;
    x.fill(P);
    x.shadowBlur = 0;
    x.fillStyle = 'rgba(255,255,255,.75)';
    x.beginPath();
    x.ellipse(-0.24, 0.12, 0.09, 0.2, 0.4, 0, TAU);
    x.fill();
    x.restore();
  };
  const rays = (x, cx, cy, n, r0, r1, w, col, a0 = 0, a1 = 360) => {
    for (let i = 0; i < n; i++) {
      const a = (a0 + (a1 - a0) * (i + 0.5) / n) * RAD, k = r1 * (i % 2 ? 0.78 : 1);
      streak(x, cx + Math.cos(a) * r0, cy + Math.sin(a) * r0, cx + Math.cos(a) * k, cy + Math.sin(a) * k, w, col);
    }
  };
  const ringOf = (x, cx, cy, r, w, col, sq = 1) => { for (const a of [20, 200]) slash(x, cx, cy, r, a, a + 172, w, col, sq); };
  const cord = (x, l, w = 13) => {      // 繩子：兩股交纏的斜紋
    const P = new Path2D();
    l.forEach((p) => P.lineTo(...p));
    x.save();
    x.lineCap = x.lineJoin = 'round';
    for (const [k, c, d] of [[w + 7, '#0a0604', []], [w, '#6b4a26', []], [w * 0.75, '#c89c5c', [w * 0.75, w * 0.55]], [w * 0.22, '#f0d8a0', [w * 0.4, w * 0.9]]]) {
      x.lineWidth = k;
      x.strokeStyle = c;
      x.setLineDash(d);
      x.lineCap = d.length ? 'butt' : 'round';
      x.stroke(P);
    }
    x.restore();
  };
  // 指針、刻度那種單色光線；深色邊讓它在亮底上也看得清楚
  const path = (x, l, w, col) => {
    x.save();
    x.lineCap = x.lineJoin = 'round';
    for (const [k, c] of [[w + 9, 'rgba(6,4,3,.85)'], [w, col]]) {
      x.lineWidth = k;
      x.strokeStyle = c;
      x.beginPath();
      l.forEach((p) => x.lineTo(...p));
      x.stroke();
    }
    x.restore();
  };

  // ---------- 兵器：照方向擺 ----------
  const GRIP = { sword: 0.17, dao: 0.17, greatsword: 0.18, dagger: 0.2, spear: 0.42, staff: 0.42, arrow: 0.5, h_saya: 0.5 };
  // 中心在 (cx, cy)、尖端朝 dir（0 往右、90 往上）、全長 len
  const W = (x, name, cx, cy, dir, len, o = {}) => thing(x, name, { s: len / 1.36, cx, cy, rot: 46 - dir, ...o });
  // 握在 (hx, hy) 這隻手上
  const H = (x, name, [hx, hy], dir, len, o = {}) => {
    const k = (0.5 - (GRIP[name] ?? 0.2)) * len;
    W(x, name, hx + Math.cos(dir * RAD) * k, hy - Math.sin(dir * RAD) * k, dir, len, o);
  };
  // 弓朝 dir 射，箭搭在弦上；n 支箭張開 fan 度
  const bow = (x, cx, cy, dir, s, { n = 1, fan = 0, len = s * 1.02, halo = '', out = 0.12, arrow = true } = {}) => {
    thing(x, 'bow', { s, cx, cy, rot: -dir - 45, halo });
    if (arrow) for (let i = 0; i < n; i++) {
      const d = dir + (i - (n - 1) / 2) * fan, a = d * RAD;
      W(x, 'arrow', cx + Math.cos(a) * s * out, cy - Math.sin(a) * s * out, d, len, { halo });
    }
  };

  // ---------- 會擺姿勢的人 ----------
  // t 上身往前傾幾度、hd 頭再往前幾度、a 手 [[上臂, 前臂] 近、遠]、l 腿 [[大腿, 小腿] 近、遠]，角度從正下方算起，往前是正
  const POSE = {
    stand: { t: 0, a: [[20, 40], [-15, 10]], l: [[8, 4], [-10, -14]] },
    run: { t: 24, a: [[-55, 25], [60, 125]], l: [[72, 2], [-28, -78]] },
    dash: { t: 48, hd: -20, a: [[-70, -45], [-50, -25]], l: [[78, 8], [-52, -66]] },
    lunge: { t: 26, hd: -8, a: [[84, 90], [-70, -60]], l: [[76, 2], [-46, -52]] },
    low: { t: 46, hd: -28, a: [[60, 88], [-60, -40]], l: [[98, 14], [-66, -74]] },
    punch: { t: 18, hd: -4, a: [[88, 92], [-20, 85]], l: [[52, 0], [-34, -44]] },
    upper: { t: -8, hd: -14, a: [[150, 178], [-30, 40]], l: [[24, -6], [-22, -34]] },
    hook: { t: 26, a: [[62, 128], [-20, 95]], l: [[46, -8], [-30, -46]] },
    body: { t: 62, hd: -30, a: [[70, 110], [40, 120]], l: [[92, -4], [-20, -58]] },
    kick: { t: -34, hd: 14, a: [[-20, 60], [-60, -20]], l: [[96, 92], [-2, -6]] },
    high: { t: -44, hd: 20, a: [[-40, 20], [-70, -40]], l: [[132, 134], [2, -4]] },
    knee: { t: 8, a: [[50, 130], [-50, 10]], l: [[112, -20], [-18, -34]] },
    stomp: { t: 14, a: [[-60, -20], [70, 110]], l: [[88, 0], [-4, -8]] },
    crouch: { t: 34, hd: -14, a: [[30, 80], [-20, 40]], l: [[104, -30], [52, -62]] },
    kneel: { t: 6, a: [[24, 74], [-10, 46]], l: [[92, 0], [4, -88]] },
    sit: { t: 0, a: [[20, 78], [4, 66]], l: [[88, -86], [80, -84]] },
    smash: { t: 30, hd: 0, a: [[160, 172], [148, 166]], l: [[64, -20], [-30, -84]] },
    fall: { t: 58, hd: -30, a: [[84, 70], [60, 60]], l: [[-10, -62], [-40, -84]] },
    leap: { t: 12, a: [[118, 148], [-60, -20]], l: [[84, -30], [-46, -66]] },
    back: { t: -24, hd: 18, a: [[74, 88], [-46, -16]], l: [[36, 20], [-52, -60]] },
    slide: { t: -52, hd: 34, a: [[70, 84], [-60, -40]], l: [[84, 82], [70, -20]] },
    prone: { t: 84, hd: -34, a: [[96, 88], [80, 92]], l: [[-86, -88], [-82, -94]] },
    guard: { t: 12, a: [[36, 132], [28, 120]], l: [[40, -4], [-24, -34]] },
    horse: { t: 4, a: [[-34, 62], [-20, 70]], l: [[74, -6], [-66, 10]] },
    roar: { t: -12, hd: -16, a: [[-52, -20], [56, 24]], l: [[34, 4], [-34, -10]] },
    lift: { t: -4, a: [[168, 176], [176, 184]], l: [[26, 0], [-24, -8]] },
    grab: { t: 20, a: [[78, 96], [66, 84]], l: [[48, -2], [-30, -42]] },
    draw: { t: -4, a: [[88, 90], [-78, 100]], l: [[26, 8], [-24, -16]] },
    rear: { t: 10, hd: -40, a: [[-88, -90], [80, -96]], l: [[66, 0], [-34, -80]] },
    weave: { t: 36, hd: -20, a: [[36, 136], [20, 128]], l: [[70, -20], [4, -44]] },
    float: { t: -8, hd: -14, a: [[60, 80], [-70, -90]], l: [[34, -34], [-6, -50]] },
    flung: { t: -70, hd: -20, a: [[120, 140], [70, 110]], l: [[70, 40], [40, 20]] },
    down: { t: -86, hd: 0, a: [[-150, -130], [100, 80]], l: [[86, 88], [100, 60]] },
    limp: { t: 84, hd: 28, a: [[2, -4], [14, 4]], l: [[-60, -40], [-46, -20]] },
  };
  const [LEG, BOOT, COAT, BELT, SKIN, HAIR, SCARF, HORN] = [0, 1, 2, 3, 4, 5, 6, 7];      // 身上各處的顏色，見 man()
  const bones = (p) => {      // 以身高 1 為單位、髖在原點，y 往下
    const at = ([u, v], g, l) => [u + Math.sin(g * RAD) * l, v + Math.cos(g * RAD) * l];
    const up = (g) => 180 - g;
    const chest = at([0, 0], up(p.t), 0.27), neck = at(chest, up(p.t + (p.hd || 0) * 0.5), 0.075), head = at(neck, up(p.t + (p.hd || 0)), 0.075);
    const out = [], limb = (z, m, ...pts) => { for (let i = 1; i < pts.length; i++) out.push([z, ...pts[i - 1], ...pts[i], m]); };
    const j = { head, hand: [], foot: [] };
    p.l.forEach(([a, b], i) => {
      const z = i ? -0.07 : 0.05, h = [i ? -0.012 : 0.012, 0.005], k = at(h, a, 0.235), f = at(k, b, 0.225), toe = at(f, b + 78, 0.075);
      limb(z, LEG, [...h, 0.070], [...k, 0.045], [...f, 0.030]);
      limb(z + 0.006, BOOT, [...at(k, b, 0.085), 0.044], [...f, 0.036], [...toe, 0.025]);
      j.foot.push(toe);
    });
    limb(0, COAT, [0, 0, 0.078], [...at([0, 0], up(p.t), 0.12), 0.066], [...at([0, 0], up(p.t), 0.235), 0.090]);
    limb(0.03, BELT, [...at([0, 0], up(p.t), 0.045), 0.070], [...at([0, 0], up(p.t), 0.062), 0.069]);
    limb(0, SKIN, [...chest, 0.040], [...neck, 0.034]);
    const g = up(p.t + (p.hd || 0)), face = at(at(neck, g, 0.06), g - 90, 0.020);
    limb(0.03, SKIN, [...at(face, g, -0.030), 0.034], [...at(face, g, 0.012), 0.046]);
    limb(0.02, HAIR, [...at(at(neck, g, 0.045), g + 90, 0.016), 0.044], [...at(head, g + 90, 0.004), 0.060]);
    const tail = p.w ?? 90, n0 = at([0, 0], up(p.t), 0.285);      // 圍巾往後飄，看得出往哪邊動
    limb(0.04, SCARF, [...at(n0, g - 90, 0.02), 0.052], [...at(n0, g + 90, 0.02), 0.050]);
    let q = at(n0, g + 90, 0.03);
    for (let i = 0; i < 5; i++) { const e = at(q, -tail + Math.sin(i * 1.9 + 0.6) * 34, 0.066); limb(0.01, SCARF, [...q, 0.020 + i * 0.003], [...e, 0.023 + i * 0.003]); q = e; }
    for (const o of [18, 46]) limb(0.05, HORN, [...at(head, g + o, 0.045), 0.017], [...at(at(head, g + o, 0.045), g + o - 30, 0.075), 0.003]);
    p.a.forEach(([a, b], i) => {
      const z = i ? -0.08 : 0.09, s = at(at([0, 0], up(p.t), 0.262), up(p.t) - 90, i ? -0.03 : 0.012), e = at(s, a, 0.155), h = at(e, b, 0.145);
      limb(z, COAT, [...s, 0.052], [...e, 0.036]);
      limb(z + 0.004, BOOT, [...at(e, b, 0.01), 0.035], [...at(h, b, -0.02), 0.029]);
      limb(z, SKIN, [...h, 0.029], [...at(h, b, 0.024), 0.030]);
      j.hand.push(at(h, b, 0.012));
    });
    return { out, j };
  };
  // 畫一個人。給 s 就把整個人放進 (cx, cy) 為中心、邊長 s 的框；給 k 就是髖在 (cx, cy)、身高 k。回傳手、腳、頭的位置
  const man = (x, pose, { cx = 256, cy = 256, s = 330, k = 0, col = '#ffbf47', flip = false, rot = 0, foe = false, a = 1, draw = true } = {}) => {
    const { out, j } = bones(typeof pose === 'string' ? POSE[pose] : pose);
    const c = Math.cos(rot * RAD), d = Math.sin(rot * RAD), f = flip ? -1 : 1;
    const turn = ([u, v]) => [f * (u * c - v * d), u * d + v * c];
    const seg = out.filter((l) => foe ? l[7] !== SCARF : l[7] !== HORN).map(([z, u0, v0, r0, u1, v1, r1, m]) => [z, ...turn([u0, v0]), r0, ...turn([u1, v1]), r1, m]);
    let ox = 0, oy = 0;
    if (!k) {
      let l = 9, t = 9, r = -9, b = -9;
      for (const [, u0, v0, r0, u1, v1, r1, m] of seg) if (m !== SCARF) { l = Math.min(l, u0 - r0, u1 - r1); r = Math.max(r, u0 + r0, u1 + r1); t = Math.min(t, v0 - r0, v1 - r1); b = Math.max(b, v0 + r0, v1 + r1); }
      k = s / Math.max(r - l, b - t);
      ox = (l + r) / 2;
      oy = (t + b) / 2;
    }
    const px = (p) => { const [u, v] = turn(p); return [cx + (u - ox) * k, cy + (v - oy) * k]; };
    const J = { hand: j.hand.map(px), foot: j.foot.map(px), head: px(j.head), hip: px([0, 0]) };
    if (!draw) return J;
    const N = S, z = new Float32Array(N * N).fill(-1e4), kind = new Uint8Array(N * N);
    for (const [q, u0, v0, r0, u1, v1, r1, mt] of seg) {
      const X0 = cx + (u0 - ox) * k, Y0 = cy + (v0 - oy) * k, X1 = cx + (u1 - ox) * k, Y1 = cy + (v1 - oy) * k, m = Math.max(r0, r1) * k + 2;
      const dx = X1 - X0, dy = Y1 - Y0, L = dx * dx + dy * dy || 1;
      for (let Y = Math.max(0, Math.floor(Math.min(Y0, Y1) - m)); Y < Math.min(N, Math.max(Y0, Y1) + m); Y++) for (let X = Math.max(0, Math.floor(Math.min(X0, X1) - m)); X < Math.min(N, Math.max(X0, X1) + m); X++) {
        const t = clamp(((X - X0) * dx + (Y - Y0) * dy) / L), r = mix(r0, r1, t) * k, e = Math.hypot(X - X0 - dx * t, Y - Y0 - dy * t);
        const h = q * k + Math.sqrt(Math.max(0, r * r - e * e));
        if (e < r && h > z[Y * N + X]) { z[Y * N + X] = h; kind[Y * N + X] = mt; }
      }
    }
    const body = paper(), y = body.getContext('2d'), im = y.createImageData(N, N), C = rgb(col);
    const g = (X, Y) => z[clamp(Y, 0, N - 1) * N + clamp(X, 0, N - 1)];
    const lo = Math.min(...C), sat = (A) => A.map((v) => clamp((v - lo * 0.72) * 1.25, 0, 255) * 0.82), to = (A, D, t) => A.map((v, i) => mix(v, D[i], t));
    // 自己人：衣服照路線的顏色、皮手套與靴子、淺色頭髮；敵人整隻暗紅色、有角
    const skin = foe ? Array(8).fill(C.map((v) => v * 0.72)) : [to([92, 96, 116], C, 0.18), to([150, 92, 52], C, 0.1), sat(C), [58, 32, 20], [255, 214, 180], to([236, 238, 250], C, 0.12), [206, 34, 38], C];
    for (let Y = 0; Y < N; Y++) for (let X = 0; X < N; X++) {
      const h = g(X, Y);
      if (h < -5e3) continue;
      const D = 2, a1 = g(X + D, Y), a0 = g(X - D, Y), b1 = g(X, Y + D), b0 = g(X, Y - D), v = (w) => w < -5e3 ? h - 5 : w;
      const nx = -(v(a1) - v(a0)) / (2 * D), ny = -(v(b1) - v(b0)) / (2 * D), n = Math.hypot(nx, ny, 1);
      const key = clamp((-nx * 0.45 - ny * 0.62 + 0.62) / n), rim = (1 - 1 / n) ** 2;
      const edge = clamp((Math.max(v(a1), v(a0), v(b1), v(b0)) - h - 5) / 10);      // 前面有手腳擋著的地方壓暗，才分得出層次
      const t = ((foe ? 0.2 : 0.34) + key * 0.95) * (1 - edge * 0.7), grain = 0.93 + 0.14 * noise(X * 0.22, Y * 0.22), A = skin[kind[Y * N + X]];
      const i = (Y * N + X) * 4, spec = clamp(key - 0.78) * (foe ? 60 : 260);
      for (let q = 0; q < 3; q++) im.data[i + q] = clamp(A[q] * t * grain + spec + rim * mix(C[q], 255, foe ? 0 : 0.35) * 0.9, 0, 255);
      im.data[i + 3] = 255;
    }
    y.putImageData(im, 0, 0);
    x.save();
    x.globalAlpha = a;
    const glow = filled(body, col);
    x.globalCompositeOperation = 'screen';
    for (const b of foe ? [9] : [22, 8]) {
      x.filter = `blur(${b}px)`;
      x.drawImage(glow, 0, 0);
      if (!foe) x.drawImage(glow, 0, 0);
    }
    x.globalCompositeOperation = 'source-over';
    x.filter = 'blur(.7px)';
    x.drawImage(body, 0, 0);
    x.restore();
    return J;
  };
  // 半透明的分身
  const ghost = (x, pose, o) => man(x, pose, { ...o, a: o.a ?? 0.35 });

  return { clamp, mix, fbm, tex, put, flame, fireball, glowAt, cloud, zig, line, bolt, twister, ground, cracks, chunks, rune, sigil, drop, rays, ringOf, cord, path, W, H, bow, man, ghost, POSE };
}
