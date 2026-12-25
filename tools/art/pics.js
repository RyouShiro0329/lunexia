// 彩色圖示：把 tools/art/pics/ 的寫實照片加上描邊、刀光與底色，拼成一張圖集。
// 用法：tools/art/pics.sh（會先算照片），或只改構圖時 NODE_PATH=$(npm root -g) node tools/art/pics.js
//   → assets/ui/pics.png、src/ui/pic_ids.gd，之後重新匯入。
// 名稱和 icons.js 的線條圖示相同：這裡有的就用彩色的，沒有的照舊用線條的。
// 風格是寫實（主人 2026-12-24 選的，新圖示照這個做）。要整批換風格：換掉照片，或改 thing()、slash()、backdrop() 這幾支筆，名稱與格子大小不變，遊戲程式就不用動。
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const ROOT = path.join(__dirname, '../..');
const SHOTS = path.join(__dirname, 'pics');
const COLS = 8;
const PX = 192;      // 一格的大小
const ONLY = process.argv[2] ? process.argv[2].split(',') : null;      // 試畫：pics.js 名稱,名稱 資料夾，只畫這幾個，寫到那個資料夾
const PAD = 4;       // 四周留空，縮小時才不會沾到隔壁格

const page = ({ shots, COLS, PX, PAD, only }) => (async () => {
  const S = 512;      // 每個圖示先畫在 512×512，最後才縮小
  const TAU = Math.PI * 2;
  const RAD = Math.PI / 180;
  const paper = () => Object.assign(document.createElement('canvas'), { width: S, height: S });
  const img = {};
  for (const k in shots) {
    img[k] = new Image();
    img[k].src = shots[k];
    await img[k].decode();
  }
  let seed = 1;
  const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647;

  // ---------- 筆 ----------
  const filled = (src, col) => {      // 同樣形狀、單一顏色
    const c = paper(), x = c.getContext('2d');
    x.drawImage(src, 0, 0);
    x.globalCompositeOperation = 'source-in';
    x.fillStyle = col;
    x.fillRect(0, 0, S, S);
    return c;
  };
  // 一件東西：照片調亮，加細細的深色邊與影子
  const thing = (x, name, { s = 430, cx = 256, cy = 256, rot = 0, halo = '', bright = 1.18 } = {}) => {
    const c = paper(), y = c.getContext('2d');
    y.translate(cx, cy);
    y.rotate(rot * RAD);
    y.drawImage(img[name], -s / 2, -s / 2, s, s);
    const dark = filled(c, '#060403');
    x.save();
    x.shadowColor = 'rgba(0,0,0,.9)';
    x.shadowBlur = 30;
    x.shadowOffsetY = 16;
    x.drawImage(dark, 0, 0);
    x.restore();
    if (halo) {
      x.save();
      x.globalCompositeOperation = 'screen';
      x.filter = 'blur(16px)';
      for (let i = 0; i < 2; i++) x.drawImage(filled(c, halo), 0, 0);
      x.restore();
    }
    x.save();
    x.globalAlpha = 0.6;
    for (let i = 0; i < 16; i++) x.drawImage(dark, Math.cos(i / 16 * TAU) * 4, Math.sin(i / 16 * TAU) * 4);
    x.globalAlpha = 1;
    x.filter = `brightness(${bright}) contrast(1.06)`;
    x.drawImage(c, 0, 0);
    x.restore();
  };
  const backdrop = (x, [near, mid, far]) => {
    const g = x.createRadialGradient(256, 225, 10, 256, 256, 290);
    g.addColorStop(0, near);
    g.addColorStop(0.55, mid);
    g.addColorStop(1, far);
    x.fillStyle = g;
    x.fillRect(0, 0, S, S);
    x.save();
    x.globalCompositeOperation = 'overlay';
    x.filter = 'blur(9px)';
    for (let i = 0; i < 46; i++) {
      x.fillStyle = rnd() > 0.5 ? 'rgba(255,255,255,.13)' : 'rgba(0,0,0,.2)';
      x.beginPath();
      x.ellipse(rnd() * S, rnd() * S, 20 + rnd() * 90, 8 + rnd() * 26, rnd() * 0.8 - 0.9, 0, TAU);
      x.fill();
    }
    x.restore();
  };
  // 新月形：r 半徑、a0～a1 角度、w 最厚的地方、sq 壓扁多少
  const crescent = (cx, cy, r, a0, a1, w, sq) => {
    const N = 60, P = new Path2D();
    const at = (t, q) => [cx + Math.cos((a0 + (a1 - a0) * t) * RAD) * q, cy + Math.sin((a0 + (a1 - a0) * t) * RAD) * q * sq];
    for (let i = 0; i <= N; i++) P.lineTo(...at(i / N, r));
    for (let i = N; i >= 0; i--) P.lineTo(...at(i / N, r - w * Math.sin(Math.PI * i / N) ** 0.8 * (0.55 + 0.45 * i / N)));
    P.closePath();
    return P;
  };
  const glow = (x, P, col, big) => {
    x.globalCompositeOperation = 'screen';
    x.fillStyle = col;
    x.filter = `blur(${big}px)`;
    x.fill(P);
    x.fill(P);
    x.filter = 'blur(7px)';
    x.fill(P);
    x.filter = 'none';
    x.globalCompositeOperation = 'source-over';
  };
  // 刀光：外圍發光、中間白、帶幾道刷痕
  const slash = (x, cx, cy, r, a0, a1, w, col, sq = 1, core = '#fff') => {
    const P = crescent(cx, cy, r, a0, a1, w, sq);
    x.save();
    glow(x, P, col, 26);
    x.globalAlpha = 0.88;
    x.fill(P);
    x.globalAlpha = 1;
    x.clip(P);
    x.filter = 'blur(5px)';
    x.fillStyle = core;
    x.fill(crescent(cx, cy, r - 1, a0 + (a1 - a0) * 0.08, a1, w * 0.55, sq));
    x.filter = 'none';
    x.globalCompositeOperation = 'multiply';
    x.globalAlpha = 0.35;
    x.fillStyle = col;
    for (let i = 0; i < 9; i++) {
      const b = a0 + (a1 - a0) * rnd() * 0.5;
      x.fill(crescent(cx, cy, r - w * (0.35 + 0.65 * rnd()), b, b + (a1 - a0) * (0.25 + 0.4 * rnd()), 3 + rnd() * 5, sq));
    }
    x.restore();
  };
  // 兩頭尖的光
  const streak = (x, x0, y0, x1, y1, w, col) => {
    const L = Math.hypot(x1 - x0, y1 - y0), nx = -(y1 - y0) / L, ny = (x1 - x0) / L;
    const mx = x0 + (x1 - x0) * 0.6, my = y0 + (y1 - y0) * 0.6;
    const shape = (k, l) => {
      const P = new Path2D();
      [[mx + (x0 - mx) * l, my + (y0 - my) * l], [mx + nx * w * k, my + ny * w * k], [mx + (x1 - mx) * l, my + (y1 - my) * l], [mx - nx * w * k, my - ny * w * k]].forEach((p) => P.lineTo(...p));
      P.closePath();
      return P;
    };
    x.save();
    glow(x, shape(1, 1), col, 22);
    x.fill(shape(1, 1));
    x.fillStyle = '#fff';
    x.fill(shape(0.5, 0.94));
    x.restore();
  };
  // 發光的人影：移動用的按鍵專用，深色底配單一顏色的光，縮小後最好認（主人 2026-12-24 要求參考《龍之谷》的圖示語彙，姿勢自己畫）
  const shine = (x, name, col, { s, cx, cy, rot = 0 }) => {
    const c = paper(), y = c.getContext('2d');
    y.translate(cx, cy);
    y.rotate(rot * RAD);
    y.filter = 'grayscale(1) brightness(1.5) contrast(1.5)';
    y.drawImage(img[name], -s / 2, -s / 2, s, s);
    y.resetTransform();
    y.filter = 'none';
    y.globalCompositeOperation = 'source-atop';      // 暗部染色、亮部留白，手腳交疊處才分得開
    y.globalAlpha = 0.5;
    y.fillStyle = '#fff';
    y.fillRect(0, 0, S, S);
    y.globalAlpha = 1;
    y.globalCompositeOperation = 'multiply';
    const g = y.createLinearGradient(0, cy - s * 0.4, 0, cy + s * 0.5);
    g.addColorStop(0, '#fff');
    g.addColorStop(1, col);
    y.fillStyle = g;
    y.fillRect(0, 0, S, S);
    y.globalCompositeOperation = 'destination-in';
    y.translate(cx, cy);
    y.rotate(rot * RAD);
    y.drawImage(img[name], -s / 2, -s / 2, s, s);
    const f = filled(c, col);
    x.save();
    x.globalCompositeOperation = 'screen';
    for (const b of [18, 6]) {
      x.filter = `blur(${b}px)`;
      x.drawImage(f, 0, 0);
      x.drawImage(f, 0, 0);
    }
    x.restore();
    x.drawImage(c, 0, 0);
  };
  const sparks = (x, n, col, cx = 256, cy = 256, r0 = 90, r1 = 235) => {
    x.save();
    x.globalCompositeOperation = 'screen';
    x.shadowColor = col;
    x.shadowBlur = 14;
    for (let i = 0; i < n; i++) {
      const a = rnd() * TAU, r = r0 + rnd() * (r1 - r0), s = 3 + rnd() * 7;
      x.fillStyle = rnd() > 0.4 ? '#fff' : col;
      x.fillRect(cx + Math.cos(a) * r, cy + Math.sin(a) * r, s, s);
    }
    x.restore();
  };
  const flare = (x, cx, cy, l, col) => {
    x.save();
    x.globalCompositeOperation = 'screen';
    const g = x.createRadialGradient(cx, cy, 0, cx, cy, l);
    g.addColorStop(0, '#fff');
    g.addColorStop(0.18, col);
    g.addColorStop(1, col + '00');
    x.globalAlpha = 0.75;
    x.fillStyle = g;
    x.fillRect(cx - l, cy - l, l * 2, l * 2);
    x.globalAlpha = 1;
    x.fillStyle = '#fff';
    x.shadowColor = col;
    x.shadowBlur = 20;
    for (const [a, k] of [[0, 1.3], [90, 1.3], [45, 0.55], [135, 0.55]]) {
      x.save();
      x.translate(cx, cy);
      x.rotate(a * RAD);
      x.beginPath();
      x.moveTo(-l * k, 0);
      x.lineTo(0, l * 0.05);
      x.lineTo(l * k, 0);
      x.lineTo(0, -l * 0.05);
      x.fill();
      x.restore();
    }
    x.restore();
  };
  const soil = (x) => {
    const g = x.createLinearGradient(0, 370, 0, 512);
    g.addColorStop(0, '#2b2e58');
    g.addColorStop(1, '#07081a');
    x.fillStyle = g;
    x.beginPath();
    x.moveTo(0, 512);
    for (let i = 0; i <= 16; i++) x.lineTo(i * 32, 398 + i * 37 % 5 * 7);
    x.lineTo(512, 512);
    x.fill();
  };
  const moon = (x, cx, cy, r) => {
    x.save();
    x.shadowColor = '#b9c4ff';
    x.shadowBlur = 80;
    x.drawImage(img.moon, cx - r, cy - r, 2 * r, 2 * r);
    x.shadowBlur = 0;
    x.filter = 'sepia(.5) hue-rotate(185deg) brightness(1.35) contrast(1.15)';      // 染成冷白色
    x.drawImage(img.moon, cx - r, cy - r, 2 * r, 2 * r);
    x.restore();
  };

  // ---------- 按鍵的底 ----------
  const plate = (x) => {
    const g = x.createRadialGradient(256, 190, 20, 256, 256, 240);
    g.addColorStop(0, '#57452f');
    g.addColorStop(0.6, '#2a2118');
    g.addColorStop(1, '#0d0a08');
    x.fillStyle = g;
    x.beginPath();
    x.arc(256, 256, 238, 0, TAU);
    x.fill();
  };
  // ---------- 底色 ----------
  const STEEL = ['#5b7698', '#22324a', '#090d16'];
  const MOON = ['#5566c8', '#232a6b', '#080919'];
  const WARM = ['#a8743a', '#4a2c17', '#120b07'];
  const RED = ['#701018', '#250609', '#070203'];
  const NIGHT = ['#2c3040', '#12141d', '#050609'];
  const VOID = ['#7a3fb0', '#2b1150', '#07030f'];
  const PALE = '#8fa8ff';
  const LILAC = '#b9b4ff';

  // ---------- 圖示：沒有底的 ----------
  const BARE = {
    'w-katana': (x) => thing(x, 'dao', { s: 490 }),
    'w-sword': (x) => thing(x, 'sword', { s: 490 }),
    'w-great': (x) => thing(x, 'greatsword', { s: 500 }),
    'w-spear': (x) => thing(x, 'spear', { s: 495 }),
    'w-dagger': (x) => thing(x, 'dagger', { s: 455 }),
    'w-bow': (x) => thing(x, 'bow', { s: 475 }),
    'w-fist': (x) => thing(x, 'fist', { s: 440 }),
    'w-staff': (x) => thing(x, 'staff', { s: 495 }),
    'w-relic': (x) => thing(x, 'relic', { s: 480 }),
    'w-shield': (x) => thing(x, 'shield', { s: 440 }),
    't-core': (x) => thing(x, 'core', { s: 440, halo: '#e0263a' }),
    bag: (x) => thing(x, 'bag', { s: 450 }),
    item: (x) => thing(x, 'bandage', { s: 345 }),
    block: (x) => {
      thing(x, 'shield', { s: 310 });
      flare(x, 340, 176, 68, '#ffc46a');
    },
    use: (x) => {
      thing(x, 'hide', { s: 300, cx: 225, cy: 270 });
      thing(x, 'dagger', { s: 290, cx: 300, cy: 235, rot: 95 });
    },
    follow: (x) => {
      thing(x, 'bust', { s: 350, bright: 1 });
    },
    attack: (x) => {
      thing(x, 'sword', { s: 350, rot: -86 });
      thing(x, 'dao', { s: 370 });
      flare(x, 256, 262, 60, '#ffb14e');
    },
    hold: (x) => {
      thing(x, 'spear', { s: 400 });
      thing(x, 'shield', { s: 270, cy: 280 });
    },
  };
  for (const k of ['arrow', 'bandage', 'salve', 'tusk', 'fang', 'wing', 'claw', 'pelt', 'bearskin', 'hide']) BARE['t-' + k] = (x) => thing(x, k, { s: 440 });
  // 攻擊鍵：手上那把武器加一道刀光
  for (const [k, s] of [['dao', 380], ['sword', 375], ['greatsword', 385], ['spear', 400], ['dagger', 345], ['fist', 300], ['staff', 385], ['relic', 330]]) {
    BARE['atk-' + k] = (x) => {
      slash(x, 222, 292, 200, -100, 28, 62, k === 'staff' ? '#7cc4ff' : k === 'relic' ? '#b48cff' : '#ffb45a');
      thing(x, k, { s });
    };
  }
  BARE['atk-bow'] = (x) => {
    thing(x, 'bow', { s: 345, cx: 270, cy: 270 });
    thing(x, 'arrow', { s: 330, cx: 240, cy: 240, rot: 90 });
  };

  // ---------- 圖示：有底的，畫滿整個圓 ----------
  const FULL = {
    roll: (x) => {      // 翻滾：頭下腳上滾過去，外圈兩道轉圈的光
      backdrop(x, NIGHT);
      for (const a of [-60, 120]) slash(x, 256, 256, 184, a, a + 140, 42, '#46b4ff');
      shine(x, 'tumble', '#6cc8ff', { s: 282, cx: 256, cy: 256 });
    },
    jump: (x) => {      // 跳躍：騰空的人，腳下一圈離地的光
      backdrop(x, NIGHT);
      for (const a of [-170, 10]) slash(x, 256, 396, 145, a, a + 160, 40, '#ffae2e', 0.3);
      shine(x, 'leap', '#ffbf47', { s: 312, cx: 256, cy: 232 });
    },
    eye: (x) => {
      backdrop(x, RED);
      x.drawImage(img.eye, -28, -28, 568, 568);
    },
    iai: (x) => {
      backdrop(x, STEEL);
      thing(x, 'h_saya', { s: 330, cx: 165, cy: 350, rot: 8 });
      slash(x, 160, 420, 330, -88, -8, 105, '#7cc4ff');
      thing(x, 'dao', { s: 330, cx: 320, cy: 215, rot: 4 });
      flare(x, 262, 300, 70, '#9fd6ff');
    },
    lift: (x) => {
      backdrop(x, STEEL);
      slash(x, 190, 190, 255, 115, -35, 92, '#8fe0ff');
      thing(x, 'dao', { s: 390, cx: 275, cy: 240, rot: -14 });
      sparks(x, 16, '#9fe6ff', 300, 200);
    },
    'm-half': (x) => {      // 弦月：一刀橫掃，斬過的地方炸起一排光刃
      backdrop(x, MOON);
      for (let i = 0; i < 9; i++) {
        const u = Math.cos((200 + i * 17.5) * RAD), v = Math.sin((200 + i * 17.5) * RAD);
        streak(x, 256 + u * 120, 330 + v * 90, 256 + u * 250, 330 + v * 235, 12, PALE);
      }
      slash(x, 256, 330, 215, 180, 362, 105, '#9db4ff', 0.72);
      thing(x, 'greatsword', { s: 350, cx: 270, cy: 335, rot: 24 });
    },
    'm-claw': (x) => {      // 爪月：三道爪痕從地上扇形刨開
      backdrop(x, MOON);
      for (const r of [-27, 27, 0]) {
        x.save();
        x.translate(256, 470);
        x.rotate(r * RAD);
        slash(x, -275, -205, 300, 46, -40, 72, r ? '#8d8cff' : '#b3b6ff');
        x.restore();
      }
      soil(x);
      flare(x, 256, 420, 85, '#aebcff');
      sparks(x, 18, LILAC, 256, 400, 60, 200);
    },
    'g-wheel': (x) => {      // 月輪：掄滿一圈砸進土裡，四周震開
      backdrop(x, MOON);
      slash(x, 275, 300, 215, 170, 335, 88, PALE);
      for (const [r, w] of [[215, 26], [130, 20]]) for (const a of [15, 195]) slash(x, 270, 410, r, a, a + 150, w, '#b7c2ff', 0.3);
      thing(x, 'greatsword', { s: 390, cx: 215, cy: 255, rot: 88 });
      for (const [u, v] of [[90, 455], [180, 482], [400, 475], [455, 440]]) streak(x, 300, 398, u, v, 8, '#b7c2ff');
      flare(x, 315, 385, 85, '#c9d2ff');
    },
    'm-borrow': (x) => {      // 借月：重劍插進地裡當牆
      backdrop(x, MOON);
      moon(x, 256, 205, 150);
      thing(x, 'greatsword', { s: 430, cy: 235, rot: 137 });
      soil(x);
      flare(x, 256, 408, 60, '#aebcff');
    },
    'm-leap': (x) => {      // 躍月：跳起來，整把劈進土裡
      backdrop(x, MOON);
      slash(x, 330, 330, 235, 178, 290, 70, PALE);
      soil(x);
      for (const [u, v, w] of [[70, 300, 16], [150, 235, 20], [365, 235, 20], [445, 300, 16]]) streak(x, 256 + (u - 256) * 0.35, 430, u, v, w, '#b7c2ff');
      thing(x, 'greatsword', { s: 400, cx: 262, cy: 205, rot: 123 });
      flare(x, 268, 405, 95, '#c9d2ff');
    },
    'm-edge': (x) => {      // 附刃：月光附在刃上
      backdrop(x, MOON);
      thing(x, 'greatsword', { s: 480, halo: '#7f9bff', bright: 1.3 });
      streak(x, 200, 330, 455, 60, 13, PALE);
      sparks(x, 26, '#c4d0ff', 300, 200, 40, 190);
      flare(x, 415, 100, 70, '#c9d2ff');
    },
    'm-slip': (x) => {      // 流月：往後滑開，甩出三道月牙
      backdrop(x, MOON);
      for (const [cx, r, w] of [[150, 270, 58], [130, 200, 50], [110, 130, 42]]) slash(x, cx, 240, r, -48, 48, w, r > 200 ? '#8d8cff' : PALE);
      for (const y of [390, 430, 465]) streak(x, 330 - (y - 390), y, 60, y, 8, '#b7c2ff');
      thing(x, 'boot', { s: 215, cx: 130, cy: 300, rot: -14 });
    },
    'm-ring': (x) => {      // 貫月：端平重劍，直直捅穿
      backdrop(x, MOON);
      for (const [y, l] of [[150, 260], [205, 190], [310, 190], [365, 260]]) streak(x, 20, y, 60 + l, y, 9, PALE);
      slash(x, 300, 256, 165, -78, 78, 40, '#b7c2ff');
      thing(x, 'greatsword', { s: 440, cx: 235, rot: 47 });
      flare(x, 462, 256, 95, '#c9d2ff');
    },
    'm-dance': (x) => {      // 月牙亂舞：連甩四道月牙
      backdrop(x, ['#6a78d8', '#262a78', '#060718']);
      for (const [cx, cy, r, a0, a1, w] of [[330, 380, 300, 185, 262, 62], [180, 130, 300, 5, 82, 62], [120, 390, 300, -82, -8, 62], [390, 130, 290, 98, 172, 62]]) slash(x, cx, cy, r, a0, a1, w, w % 2 ? PALE : '#a9b8ff');
      thing(x, 'greatsword', { s: 330, halo: '#8fa0ff' });
      sparks(x, 18, '#c4d0ff');
    },
    'm-moon': (x) => {      // 月下：月亮升起，劍氣如雨落下
      backdrop(x, ['#6a78d8', '#262a78', '#060718']);
      moon(x, 256, 190, 135);
      for (const [u, v, l] of [[95, 250, 150], [160, 330, 140], [350, 330, 140], [420, 250, 150], [256, 345, 130]]) streak(x, u, v, u - 10 + (u - 256) * 0.12, v + l, 13, '#a9b8ff');
      thing(x, 'greatsword', { s: 300, cy: 200, rot: -43, halo: '#8fa0ff' });
      sparks(x, 16, '#c4d0ff');
    },
  };
  // 沒拿副手時的副手鍵：柄尾、槍尾撞出去，或一腳踢開
  const strike = (name, o, cx, cy) => (x) => {
    backdrop(x, WARM);
    thing(x, name, o);
    flare(x, cx, cy, 130, '#ffb14e');
    sparks(x, 18, '#ffb14e', cx, cy, 50, 170);
  };
  FULL['butt-dao'] = strike('dao', { s: 470, cx: 330, cy: 180 }, 150, 372);
  FULL['butt-sword'] = strike('sword', { s: 500, cx: 335, cy: 180 }, 145, 372);
  FULL['butt-greatsword'] = strike('greatsword', { s: 540, cx: 345, cy: 165 }, 140, 372);
  FULL['butt-spear'] = strike('spear', { s: 540, cx: 345, cy: 165 }, 130, 385);
  FULL['butt-staff'] = strike('staff', { s: 540, cx: 345, cy: 165 }, 130, 385);
  FULL['butt-relic'] = strike('fist', { s: 330, cx: 300, cy: 290, rot: -70 }, 140, 235);
  FULL['butt-dagger'] = strike('fist', { s: 290, cx: 290, cy: 285, rot: -70 }, 135, 245);
  FULL['butt-bow'] = FULL['butt-fist'] = strike('boot', { s: 330, cx: 215, cy: 265, rot: -38 }, 385, 230);

  const FRAME = { _plate: plate, _ring: (x) => x.drawImage(img.ring, 8, 8, 496, 496), _ringc: (x) => x.drawImage(img.ringc, 0, 0, S, S) };

  // ---------- 招式與被動：每把武器一張圖集 ----------
  const brush = { S, TAU, RAD, img, paper, rnd: () => rnd(), filled, thing, backdrop, crescent, slash, streak, shine, sparks, flare, soil, moon, STEEL, MOON, WARM, RED, VOID, NIGHT };
  const skills = window.picsSkills(brush, window.picsFx(brush));
  Object.assign(FULL, skills['']);
  delete skills[''];
  // 最早畫在這個檔的招式也搬到各自的圖集
  for (const [k, l] of Object.entries({ dao: ['iai', 'lift'], greatsword: ['g-wheel', ...Object.keys(FULL).filter((id) => id.startsWith('m-'))] })) for (const id of l) {
    skills[k][id] = FULL[id];
    delete FULL[id];
  }

  // ---------- 拼成圖集 ----------
  const pack = (ids, pen) => {
  const atlas = Object.assign(document.createElement('canvas'), { width: COLS * PX, height: Math.ceil(ids.length / COLS) * PX });
  const out = atlas.getContext('2d');
  out.imageSmoothingQuality = 'high';
  ids.forEach((id, i) => {
    if (only && !only.includes(id)) return;
    seed = 7 + [...id].reduce((n, c) => n * 31 + c.charCodeAt(0) & 0xffffff, 1);
    const c = paper(), x = c.getContext('2d');
    (pen[id] || FRAME[id] || BARE[id])(x);
    if (pen[id]) {      // 四周壓暗，裁成圓的
      const g = x.createRadialGradient(256, 256, 178, 256, 256, 262);
      g.addColorStop(0, 'transparent');
      g.addColorStop(1, 'rgba(4,3,6,.72)');
      x.fillStyle = g;
      x.fillRect(0, 0, S, S);
      x.globalCompositeOperation = 'destination-in';
      x.fillStyle = '#000';
      x.beginPath();
      x.arc(256, 256, 240, 0, TAU);
      x.fill();
    }
    out.drawImage(c, i % COLS * PX + PAD, Math.floor(i / COLS) * PX + PAD, PX - PAD * 2, PX - PAD * 2);
  });
  return { ids, url: atlas.toDataURL('image/png') };
  };
  const sheets = { '': pack([...Object.keys(FRAME), ...Object.keys(BARE), ...Object.keys(FULL)], FULL) };
  for (const k in skills) sheets[k] = pack(Object.keys(skills[k]), skills[k]);
  return sheets;
})();

(async () => {
  const shots = {};
  for (const f of fs.readdirSync(SHOTS)) if (f.endsWith('.png')) shots[f.slice(0, -4)] = 'data:image/png;base64,' + fs.readFileSync(path.join(SHOTS, f)).toString('base64');
  const b = await chromium.launch();
  const p = await b.newPage();
  p.on('pageerror', (e) => console.error(e));
  for (const f of ['pics_fx.js', 'pics_skills.js']) await p.addScriptTag({ path: path.join(__dirname, f) });
  const sheets = await p.evaluate(page, { shots, COLS, PX, PAD, only: ONLY });
  await b.close();
  const out = ONLY ? process.argv[3] : ROOT + '/assets/ui';
  for (const k in sheets) fs.writeFileSync(`${out}/pics${k && '_' + k}.png`, Buffer.from(sheets[k].url.split(',')[1], 'base64'));
  const table = Object.entries(sheets).map(([k, v]) => `\t${JSON.stringify(k)}: ${JSON.stringify(v.ids).replace(/,/g, ', ')},`).join('\n');
  if (ONLY) return fs.writeFileSync(`${out}/ids.json`, JSON.stringify(Object.fromEntries(Object.entries(sheets).map(([k, v]) => [k, v.ids]))));
  fs.writeFileSync(ROOT + '/src/ui/pic_ids.gd', `extends RefCounted
## 由 tools/art/pics.js 產生：每張彩色圖集裡依序是哪些圖示，一列 ${COLS} 個，每格 ${PX} 像素、四周留 ${PAD} 像素。
## 空字串是 pics.png，按鍵、物品用的；其他是 pics_<名稱>.png：一把武器一張，share 是各武器共用的被動

const COLS := ${COLS}
const CELL := ${PX}
const PAD := ${PAD}
const SHEETS := {
${table}
}
`);
  console.log(Object.values(sheets).reduce((n, v) => n + v.ids.length, 0), '個彩色圖示');
})();
