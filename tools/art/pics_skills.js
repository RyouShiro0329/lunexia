// 每一招、每一個被動的圖示怎麼構圖。在瀏覽器裡跑，由 pics.js 載入；筆在 pics.js 與 pics_fx.js。
// 回傳 {圖集: {圖示名稱: 畫法}}：一把武器一張圖集，share 是各武器共用的被動，空字串是一直都會用到的那張（pics.png）。
// 補一招：在那把武器底下加一項，名稱和招式的 id 相同，畫滿 512×512 就好，裁圓與壓暗由 pics.js 做。
// 同一條路線用同一種底色，招式才分得出是哪個職業的；被動一律用灰底。
/* exported picsSkills */
function picsSkills(B, X) {
  const { img, rnd, thing: T, backdrop, slash: Sl, streak: K, flare: F, sparks: Z, moon, STEEL } = B;
  const { mix, flame, fireball, glowAt, cloud, line, bolt, twister, ground, cracks, chunks, rune, sigil, drop, rays, ringOf, cord, path, W, H, bow, man, ghost } = X;

  // ---------- 底色 ----------
  const P = {
    steel: STEEL, mute: ['#5d6272', '#262833', '#0b0b10'],
    rust: ['#94583f', '#3b1a14', '#0e0605'], jade: ['#4fae86', '#12403a', '#03110f'],
    blood: ['#a83428', '#3e0d0d', '#0e0304'], iron: ['#868a96', '#2f323d', '#0b0b11'],
    rose: ['#a84c62', '#3e1626', '#0e050a'], royal: ['#4274ca', '#162c62', '#050a1a'],
    azure: ['#3f9ac0', '#12384f', '#041018'], bronze: ['#ac8848', '#483214', '#110b05'],
    dusk: ['#6f4ea2', '#26163c', '#08040f'], olive: ['#92923e', '#363718', '#0c0d06'],
    forest: ['#549048', '#1a3e22', '#050f08'], earth: ['#967448', '#382a1a', '#0d0906'],
    ember: ['#c87230', '#50220c', '#120603'], clay: ['#92604e', '#3a1f1a', '#0e0606'],
    fire: ['#c2501c', '#4a1208', '#120302'], gale: ['#6fc0b0', '#1c4a50', '#051214'],
    storm: ['#5a78b8', '#1c2650', '#060818'], sea: ['#3a90d2', '#10386e', '#030d20'],
    frost: ['#8ac8e8', '#24506e', '#06121c'], stone: ['#a08254', '#3e2e1c', '#0e0a06'],
    star: ['#5e4ebc', '#1e1854', '#05041a'], rune: ['#b8943e', '#463212', '#120c03'],
    fate: ['#942a40', '#300c1c', '#0a0206'],
  };
  const SIL = '#c4d6f4', SKY = '#75caf1', GOLD = '#ffc46a', ORG = '#ff9238', RED = '#ff4636', GRN = '#6cf0b0', BLU = '#5cb8ff', VIO = '#b080ff', EAR = '#e8b468', TEA = '#5ce0d8', FOE = '#e0402e', ICE = '#a8e4ff';
  const on = (pal, fn) => (x) => { backdrop(x, P[pal]); fn(x); };
  const pas = (fn) => on('mute', fn);
  // 斜斜的速度線，往 dir 的方向跑
  const rush = (x, dir, col, n = 5, cx = 256, cy = 256, w = 7) => {
    const a = dir * Math.PI / 180, u = Math.cos(a), v = -Math.sin(a);
    for (let i = 0; i < n; i++) {
      const o = (i - (n - 1) / 2) * (330 / n), l = 170 + rnd() * 110, k = rnd() * 70 - 110;
      K(x, cx + u * (k - l) - v * o, cy + v * (k - l) + u * o, cx + u * (k + l * 0.5) - v * o, cy + v * (k + l * 0.5) + u * o, w, col);
    }
  };
  const hit = (x, cx, cy, r, col = ORG, n = 13) => {
    glowAt(x, cx, cy, r * 1.1, col, 0.8);
    for (let i = 0; i < n; i++) { const a = (i + rnd() * 0.7) / n * Math.PI * 2, l = r * (0.65 + rnd() * 0.75); K(x, cx + Math.cos(a) * r * 0.12, cy + Math.sin(a) * r * 0.12, cx + Math.cos(a) * l, cy + Math.sin(a) * l, r * 0.045, col); }
    F(x, cx, cy, r * 0.7, col);
  };
  const cutMark = (x, x0, y0, x1, y1, w = 14, col = RED) => K(x, x0, y0, x1, y1, w, col);
  const net = (x, cx, cy, r, sq = 1) => {
    for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2 + 0.2; cord(x, [[cx, cy], [cx + Math.cos(a) * r, cy + Math.sin(a) * r * sq]], 7); }
    for (const q of [0.36, 0.68, 1]) cord(x, Array.from({ length: 9 }, (_, i) => { const a = i / 8 * Math.PI * 2 + 0.2, k = r * q * (i % 2 ? 0.96 : 1); return [cx + Math.cos(a) * k, cy + Math.sin(a) * k * sq]; }), 7);
    for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2 + 0.2; T(x, 'weight', { s: 40, cx: cx + Math.cos(a) * r, cy: cy + Math.sin(a) * r * sq }); }
  };
  const glass = (x, cx, cy, r) => {      // 銅鏡：鏡面另外畫一道光
    T(x, 'mirror', { s: r * 2, cx, cy });
    x.save();
    x.beginPath();
    x.ellipse(cx, cy, r * 0.79, r * 0.8, 0, 0, Math.PI * 2);
    x.clip();
    const g = x.createLinearGradient(cx - r, cy - r, cx + r, cy + r);
    [[0, '#f4f8ff'], [0.35, '#8ea2c4'], [0.5, '#e8f0ff'], [0.62, '#5a6c90'], [1, '#1c2438']].forEach(([t, c]) => g.addColorStop(t, c));
    x.fillStyle = g;
    x.fillRect(cx - r, cy - r, r * 2, r * 2);
    x.restore();
  };
  const broken = (x, name, s, col = RED) => {      // 裂開的甲
    T(x, name, { s });
    x.save();
    x.globalCompositeOperation = 'source-over';
    for (const l of [[[250, 120], [276, 190], [238, 236], [282, 300], [252, 390]], [[276, 190], [340, 220], [372, 208]], [[238, 236], [176, 262], [150, 300]], [[282, 300], [344, 336]]]) line(x, l, 9, col, '#fff2d8', 12);
    x.restore();
  };
  const spray = (x, cx, cy, n, a0, a1, r0, r1, s = 20) => { for (let i = 0; i < n; i++) { const a = mix(a0, a1, (i + rnd() * 0.8) / n) * Math.PI / 180, r = mix(r0, r1, rnd()); drop(x, cx + Math.cos(a) * r, cy + Math.sin(a) * r, s * (0.5 + rnd() * 0.8), { rot: a * 180 / Math.PI + 90 }); } };
  const splash = (x, cx, cy, n, r0, r1, s = 18, a0 = 180, a1 = 360) => { for (let i = 0; i < n; i++) { const a = mix(a0, a1, (i + rnd() * 0.8) / n) * Math.PI / 180, r = mix(r0, r1, rnd()); drop(x, cx + Math.cos(a) * r, cy + Math.sin(a) * r, s * (0.5 + rnd() * 0.8), { rot: a * 180 / Math.PI + 90, hi: '#e8fbff', mid: '#3aa0ec', lo: '#0a3878' }); } };
  const hole = (x, cx, cy, r) => {      // 黑色的星
    ringOf(x, cx, cy, r * 1.75, r * 0.42, VIO, 0.36);
    const g = x.createRadialGradient(cx, cy, r * 0.6, cx, cy, r * 1.35);
    [[0, '#000'], [0.5, '#050009'], [0.62, '#f0dcff'], [0.75, '#8a48ff'], [1, 'transparent']].forEach(([t, c]) => g.addColorStop(t, c));
    x.fillStyle = g;
    x.beginPath();
    x.arc(cx, cy, r * 1.35, 0, Math.PI * 2);
    x.fill();
    Sl(x, cx, cy, r * 1.75, 8, 172, r * 0.36, VIO, 0.36);
  };
  const meteor = (x, cx, cy, s, dir, tail) => {      // 著火的隕石，dir 是飛的方向
    fireball(x, cx, cy, s * 0.42, { dir, tail, seed: 2 });
    T(x, 'stone', { s: s * 0.72, cx, cy, rot: cx % 90, bright: 1.25 });
    glowAt(x, cx + Math.cos(dir * Math.PI / 180) * s * 0.25, cy - Math.sin(dir * Math.PI / 180) * s * 0.25, s * 0.5, '#ff8a2a', 0.7);
  };
  const orb = (x, cx, cy, r, col) => { glowAt(x, cx, cy, r * 2.6, col, 0.9); glowAt(x, cx, cy, r * 1.5, col, 1); glowAt(x, cx, cy, r, '#fff', 1); };
  const beam = (x, x0, y0, x1, y1, w, col) => { line(x, [[x0, y0], [x1, y1]], w, col, '#fff', 26); };
  const shield = (x, cx, cy, s, o = {}) => T(x, 'shield', { s, cx, cy, ...o });

  // ---------- 刀 ----------
  const dao = {
    step: on('steel', (x) => {
      rush(x, 0, SIL, 5, 220, 270);
      ghost(x, 'dash', { cx: 130, cy: 270, s: 250, col: '#7f9ccc', a: 0.4 });
      man(x, 'dash', { cx: 295, cy: 262, s: 320, col: '#a8c8ff' });
    }),
    hard: on('steel', (x) => {
      ringOf(x, 256, 420, 190, 34, GOLD, 0.26);
      flame(x, 256, 440, 420, 420, { pal: 'gold', seed: 2, a: 0.55 });
      man(x, 'horse', { cy: 270, s: 330, col: '#ffcf70' });
    }),
    noto: on('steel', (x) => {
      Sl(x, 250, 330, 230, 190, 350, 46, SIL, 0.8);
      W(x, 'h_saya', 205, 300, 28, 400);
      W(x, 'dao', 325, 236, 208, 330);
      F(x, 268, 268, 105, '#d8e8ff');
    }),
    after: on('steel', (x) => {
      const J = man(x, 'guard', { cx: 190, cy: 280, s: 290, col: '#a8c8ff' });
      cutMark(x, 470, 70, 250, 250, 15, RED);
      H(x, 'dao', J.hand[0], 40, 300);
      F(x, 278, 226, 90, '#ffd9a0');
    }),
    'd-ring': on('steel', (x) => {
      for (const a of [200, 20]) Sl(x, 256, 300, 218, a, a + 175, 58, SIL, 0.5);
      const J = man(x, 'low', { cx: 236, cy: 236, s: 230, col: '#a8c8ff' });
      H(x, 'dao', J.hand[0], -10, 260);
      Sl(x, 256, 300, 218, 20, 165, 52, SIL, 0.5);
    }),
    'd-swallow': on('steel', (x) => {
      Sl(x, 180, 190, 270, -28, 78, 62, SIL);
      Sl(x, 170, 320, 270, 32, -78, 50, '#8fb4ff');
      W(x, 'dao', 210, 262, 28, 380);
      F(x, 408, 262, 60, '#dfeaff');
    }),
    'd-scab': on('steel', (x) => {
      rush(x, 30, SIL, 3, 170, 330);
      W(x, 'h_saya', 225, 300, 32, 480);
      hit(x, 390, 185, 130, GOLD);
    }),
    'd-recede': on('steel', (x) => {
      Sl(x, 60, 250, 340, -46, 46, 34, RED);
      const J = man(x, 'back', { cx: 175, cy: 270, s: 300, col: '#a8c8ff' });
      H(x, 'dao', J.hand[0], 60, 270);
      for (const y of [400, 430, 460]) K(x, 340, y, 90, y, 8, SIL);
    }),
    flash: on('steel', (x) => {
      K(x, 10, 300, 505, 232, 30, SIL);
      K(x, 40, 318, 470, 214, 8, '#fff');
      const J = man(x, 'low', { cx: 350, cy: 236, s: 250, col: '#c8dcff' });
      H(x, 'dao', J.hand[0], 6, 230);
      for (const u of [95, 160, 225]) { cutMark(x, u - 26, 375, u + 30, 175, 9, '#ff6a5a'); }
      F(x, 455, 238, 80, '#e8f2ff');
    }),
    'd-mirror': on('steel', (x) => {
      glass(x, 256, 250, 190);
      Sl(x, 256, 440, 215, 200, 340, 26, SIL, 0.24);
      W(x, 'h_saya', 256, 330, 10, 440);
      W(x, 'dao', 256, 286, 10, 400);
    }),
    'd-seiza': on('steel', (x) => {
      ringOf(x, 246, 415, 200, 26, SIL, 0.2);
      W(x, 'h_saya', 205, 338, 160, 330);
      man(x, 'sit', { cx: 256, cy: 256, s: 300, col: '#a8c8ff' });
      F(x, 318, 300, 56, '#dfeaff');
    }),
    'd-zan': on('steel', (x) => {
      for (const [r, a] of [[232, 0.9], [196, 0.6], [158, 0.35]]) { x.save(); x.globalAlpha = a; Sl(x, 256, 290, r, 195, 345, 26, SIL, 0.7); x.restore(); }
      const J = man(x, 'lunge', { cx: 236, cy: 300, s: 290, col: '#a8c8ff' });
      H(x, 'dao', J.hand[0], -24, 250);
    }),
    bolt: on('rust', (x) => {
      bolt(x, [20, 380], [480, 130], 15, '#ffb070', { fork: 4 });
      const J = man(x, 'dash', { cx: 262, cy: 250, s: 320, col: '#ffc890' });
      H(x, 'dao', J.hand[0], 25, 260);
    }),
    'd-hack': on('rust', (x) => {
      cutMark(x, 80, 120, 400, 430, 18, ORG);
      cutMark(x, 420, 110, 110, 430, 18, ORG);
      cutMark(x, 60, 240, 460, 300, 15, ORG);
      cutMark(x, 230, 50, 300, 470, 13, ORG);
      W(x, 'dao', 262, 250, 62, 470);
    }),
    'd-cross': on('rust', (x) => {
      man(x, 'stand', { cx: 300, cy: 262, s: 270, col: FOE, foe: true, flip: true });
      K(x, 20, 210, 490, 330, 20, ORG);
      K(x, 490, 190, 60, 350, 16, '#ffd8a0');
      W(x, 'dao', 175, 350, 200, 300);
    }),
    chase: on('rust', (x) => {
      man(x, 'flung', { cx: 330, cy: 130, s: 180, col: FOE, foe: true });
      Sl(x, 150, 250, 220, 60, -60, 44, ORG);
      const J = man(x, 'leap', { cx: 200, cy: 310, s: 290, col: '#ffc890' });
      H(x, 'dao', J.hand[0], 52, 250);
    }),
    'd-toss': on('rust', (x) => {
      ringOf(x, 270, 240, 178, 30, GOLD, 0.72);
      rush(x, 25, ORG, 3, 150, 330);
      W(x, 'h_saya', 268, 244, 28, 440);
      F(x, 440, 145, 70, GOLD);
    }),
    'd-sand': on('rust', (x) => {
      cloud(x, 360, 210, 330, 330, { hi: '#e8c890', lo: '#6a4420', seed: 1 });
      cloud(x, 290, 300, 260, 220, { hi: '#d8b078', lo: '#54341a', seed: 2 });
      T(x, 'boot', { s: 260, cx: 165, cy: 330, rot: -30 });
      Z(x, 34, '#f0c880', 330, 230, 50, 190);
    }),
    triple: on('rust', (x) => {
      const l = [[60, 420], [390, 330], [110, 215], [440, 90]];
      for (let i = 1; i < 4; i++) K(x, ...l[i - 1], ...l[i], 20, ORG);
      for (const [i, a] of [[1, 0.45], [2, 0.7]]) ghost(x, 'dash', { cx: l[i][0], cy: l[i][1] + 10, s: 150, col: '#ffb070', flip: i === 1 ? false : true, a });
      const J = man(x, 'dash', { cx: 350, cy: 150, s: 230, col: '#ffd0a0' });
      H(x, 'dao', J.hand[0], 35, 190);
    }),
    'd-gut': on('blood', (x) => {
      const Q = man(x, 'back', { cx: 345, cy: 262, s: 300, col: FOE, foe: true, flip: true });
      const J = man(x, 'grab', { cx: 180, cy: 280, s: 300, col: '#ffb8a0' });
      H(x, 'dao', [J.hand[1][0], J.hand[1][1] + 34], 6, 250);
      spray(x, Q.hip[0], Q.hip[1] - 60, 9, -80, 60, 30, 130, 24);
      F(x, 330, 262, 60, '#ff7a5a');
    }),
    'd-chaos': on('rust', (x) => {
      man(x, 'back', { cx: 256, cy: 268, s: 270, col: FOE, foe: true });
      // 五刀繞著敵人轉一圈，頭尾錯開成風車狀
      for (let i = 0; i < 5; i++) { const a = (i * 72 - 100) * Math.PI / 180, b = a + 1.72; K(x, 256 + Math.cos(a) * 235, 258 + Math.sin(a) * 225, 256 + Math.cos(b) * 185, 258 + Math.sin(b) * 178, 20, i % 2 ? '#ffd090' : ORG); }
      W(x, 'dao', 256, 262, 52, 330);
      F(x, 256, 262, 40, GOLD);
    }),
    'd-prone': on('rust', (x) => {
      ground(x, 400, '#7a5236', '#140a06');
      Sl(x, 330, 385, 175, 175, 350, 34, ORG, 0.2);
      Sl(x, 256, 120, 250, 20, 160, 26, RED, 0.35);
      const J = man(x, 'slide', { cx: 215, cy: 325, s: 330, col: '#ffc890' });
      H(x, 'dao', J.hand[0], 4, 250);
    }),
    'd-string': on('jade', (x) => {
      Sl(x, 60, 256, 380, -36, 36, 34, GRN);
      Sl(x, 0, 256, 350, -30, 30, 16, '#c8ffe4');
      for (const y of [170, 256, 342]) K(x, 40, y, 300, y, 7, GRN);
      W(x, 'dao', 165, 268, 80, 370);
    }),
    'm-gale': on('jade', (x) => { twister(x, 256, 455, 80, 40, 205, GRN); Z(x, 20, '#c8ffe4', 256, 260, 80, 220); }),
    'd-void': on('jade', (x) => {
      const g = x.createRadialGradient(330, 210, 10, 330, 210, 150);
      g.addColorStop(0, '#000'); g.addColorStop(0.7, '#021410'); g.addColorStop(1, 'transparent');
      x.fillStyle = g; x.fillRect(0, 0, 512, 512);
      ringOf(x, 330, 210, 150, 22, GRN);
      K(x, 215, 300, 450, 110, 18, '#d8ffec');
      W(x, 'h_saya', 140, 400, 32, 260);
      W(x, 'dao', 175, 330, 46, 250);
    }),
    'd-haze': on('jade', (x) => {
      cloud(x, 170, 330, 380, 300, { hi: '#e4f8ee', lo: '#4a7c70', seed: 3 });
      ghost(x, 'back', { cx: 256, cy: 250, s: 320, col: '#8affd0', a: 0.75 });
      cloud(x, 350, 360, 360, 260, { hi: '#f0fff8', lo: '#4a7c70', seed: 4, a: 0.92 });
      cloud(x, 230, 440, 460, 220, { hi: '#d8f4e8', lo: '#3a6a60', seed: 5, a: 0.95 });
    }),
    'd-wrap': on('jade', (x) => {
      for (const y of [150, 256, 362]) Sl(x, 256, y, 180, 190, 350, 26, GRN, 0.3);
      man(x, 'stand', { s: 350, col: '#a0ffd8' });
      for (const y of [150, 256, 362]) Sl(x, 256, y, 180, 170, 12, 34, GRN, 0.3);
    }),
    'd-pull': on('jade', (x) => {
      for (const [y, u] of [[130, 470], [210, 500], [310, 500], [390, 470]]) K(x, u, y, 215, mix(y, 262, 0.72), 14, GRN);
      man(x, 'flung', { cx: 385, cy: 262, s: 190, col: FOE, foe: true, flip: true });
      Sl(x, 230, 260, 150, 110, 250, 40, GRN);
      W(x, 'dao', 140, 270, 130, 330);
    }),
    'd-weasel': on('jade', (x) => {
      Sl(x, 190, 190, 165, 170, 360, 44, GRN);
      Sl(x, 330, 330, 165, -20, 185, 44, GRN);
      Sl(x, 250, 262, 90, 200, 420, 28, '#d8ffec');
      for (const [u, v] of [[95, 330], [130, 372], [165, 410]]) cutMark(x, u, v, u + 90, v - 120, 8, RED);
      F(x, 256, 262, 60, '#d8ffec');
    }),
    'd-heaven': on('jade', (x) => {
      twister(x, 256, 480, 60, 60, 235, GRN);
      for (const [u, v, f] of [[130, 160, false], [385, 210, true], [225, 290, false]]) man(x, 'flung', { cx: u, cy: v, s: 120, col: FOE, foe: true, flip: f });
      cutMark(x, 60, 350, 450, 90, 16, '#d8ffec');
      cutMark(x, 80, 90, 430, 340, 13, '#d8ffec');
    }),
    'd-cleft': on('jade', (x) => {
      ground(x, 385, '#3a6a50', '#04100c');
      cracks(x, 256, 425, 215, GRN, { sq: 0.2, n: 7 });
      rays(x, 330, 420, 7, 20, 330, 20, GRN, 235, 305);
      Sl(x, 60, 260, 230, 60, -50, 40, '#c8ffe4');
      W(x, 'dao', 150, 270, 58, 320);
    }),
    'd-fall': on('jade', (x) => {
      ground(x, 410, '#3a6a50', '#04100c');
      ringOf(x, 270, 425, 215, 34, GRN, 0.24);
      for (const u of [120, 190, 340, 410]) K(x, u, 60, u, 330, 9, GRN);
      const J = man(x, 'fall', { cx: 250, cy: 200, s: 270, col: '#a0ffd8' });
      H(x, 'dao', J.hand[0], -72, 250);
      F(x, 285, 410, 85, '#c8ffe4');
    }),
    sheath: pas((x) => { W(x, 'h_saya', 225, 290, 46, 440); W(x, 'dao', 316, 200, 46, 300); F(x, 270, 246, 66, '#dfeaff'); }),
    flow: pas((x) => { Sl(x, 256, 256, 200, 100, 300, 44, SKY); Sl(x, 256, 256, 200, -80, 120, 44, GOLD); W(x, 'dao', 256, 256, 46, 370); }),
  };

  // ---------- 單手劍 ----------
  const thrust = (x, dir, col, cx = 256, cy = 256, len = 440, o = {}) => { rush(x, dir, col, 3, cx - 40, cy); W(x, 'sword', cx, cy, dir, len, o); };
  const tip = (cx, cy, dir, len) => [cx + Math.cos(dir * Math.PI / 180) * len / 2, cy - Math.sin(dir * Math.PI / 180) * len / 2];
  const sword = {
    's-thrust': on('rose', (x) => { rush(x, 12, '#ffb0c0', 4, 200, 280); W(x, 'sword', 245, 266, 12, 450); F(x, ...tip(245, 266, 12, 440), 80, '#ffd0d8'); }),
    's-low': on('rose', (x) => {
      ground(x, 400, '#6a3a40', '#10060a');
      Sl(x, 256, 375, 215, 190, 350, 44, '#ffb0c0', 0.24);
      const J = man(x, 'low', { cx: 215, cy: 290, s: 300, col: '#ffc0cc' });
      H(x, 'sword', J.hand[0], -18, 270);
    }),
    's-side': on('rose', (x) => {
      K(x, 256, 40, 256, 480, 16, RED);
      ghost(x, 'stand', { cx: 270, cy: 262, s: 300, col: '#c06078', a: 0.35 });
      const J = man(x, 'weave', { cx: 150, cy: 285, s: 270, col: '#ffc0cc' });
      H(x, 'sword', J.hand[0], 12, 280);
      Sl(x, 190, 300, 210, -50, 30, 36, '#ffb0c0');
    }),
    's-cross': on('rose', (x) => { K(x, 256, 25, 256, 490, 28, '#ff9ab0'); K(x, 25, 240, 490, 240, 28, '#ff9ab0'); F(x, 256, 240, 110, '#ffe0e6'); W(x, 'sword', 270, 270, 46, 330); }),
    's-lunge': on('rose', (x) => { for (const [y, l] of [[150, 380], [256, 440], [362, 380]]) { K(x, 20, y, 330, y, 10, '#ffb0c0'); W(x, 'sword', 290, y, 0, l * 0.92); } }),
    's-ripo': on('rose', (x) => {
      W(x, 'greatsword', 330, 170, 215, 380);
      W(x, 'sword', 220, 300, 52, 420);
      hit(x, 300, 208, 130, GOLD);
    }),
    's-fly': on('rose', (x) => {
      rush(x, 18, '#ffb0c0', 6, 210, 290);
      const J = man(x, { t: 72, hd: -40, a: [[108, 108], [-70, -80]], l: [[-60, -70], [-78, -84]] }, { cx: 195, cy: 285, s: 290, col: '#ffc0cc' });
      H(x, 'sword', J.hand[0], 18, 270);
      F(x, 452, 178, 60, '#ffe0e6');
    }),
    's-feint': on('rose', (x) => {
      x.save(); x.globalAlpha = 0.4; W(x, 'sword', 250, 180, 25, 400); x.restore();
      x.save(); x.globalAlpha = 0.6; W(x, 'sword', 250, 240, 8, 400); x.restore();
      W(x, 'sword', 250, 320, -10, 430);
      Sl(x, 130, 250, 190, 230, 110, 30, '#ffb0c0');
    }),
    's-turn': on('rose', (x) => { Sl(x, 256, 270, 205, 160, 390, 52, '#ffb0c0'); K(x, 480, 60, 300, 230, 14, RED); W(x, 'sword', 236, 290, 62, 400); F(x, 298, 214, 74, GOLD); }),
    's-stance': on('rose', (x) => {
      const J = man(x, { t: -4, a: [[62, 78], [-40, 40]], l: [[34, 4], [-34, -20]] }, { cx: 185, cy: 275, s: 310, col: '#ffc0cc' });
      Sl(x, 210, 262, 215, -58, 58, 24, '#ffb0c0');
      H(x, 'sword', J.hand[0], 42, 290);
    }),
    's-thousand': on('rose', (x) => {
      for (let i = 0; i < 9; i++) { const a = (i * 40 + 10) * Math.PI / 180; K(x, 256 + Math.cos(a) * 60, 256 + Math.sin(a) * 60, 256 + Math.cos(a) * 238, 256 + Math.sin(a) * 238, 15, i % 2 ? '#ffd0d8' : '#ff8aa4'); }
      ringOf(x, 256, 256, 150, 18, '#ffb0c0');
      const J = man(x, { t: 6, a: [[130, 150], [-100, -120]], l: [[60, -50], [-8, -14]] }, { cx: 244, cy: 270, s: 260, col: '#ffe0e6' });
      H(x, 'sword', J.hand[0], 62, 200);
    }),
    's-final': on('rose', (x) => {
      for (let i = 0; i < 8; i++) { const a = (i * 45 + 22) * Math.PI / 180; W(x, 'sword', 256 + Math.cos(a) * 160, 256 + Math.sin(a) * 160, 180 - (i * 45 + 22), 210); }
      hit(x, 256, 256, 150, '#ff8aa4', 12);
    }),
    's-chase': on('rose', (x) => {
      man(x, 'back', { cx: 385, cy: 250, s: 230, col: FOE, foe: true });
      for (const [u, a] of [[95, 0.35], [160, 0.6]]) ghost(x, 'lunge', { cx: u, cy: 290, s: 210, col: '#ff9ab0', a });
      const J = man(x, 'lunge', { cx: 225, cy: 290, s: 240, col: '#ffc0cc' });
      H(x, 'sword', J.hand[0], 8, 190);
    }),
    's-bind': on('rose', (x) => { W(x, 'greatsword', 256, 236, 128, 430); W(x, 'sword', 256, 276, 40, 440); for (const y of [215, 250, 285]) Sl(x, 256, y, 74, 160, 20, 18, '#ffb0c0', 0.4); F(x, 256, 250, 70, GOLD); }),
    's-bash': on('royal', (x) => { rush(x, 0, BLU, 4, 170, 256); shield(x, 215, 262, 310); hit(x, 405, 230, 130, GOLD); }),
    's-charge': on('royal', (x) => {
      for (const r of [225, 185]) Sl(x, 220, 262, r, -62, 62, 34, BLU);
      const J = man(x, 'dash', { cx: 190, cy: 280, s: 290, col: '#a8c8ff' });
      shield(x, 335, 240, 200);
      for (const y of [410, 440]) K(x, 30, y, 260, y, 9, BLU);
    }),
    's-wall': on('royal', (x) => {
      ground(x, 415, '#3a4a70', '#060a18');
      shield(x, 120, 290, 220); shield(x, 392, 290, 220); shield(x, 256, 262, 300);
      Sl(x, 256, 300, 235, 195, 345, 22, GOLD, 0.95);
    }),
    's-poke': on('royal', (x) => { rush(x, 0, BLU, 3, 330, 190); W(x, 'sword', 320, 190, 4, 360); shield(x, 200, 290, 300); F(x, 478, 180, 60, '#d0e4ff'); }),
    's-disc': on('royal', (x) => {
      K(x, 60, 440, 420, 330, 16, BLU); K(x, 420, 330, 90, 210, 14, BLU); K(x, 90, 210, 330, 140, 12, BLU);
      F(x, 420, 330, 60, GOLD); F(x, 90, 212, 55, GOLD);
      ringOf(x, 330, 165, 140, 20, SKY, 0.6);
      shield(x, 330, 165, 230, { rot: 20 });
    }),
    's-edge': on('royal', (x) => {
      ground(x, 400, '#3a4a70', '#060a18');
      cracks(x, 256, 420, 200, GOLD, { sq: 0.25 });
      for (const u of [150, 256, 362]) K(x, u, 30, u, 230, 11, BLU);
      x.save(); x.translate(256, 240); x.scale(0.42, 1); x.translate(-256, -240); shield(x, 256, 240, 320); x.restore();
      hit(x, 256, 408, 100, GOLD);
    }),
    's-ultl': on('royal', (x) => {
      for (const [u, v] of [[470, 90], [505, 230], [480, 400]]) K(x, u, v, 290, mix(v, 256, 0.75), 14, RED);
      for (const r of [235, 195, 155]) Sl(x, 190, 256, r, -52, 52, 26, GOLD);
      shield(x, 195, 262, 330, { halo: '#ffc46a' });
      F(x, 268, 200, 90, '#fff0d0');
    }),
    's-fort': on('royal', (x) => {
      ground(x, 380, '#46587e', '#070b1a');
      for (const r of [230, 165, 100]) ringOf(x, 256, 410, r, 26, GOLD, 0.27);
      for (const u of [150, 362]) K(x, u, 20, u, 280, 13, BLU);
      const J = man(x, 'fall', { cx: 250, cy: 165, s: 210, col: '#a8c8ff' });
      shield(x, 256, 318, 210, { rot: 90 });
      chunks(x, 7, 256, 390, 120, 220, { s: 52 });
    }),
    's-taunt': on('royal', (x) => { for (const r of [225, 180, 135]) ringOf(x, 256, 262, r, 18, RED); shield(x, 240, 275, 270); W(x, 'sword', 320, 215, 130, 330); F(x, 268, 250, 90, GOLD); }),
    's-heave': on('royal', (x) => {
      ground(x, 415, '#3a4a70', '#060a18');
      man(x, 'flung', { cx: 335, cy: 125, s: 190, col: FOE, foe: true });
      Sl(x, 170, 250, 220, 55, -65, 44, BLU);
      x.save(); x.translate(230, 320); x.rotate(-0.5); x.scale(1, 0.5); x.translate(-230, -320); shield(x, 230, 320, 290); x.restore();
    }),
  };

  // ---------- 雙手劍 ----------
  const GS = 'greatsword';
  const greatsword = {
    'g-sweep': on('blood', (x) => { for (const a of [190, 10]) Sl(x, 256, 280, 225, a, a + 175, 66, ORG, 0.52); W(x, GS, 262, 262, 18, 440); Sl(x, 256, 280, 225, 25, 150, 56, ORG, 0.52); }),
    'g-up': on('blood', (x) => { man(x, 'flung', { cx: 350, cy: 120, s: 180, col: FOE, foe: true }); Sl(x, 150, 210, 270, 75, -45, 74, ORG); W(x, GS, 235, 300, 58, 420); Z(x, 16, GOLD, 330, 200, 40, 150); }),
    'g-guard': on('blood', (x) => { for (const [u, v] of [[480, 110], [505, 256], [480, 400]]) K(x, u, v, 300, mix(v, 256, 0.7), 14, RED); W(x, GS, 235, 262, 88, 470); Sl(x, 180, 256, 150, -65, 65, 22, GOLD); F(x, 262, 215, 105, GOLD); }),
    'g-step': on('blood', (x) => {
      rush(x, 0, ORG, 3, 190, 330);
      Sl(x, 220, 300, 230, -80, 40, 54, ORG);
      const J = man(x, 'lunge', { cx: 190, cy: 290, s: 270, col: '#ffc8a8' });
      H(x, GS, J.hand[0], 24, 310);
    }),
    'g-three': on('blood', (x) => { Sl(x, 256, 380, 240, 205, 335, 52, '#ffc890', 0.55); Sl(x, 130, 256, 240, 55, -55, 52, ORG); K(x, 330, 20, 210, 490, 26, RED); W(x, GS, 256, 262, 46, 380); }),
    'g-quake': on('blood', (x) => {
      ground(x, 370, '#7a4a34', '#120806');
      cracks(x, 262, 405, 240, ORG, { sq: 0.32, n: 10 });
      W(x, GS, 256, 215, -84, 420);
      chunks(x, 8, 256, 390, 110, 215, { s: 64 });
      F(x, 262, 395, 110, GOLD);
    }),
    'g-air': on('blood', (x) => { for (const [r, w] of [[300, 56], [235, 44], [175, 34]]) Sl(x, 160, 256, r, -48, 48, w, r > 250 ? '#ffe0c8' : ORG); W(x, GS, 150, 262, 66, 400); }),
    'g-cry': on('blood', (x) => {
      for (const r of [240, 195, 150]) ringOf(x, 268, 200, r, 20, ORG);
      flame(x, 256, 480, 440, 420, { pal: 'red', seed: 3, a: 0.8 });
      man(x, 'roar', { cx: 256, cy: 280, s: 320, col: '#ff9a5a' });
    }),
    'g-ram': on('blood', (x) => {
      rush(x, 0, ORG, 4, 160, 290);
      man(x, 'back', { cx: 375, cy: 262, s: 260, col: FOE, foe: true, flip: false });
      const J = man(x, { t: 40, hd: -20, a: [[-30, -70], [-60, -40]], l: [[70, 4], [-44, -52]] }, { cx: 200, cy: 280, s: 290, col: '#ffc8a8' });
      hit(x, 300, 212, 110, GOLD);
    }),
    'g-leap': on('blood', (x) => {
      ground(x, 415, '#7a4a34', '#120806');
      Sl(x, 200, 290, 235, 215, 372, 56, ORG);
      const J = man(x, 'leap', { cx: 200, cy: 220, s: 270, col: '#ffc8a8' });
      H(x, GS, J.hand[0], -40, 330);
      F(x, 425, 412, 80, GOLD);
    }),
    'g-whirl': on('blood', (x) => {
      for (const [y, r] of [[380, 160], [290, 215], [190, 235]]) for (const a of [15, 195]) Sl(x, 256, y, r, a, a + 168, 38, ORG, 0.26);
      W(x, GS, 256, 262, 14, 440);
      for (const [y, r] of [[380, 160], [290, 215]]) Sl(x, 256, y, r, 15, 165, 36, '#ffc890', 0.26);
      F(x, 460, 210, 50, GOLD);
    }),
    'g-cleave': on('blood', (x) => {
      ground(x, 330, '#7a4a34', '#120806');
      x.save(); x.fillStyle = '#080202'; x.beginPath(); [[256, 335], [205, 512], [320, 512]].forEach((p) => x.lineTo(...p)); x.fill(); x.restore();
      flame(x, 256, 500, 220, 330, { pal: 'fire', seed: 1 });
      K(x, 256, 10, 256, 505, 34, ORG);
      W(x, GS, 256, 175, 90, 400, { halo: '#ff7a3a' });
      chunks(x, 6, 256, 420, 120, 210, { s: 62 });
    }),
    'g-tow': on('blood', (x) => {
      ground(x, 385, '#7a4a34', '#120806');
      K(x, 20, 450, 330, 425, 18, ORG);
      const J = man(x, 'run', { cx: 315, cy: 250, s: 280, col: '#ffc8a8' });
      H(x, GS, J.hand[0], 205, 330);
      Z(x, 26, GOLD, 100, 420, 20, 110);
      chunks(x, 4, 90, 420, 30, 90, { s: 40 });
    }),
    'g-press': on('blood', (x) => {
      rays(x, 256, 150, 11, 40, 260, 14, ORG);
      const J = man(x, 'lift', { cx: 256, cy: 330, s: 290, col: '#ffc8a8' });
      H(x, GS, [J.hand[0][0], J.hand[0][1] - 4], 58, 330, { halo: '#ff8a3a' });
    }),
    'g-pierce': on('iron', (x) => { T(x, 'cuirass', { s: 330, cx: 330, cy: 262 }); rush(x, 14, SIL, 3, 110, 330); W(x, GS, 170, 300, 14, 380); F(x, 348, 252, 90, GOLD); }),
    'g-stepon': on('iron', (x) => {
      T(x, 'bearskin', { s: 330, cx: 256, cy: 425, rot: 90 });
      const J = man(x, 'stomp', { cx: 230, cy: 210, s: 260, col: '#d8e0f0' });
      H(x, GS, J.hand[1], -62, 290);
      Sl(x, 250, 380, 130, 200, 340, 22, SIL, 0.25);
    }),
    'g-crack': on('iron', (x) => { broken(x, 'cuirass', 390); W(x, GS, 350, 150, 225, 320); F(x, 258, 232, 90, GOLD); }),
    'g-hook': on('iron', (x) => { Sl(x, 250, 300, 220, 220, 350, 46, SIL); T(x, 'helm', { s: 230, cx: 345, cy: 340 }); W(x, GS, 200, 200, 135, 420); hit(x, 318, 268, 120, GOLD); }),
    'g-leg': on('iron', (x) => { ground(x, 420, '#54586a', '#0a0a10'); T(x, 'boot', { s: 270, cx: 330, cy: 280 }); K(x, 20, 350, 495, 290, 24, RED); W(x, GS, 170, 345, 8, 350); }),
    'g-saw': on('iron', (x) => { for (const [y, a] of [[210, 1], [256, -1], [302, 1]]) K(x, 256 - a * 230, y + a * 24, 256 + a * 230, y - a * 24, 13, RED); W(x, GS, 256, 256, 24, 480); spray(x, 290, 270, 12, 10, 170, 40, 190, 26); }),
    'g-drill': on('iron', (x) => {
      for (const r of [215, 160, 105]) Sl(x, 330, 256, r, 100, 260, 26, SIL, 1);
      T(x, 'shield', { s: 270, cx: 375, cy: 256 });
      for (const l of [[375, 90], [470, 200], [450, 370], [340, 430]]) K(x, 372, 256, ...l, 9, ORG);
      W(x, GS, 235, 256, 0, 460);
      hit(x, 392, 256, 130, GOLD);
    }),
    'g-dragon': on('iron', (x) => {
      flame(x, 256, 500, 430, 390, { pal: 'red', seed: 0 });
      T(x, 'eye', { s: 300, cx: 256, cy: 350 });
      for (const u of [120, 392]) K(x, u, 10, u + (256 - u) * 0.3, 260, 14, SIL);
      W(x, GS, 256, 190, -90, 440, { halo: '#ff5a3a' });
      F(x, 256, 380, 110, '#ffb090');
    }),
    'g-pry': on('iron', (x) => { broken(x, 'cuirass', 340, ORG); Sl(x, 170, 260, 220, 60, -40, 36, SIL); W(x, GS, 190, 330, 38, 400); F(x, 325, 220, 66, GOLD); }),
    'g-hang': on('iron', (x) => {
      T(x, 'bearskin', { s: 400, cx: 300, cy: 300, rot: 18 });
      cutMark(x, 300, 190, 275, 470, 16, RED);
      W(x, GS, 262, 180, -78, 270);
      man(x, { t: 10, a: [[172, 176], [160, 170]], l: [[14, -20], [-14, -40]] }, { cx: 215, cy: 270, s: 260, col: '#d8e0f0' });
    }),
  };

  // ---------- 長槍 ----------
  const spear = {
    'p-flurry': on('azure', (x) => { for (const [d, a] of [[26, 0.45], [-26, 0.45], [13, 0.7], [-13, 0.7]]) { x.save(); x.globalAlpha = a; W(x, 'spear', 270, 256 - d * 5, d, 400); x.restore(); } W(x, 'spear', 256, 256, 0, 480); for (const d of [-20, 0, 20]) F(x, 460, 256 - d * 7, 45, TEA); }),
    'p-sweep': on('azure', (x) => { Sl(x, 256, 300, 225, 185, 355, 56, TEA, 0.62); W(x, 'spear', 250, 290, 158, 460); hit(x, 440, 330, 80, GOLD); }),
    'p-vault': on('azure', (x) => {
      ground(x, 420, '#3a6a74', '#051014');
      W(x, 'spear', 190, 290, 66, 380);
      Sl(x, 160, 430, 330, 262, 330, 24, TEA);
      man(x, { t: 60, a: [[60, 40], [80, 60]], l: [[-80, -110], [-60, -100]] }, { cx: 305, cy: 150, s: 250, col: '#b0f0ff' });
    }),
    'p-up': on('azure', (x) => { man(x, 'flung', { cx: 340, cy: 115, s: 180, col: FOE, foe: true }); Sl(x, 130, 240, 260, 65, -40, 56, TEA); W(x, 'spear', 220, 300, 58, 440); }),
    'p-dash': on('azure', (x) => {
      rush(x, 0, TEA, 5, 170, 262);
      const J = man(x, 'dash', { cx: 190, cy: 280, s: 280, col: '#b0f0ff' });
      W(x, 'spear', 290, 262, 0, 400);
      F(x, 470, 262, 75, '#c8f8ff');
    }),
    'p-jump': on('azure', (x) => {
      ground(x, 415, '#3a6a74', '#051014');
      const J = man(x, 'fall', { cx: 205, cy: 165, s: 250, col: '#b0f0ff' });
      W(x, 'spear', 290, 260, -62, 380);
      for (const [u, v] of [[70, 40], [130, 20], [330, 10]]) K(x, u, v, u + 80, v + 180, 9, TEA);
      F(x, 375, 420, 80, '#c8f8ff');
    }),
    'p-trip': on('azure', (x) => { ground(x, 400, '#3a6a74', '#051014'); T(x, 'boot', { s: 220, cx: 330, cy: 250, rot: -28 }); Sl(x, 256, 385, 215, 190, 350, 34, TEA, 0.24); W(x, 'spear', 240, 372, 172, 450); F(x, 330, 355, 60, GOLD); }),
    'p-toss': on('azure', (x) => { Sl(x, 256, 380, 260, 215, 325, 40, TEA); W(x, 'spear', 250, 330, 100, 400); man(x, 'limp', { cx: 236, cy: 118, s: 240, col: FOE, foe: true }); F(x, 232, 150, 56, GOLD); }),
    'p-hop': on('azure', (x) => {
      for (const [u, y] of [[95, 420], [225, 380], [365, 420]]) Sl(x, u, y, 62, 185, 355, 18, GOLD, 0.35);
      Sl(x, 160, 330, 90, 205, 335, 14, TEA); Sl(x, 295, 320, 90, 205, 335, 14, TEA);
      const J = man(x, 'leap', { cx: 300, cy: 190, s: 250, col: '#b0f0ff' });
      H(x, 'spear', J.hand[0], -58, 320);
    }),
    'p-turn': on('azure', (x) => { for (const r of [225, 160]) for (const a of [20, 200]) Sl(x, 256, 262, r, a, a + 165, 36, TEA); W(x, 'spear', 256, 262, 40, 470); }),
    'p-drive': on('azure', (x) => {
      for (const r of [210, 150, 95]) Sl(x, 250, 256, r, -70, 70, 30, TEA);
      rush(x, 0, '#c8f8ff', 6, 170, 256, 9);
      W(x, 'spear', 240, 256, 0, 500, { halo: '#5ce0ff' });
      F(x, 470, 256, 110, '#e0fcff');
    }),
    'p-heaven': on('azure', (x) => {
      ground(x, 415, '#3a6a74', '#051014');
      flame(x, 256, 360, 260, 370, { pal: 'blue', seed: 1 });
      W(x, 'spear', 256, 240, -90, 440, { halo: '#8ae8ff' });
      ringOf(x, 256, 430, 215, 34, TEA, 0.24);
      F(x, 256, 428, 120, '#e0fcff');
    }),
    'p-three': on('azure', (x) => { const l = [[50, 390], [330, 420], [150, 200], [470, 120]]; for (let i = 1; i < 4; i++) K(x, ...l[i - 1], ...l[i], 20, TEA); for (const [u, v] of l.slice(1, 3)) F(x, u, v, 60, GOLD); W(x, 'spear', 330, 155, 14, 320); }),
    'p-fall': on('azure', (x) => {
      ground(x, 405, '#3a6a74', '#051014');
      cracks(x, 256, 425, 180, TEA, { sq: 0.24 });
      W(x, 'spear', 256, 290, -90, 400);
      man(x, 'stomp', { cx: 256, cy: 130, s: 200, col: '#b0f0ff' });
      F(x, 256, 420, 80, '#c8f8ff');
    }),
    'p-long': on('azure', (x) => { K(x, 10, 380, 500, 120, 26, TEA); W(x, 'spear', 256, 250, 28, 560); F(x, 478, 132, 70, '#e0fcff'); }),
    'p-nail': on('bronze', (x) => { ground(x, 395, '#7a5c30', '#120c05'); T(x, 'boot', { s: 260, cx: 262, cy: 325 }); W(x, 'spear', 290, 200, -76, 430); spray(x, 300, 360, 7, 190, 350, 40, 130, 22); F(x, 320, 385, 56, GOLD); }),
    'p-brace': on('bronze', (x) => {
      ground(x, 400, '#7a5c30', '#120c05');
      const J = man(x, 'kneel', { cx: 160, cy: 300, s: 260, col: '#ffe0a8' });
      W(x, 'spear', 285, 285, 32, 480);
      for (const [y, l] of [[90, 0], [150, 20], [40, 30]]) K(x, 505, y - 30, 380 + l, y + 40, 12, RED);
      F(x, 440, 178, 64, GOLD);
    }),
    'p-wheel': on('bronze', (x) => {
      for (let i = 0; i < 4; i++) { x.save(); x.globalAlpha = 0.3 + i * 0.12; W(x, 'spear', 256, 256, 46 + i * 45, 430); x.restore(); }
      for (const r of [225, 165]) ringOf(x, 256, 256, r, 26, GOLD);
      W(x, 'spear', 256, 256, 46, 460);
    }),
    'p-press': on('bronze', (x) => { ground(x, 380, '#7a5c30', '#120c05'); man(x, 'down', { cx: 300, cy: 390, s: 290, col: FOE, foe: true }); W(x, 'spear', 230, 300, -18, 460); for (const u of [180, 256, 332]) K(x, u, 70, u, 260, 13, GOLD); F(x, 300, 335, 66, GOLD); }),
    'p-hedge': on('bronze', (x) => { for (const [u, d, l] of [[90, 104, 330], [172, 97, 390], [256, 90, 420], [340, 83, 390], [422, 76, 330]]) W(x, 'spear', u, 265, d, l); ground(x, 405, '#7a5c30', '#120c05'); chunks(x, 8, 256, 450, 40, 215, { s: 46, a0: 185, a1: 355 }); }),
    'p-recoil': on('bronze', (x) => { for (const [u, v] of [[60, 60], [30, 200], [60, 350]]) K(x, u + 420, v, 300, 250, 12, RED); for (const r of [230, 180, 130]) Sl(x, 170, 262, r, -44, 44, 28, GOLD); W(x, 'spear', 235, 262, 0, 470, { halo: '#ffb84a' }); F(x, 455, 262, 95, '#fff0d0'); }),
    'p-myriad': on('bronze', (x) => {
      for (const [u, v, l] of [[90, 130, 200], [420, 120, 200], [170, 90, 230], [345, 80, 230]]) { x.save(); x.globalAlpha = 0.75; W(x, 'spear', u, v, -90, l); x.restore(); K(x, u, v - 130, u, v + 40, 7, GOLD); }
      for (const [u, v, d, l] of [[110, 330, -84, 250], [400, 330, -96, 250], [190, 310, -88, 300], [325, 310, -92, 300], [256, 250, -90, 380]]) W(x, 'spear', u, v, d, l);
      ground(x, 430, '#7a5c30', '#120c05');
      Z(x, 18, GOLD);
    }),
    'p-back': on('bronze', (x) => { for (const y of [395, 425, 455]) K(x, 330, y, 60, y, 9, GOLD); const J = man(x, 'back', { cx: 165, cy: 275, s: 280, col: '#ffe0a8' }); for (const [d, a] of [[16, 0.5], [-14, 0.5]]) { x.save(); x.globalAlpha = a; W(x, 'spear', 320, 225 - d * 4, d, 330); x.restore(); } W(x, 'spear', 315, 228, 0, 370); F(x, 478, 228, 55, GOLD); }),
    'p-flag': on('bronze', (x) => { ringOf(x, 256, 425, 215, 30, GOLD, 0.22); glowAt(x, 280, 200, 230, '#ffb84a', 0.5); T(x, 'flag', { s: 430, cx: 262, cy: 232 }); }),
    'p-surge': pas((x) => { for (const [y, l, w] of [[400, 180, 9], [330, 260, 12], [250, 340, 15]]) K(x, 40, y, 40 + l, y - l * 0.35, w, TEA); W(x, 'spear', 280, 220, 20, 420); }),
    'p-tread': pas((x) => { Sl(x, 256, 400, 190, 185, 355, 36, TEA, 0.3); Sl(x, 256, 345, 130, 185, 355, 24, '#d8fcff', 0.3); T(x, 'boot', { s: 290, cx: 262, cy: 215 }); }),
    'p-impale': pas((x) => { man(x, 'run', { cx: 360, cy: 255, s: 260, col: FOE, foe: true, flip: true }); W(x, 'spear', 200, 290, 18, 400); F(x, 372, 232, 74, GOLD); }),
    'p-turf': pas((x) => { ringOf(x, 256, 400, 215, 30, GOLD, 0.3); for (const [u, d] of [[120, 98], [392, 82]]) W(x, 'spear', u, 290, d, 300); T(x, 'flag', { s: 320, cx: 270, cy: 230 }); }),
  };

  // ---------- 短劍 ----------
  const D = 'dagger';
  const dagger = {
    'k-flurry': on('dusk', (x) => { for (const [a, b, c, d] of [[70, 150, 440, 260], [80, 260, 450, 360], [120, 70, 460, 160]]) K(x, a, b, c, d, 17, VIO); W(x, D, 236, 290, 40, 380); }),
    'k-throw': on('dusk', (x) => { rush(x, 22, VIO, 4, 180, 300); W(x, D, 285, 235, 22, 370); F(x, 455, 168, 50, '#e0c8ff'); }),
    'k-slide': on('dusk', (x) => { ground(x, 410, '#4a3a68', '#08050f'); man(x, 'stand', { cx: 330, cy: 215, s: 270, col: FOE, foe: true, flip: true }); K(x, 30, 400, 480, 360, 16, VIO); const J = man(x, 'slide', { cx: 190, cy: 345, s: 280, col: '#d8c0ff' }); H(x, D, J.hand[0], 20, 170); }),
    'k-heel': on('dusk', (x) => { ground(x, 420, '#4a3a68', '#08050f'); T(x, 'boot', { s: 320, cx: 290, cy: 250 }); cutMark(x, 90, 400, 330, 260, 18, RED); W(x, D, 135, 385, 38, 260); spray(x, 215, 330, 7, 90, 220, 20, 110, 22); }),
    'k-behind': on('dusk', (x) => { Sl(x, 256, 240, 215, 190, 350, 26, VIO, 0.7); man(x, 'stand', { cx: 320, cy: 262, s: 310, col: FOE, foe: true }); const J = man(x, 'lunge', { cx: 165, cy: 300, s: 250, col: '#d8c0ff' }); H(x, D, J.hand[0], 8, 190); F(x, 318, 250, 60, RED); }),
    'k-image': on('dusk', (x) => {
      ghost(x, 'dash', { cx: 130, cy: 215, s: 230, col: '#8a5ae0', flip: true, a: 0.65 });
      ghost(x, 'dash', { cx: 385, cy: 215, s: 230, col: '#8a5ae0', a: 0.65 });
      const J = man(x, 'lunge', { cx: 246, cy: 300, s: 270, col: '#e0ccff' });
      H(x, D, J.hand[0], 12, 190);
    }),
    'k-hide': on('dusk', (x) => { ghost(x, 'crouch', { cy: 250, s: 310, col: '#a070ff', a: 0.6 }); cloud(x, 256, 400, 480, 260, { hi: '#5a3a80', lo: '#0a0414', seed: 6 }); cloud(x, 130, 320, 260, 260, { hi: '#4a2e70', lo: '#0a0414', seed: 7, a: 0.9 }); cloud(x, 400, 330, 260, 240, { hi: '#4a2e70', lo: '#0a0414', seed: 8, a: 0.9 }); }),
    'k-throat': on('dusk', (x) => { const J = man(x, { t: -6, hd: -24, a: [[20, 40], [-15, 10]], l: [[8, 4], [-10, -14]] }, { cx: 256, cy: 470, k: 640, col: FOE, foe: true }); K(x, 60, 275, 460, 215, 24, RED); W(x, D, 165, 290, 14, 330); spray(x, 300, 250, 10, 0, 80, 30, 170, 26); }),
    'k-chain': on('dusk', (x) => { const l = [[80, 400], [200, 130], [330, 380], [440, 130]]; for (let i = 1; i < 4; i++) K(x, ...l[i - 1], ...l[i], 16, VIO); l.forEach(([u, v], i) => { ghost(x, 'dash', { cx: u, cy: v, s: 150, col: '#c8a0ff', flip: i % 2 === 1, a: 0.45 + i * 0.18 }); }); W(x, D, 256, 262, 60, 190); }),
    'k-swap': on('dusk', (x) => { Sl(x, 256, 262, 205, 200, 340, 34, VIO, 0.75); Sl(x, 256, 262, 205, 20, 160, 34, RED, 0.75); man(x, 'dash', { cx: 135, cy: 262, s: 210, col: '#d8c0ff' }); man(x, 'back', { cx: 385, cy: 262, s: 210, col: FOE, foe: true }); }),
    'k-hundred': on('dusk', (x) => { for (let i = 0; i < 12; i++) { const y = 80 + i * 31, u = 90 + (i * 97) % 130; K(x, u, y + 16, u + 250, y - 12, 8, i % 3 ? VIO : '#f0d8ff'); } for (const [y, d, a] of [[150, 10, 0.55], [365, -10, 0.55], [205, 5, 0.75], [310, -5, 0.75]]) { x.save(); x.globalAlpha = a; W(x, D, 300, y, d, 280); x.restore(); } W(x, D, 270, 258, 0, 390); F(x, 462, 258, 85, '#f0d8ff'); }),
    'k-void': (x) => { backdrop(x, ['#1c1028', '#0a0510', '#020104']); W(x, D, 256, 256, -90, 440, { bright: 0.75, halo: '#50209a' }); K(x, 60, 330, 455, 175, 18, RED); T(x, 'eye', { s: 1, cx: -9, cy: -9 }); F(x, 256, 253, 60, '#ff8a80'); },
    'k-hook': on('dusk', (x) => { man(x, 'back', { cx: 310, cy: 262, s: 330, col: FOE, foe: true }); Sl(x, 330, 250, 175, 200, 110, 34, RED); W(x, D, 170, 215, -28, 300); spray(x, 250, 300, 9, 60, 170, 20, 140, 24); }),
    'k-drop': on('dusk', (x) => { ghost(x, 'low', { cx: 256, cy: 400, s: 260, col: '#8a5ae0', a: 0.8 }); for (const u of [140, 380]) K(x, u, 20, u, 230, 11, VIO); const J = man(x, 'fall', { cx: 235, cy: 175, s: 270, col: '#d8c0ff' }); H(x, D, J.hand[0], -78, 220); F(x, 322, 372, 60, '#f0d8ff'); }),
    'k-fan': on('olive', (x) => { for (const d of [40, 20, 0, -20, -40]) { const a = d * Math.PI / 180; K(x, 70, 256, 70 + Math.cos(a) * 330, 256 - Math.sin(a) * 330, 8, '#f0f0a0'); W(x, D, 70 + Math.cos(a) * 300, 256 - Math.sin(a) * 300, d, 210); } }),
    'k-bomb': on('olive', (x) => { fireball(x, 340, 330, 120, { seed: 1 }); Sl(x, 300, 430, 300, 205, 262, 16, GOLD); T(x, 'flask', { s: 290, cx: 210, cy: 240, rot: 24 }); flame(x, 268, 118, 80, 110, { rot: 20 }); }),
    'k-peg': on('olive', (x) => { T(x, 'boot', { s: 260, cx: 300, cy: 325 }); W(x, D, 300, 240, -84, 300); for (const [u, v, d] of [[70, 110, -30], [60, 220, -14]]) { K(x, u - 50, v - 20, u + 160, v + 60, 7, '#f0f0a0'); W(x, D, u + 40, v + 20, d, 150); } F(x, 308, 372, 56, RED); }),
    'k-boom': on('olive', (x) => { Sl(x, 256, 256, 205, 195, 345, 36, '#f0f0a0', 0.72); Sl(x, 256, 256, 205, 15, 165, 36, '#f0f0a0', 0.72); W(x, D, 370, 165, -40, 240); W(x, D, 142, 348, 140, 240); }),
    'k-bury': on('olive', (x) => { for (const [u, d, l] of [[110, 100, 170], [185, 95, 200], [256, 90, 220], [327, 85, 200], [402, 80, 170]]) { W(x, D, u, 300, d, l); } ground(x, 330, '#7a6c38', '#0e0c05', 2); for (const [u, l] of [[150, 150], [222, 180], [292, 180], [362, 150]]) W(x, D, u, 390, 90, l); ground(x, 420, '#7a6c38', '#0e0c05', 4); }),
    'k-wire': on('olive', (x) => { ground(x, 400, '#7a6c38', '#0e0c05', 2); T(x, 'stake', { s: 210, cx: 95, cy: 330 }); x.save(); x.translate(512, 0); x.scale(-1, 1); T(x, 'stake', { s: 210, cx: 95, cy: 330 }); x.restore(); cord(x, [[95, 288], [256, 300], [417, 288]], 14); T(x, 'boot', { s: 250, cx: 262, cy: 205, rot: -14 }); F(x, 270, 300, 60, GOLD); }),
    'k-thousand': on('olive', (x) => { for (let i = 0; i < 14; i++) { const d = i * 360 / 14, a = d * Math.PI / 180; W(x, D, 256 + Math.cos(a) * 165, 256 - Math.sin(a) * 165, d, 140); } ringOf(x, 256, 256, 96, 20, '#f0f0a0'); man(x, 'float', { s: 165, col: '#fff4c0' }); }),
    'k-rain': on('olive', (x) => { for (const [u, v, l] of [[90, 210, 150], [165, 120, 170], [256, 210, 200], [345, 110, 170], [425, 220, 150], [130, 340, 160], [330, 330, 180], [220, 385, 140], [410, 375, 140]]) { K(x, u, v - l * 0.95, u, v, 6, '#f0f0a0'); W(x, D, u, v, -90, l); } }),
    'k-stream': on('olive', (x) => { for (const [u, v, l, a] of [[90, 370, 150, 0.55], [180, 320, 180, 0.7], [280, 262, 210, 0.85], [400, 190, 250, 1]]) { K(x, u - 120, v + 65, u, v, 8, '#f0f0a0'); x.save(); x.globalAlpha = a; W(x, D, u, v, 29, l); x.restore(); } }),
    'k-smoke': on('olive', (x) => { cloud(x, 180, 310, 420, 380, { hi: '#f0f0e8', lo: '#4a4a40', seed: 1 }); man(x, { t: -40, hd: 10, a: [[110, 130], [-90, -60]], l: [[60, -20], [20, -60]] }, { cx: 345, cy: 180, s: 230, col: '#fff4c0', rot: 14, flip: true }); cloud(x, 280, 400, 460, 240, { hi: '#e8e8dc', lo: '#4a4a40', seed: 2 }); }),
    'k-unseen': pas((x) => { cloud(x, 256, 330, 440, 330, { hi: '#6a4a98', lo: '#0c0618', seed: 9 }); W(x, D, 256, 236, -90, 360, { halo: '#8a4aff' }); T(x, 'eye', { s: 1, cx: -9, cy: -9 }); }),
    'k-five': pas((x) => { for (let i = 0; i < 5; i++) W(x, D, 110 + i * 73, 262, 90, i === 4 ? 330 : 230, i === 4 ? { halo: '#ffb040' } : {}); }),
    'k-snare': pas((x) => { T(x, 'trap', { s: 370, cx: 256, cy: 340 }); T(x, 'core', { s: 200, cx: 250, cy: 180, halo: '#e0263a' }); }),
    't-shade': pas((x) => { ghost(x, 'dash', { cx: 170, cy: 262, s: 270, col: '#7a48d8', a: 0.5 }); man(x, 'dash', { cx: 310, cy: 262, s: 280, col: '#d8c0ff' }); }),
  };

  // ---------- 弓 ----------
  const LEAF = '#c0f090';
  const shot = { // 飛出去的箭
    fly: (x, cx, cy, dir, len, col = LEAF, o = {}) => { const a = dir * Math.PI / 180; K(x, cx - Math.cos(a) * len, cy + Math.sin(a) * len, cx + Math.cos(a) * len * 0.3, cy - Math.sin(a) * len * 0.3, len * 0.035, col); W(x, 'arrow', cx, cy, dir, len, o); },
  };
  const bowp = {
    'b-charge': on('forest', (x) => { for (const r of [215, 160]) ringOf(x, 262, 256, r, 16, GOLD); bow(x, 215, 270, 30, 330, { halo: '#ffc850' }); F(x, 400, 162, 95, GOLD); }),
    'b-three': on('forest', (x) => { for (const [u, v] of [[215, 130], [270, 250], [215, 370]]) shot.fly(x, u + 40, v, 0, 330); }),
    'b-back': on('forest', (x) => { Sl(x, 200, 420, 260, 235, 320, 24, LEAF); const J = man(x, { t: -20, hd: 26, a: [[70, 72], [-60, 80]], l: [[60, 10], [20, -50]] }, { cx: 190, cy: 235, s: 280, col: '#d8f8b0' }); bow(x, J.hand[0][0] + 6, J.hand[0][1], -10, 200); }),
    'b-fan': on('forest', (x) => { for (const d of [36, 18, 0, -18, -36]) { const a = d * Math.PI / 180; shot.fly(x, 60 + Math.cos(a) * 270, 256 - Math.sin(a) * 270, d, 270); } }),
    'b-pierce': on('forest', (x) => { for (const u of [190, 290, 385]) ringOf(x, u, 256, 34, 12, LEAF, 3.4); K(x, 5, 256, 500, 256, 20, LEAF); W(x, 'arrow', 256, 256, 0, 480); F(x, 468, 256, 72, '#f0ffd0'); }),
    'b-twin': on('forest', (x) => { shot.fly(x, 225, 180, -14, 400); shot.fly(x, 225, 330, 14, 400); F(x, 415, 256, 84, GOLD); }),
    'b-gaze': on('forest', (x) => { ringOf(x, 256, 256, 205, 14, GOLD); for (const [u0, v0, u1, v1] of [[256, 30, 256, 130], [256, 482, 256, 382], [30, 256, 130, 256], [482, 256, 382, 256]]) K(x, u0, v0, u1, v1, 9, GOLD); T(x, 'eye', { s: 290, cx: 256, cy: 256 }); x.save(); x.beginPath(); x.arc(256, 256, 126, 0, 7); x.lineWidth = 14; x.strokeStyle = '#1a120a'; x.stroke(); x.lineWidth = 7; x.strokeStyle = '#e0b060'; x.stroke(); x.restore(); }),
    'b-lob': on('forest', (x) => { ground(x, 420, '#4a6a34', '#070f06'); Sl(x, 210, 420, 330, 200, 300, 14, LEAF); for (const [u, v, l] of [[290, 250, 220], [370, 200, 250], [440, 280, 200]]) { K(x, u - 60, v - 200, u, v, 7, LEAF); W(x, 'arrow', u, v, -74, l); } Sl(x, 370, 430, 120, 190, 350, 20, GOLD, 0.26); }),
    'b-refit': on('forest', (x) => { T(x, 'target', { s: 280, cx: 340, cy: 270 }); for (const [v, d] of [[190, -20], [350, 20]]) W(x, 'arrow', 262, v, d, 210); shot.fly(x, 200, 270, 0, 330); hit(x, 350, 270, 90, GOLD); }),
    'b-break': on('forest', (x) => { x.save(); x.beginPath(); x.ellipse(320, 235, 170, 130, 0, 0, 7); x.clip(); T(x, 'eye', { s: 380, cx: 320, cy: 235 }); x.restore(); for (const [u, v] of [[470, 90], [490, 260], [420, 400], [250, 60]]) K(x, 320, 235, u, v, 8, RED); shot.fly(x, 180, 330, 34, 340); F(x, 320, 236, 70, '#ffd0a0'); }),
    'b-sun': on('forest', (x) => { glowAt(x, 330, 200, 260, '#ffb020', 0.9); rays(x, 330, 200, 14, 70, 250, 18, GOLD); beam(x, 20, 405, 500, 88, 24, '#ffd040'); W(x, 'arrow', 290, 226, 33, 430, { halo: '#ffe080' }); }),
    'b-snipe': on('forest', (x) => { ringOf(x, 330, 200, 135, 12, RED); ringOf(x, 330, 200, 70, 9, RED); for (const [u0, v0, u1, v1] of [[330, 20, 330, 110], [330, 380, 330, 290], [150, 200, 240, 200], [505, 200, 420, 200]]) K(x, u0, v0, u1, v1, 8, RED); shot.fly(x, 205, 325, 45, 380); F(x, 330, 200, 60, '#ffd0c0'); }),
    'b-prone': on('forest', (x) => { ground(x, 385, '#4a6a34', '#070f06'); K(x, 200, 318, 500, 300, 12, LEAF); man(x, 'prone', { cx: 175, cy: 355, s: 300, col: '#d8f8b0' }); bow(x, 335, 318, 3, 190); F(x, 470, 302, 50, GOLD); }),
    'b-close': on('forest', (x) => { man(x, 'flung', { cx: 380, cy: 240, s: 240, col: FOE, foe: true }); bow(x, 160, 270, 8, 320); hit(x, 312, 246, 120, GOLD); }),
    'b-slide': on('earth', (x) => { ground(x, 400, '#7a5e38', '#0f0a05'); for (const y of [428, 455]) K(x, 20, y, 300, y, 9, EAR); const J = man(x, 'slide', { cx: 190, cy: 335, s: 290, col: '#ffe4b8' }); bow(x, J.hand[0][0], J.hand[0][1], 14, 190, { arrow: false }); for (const [u, v, d] of [[360, 130, 26], [390, 200, 16], [410, 275, 6]]) shot.fly(x, u, v, d, 170, EAR); }),
    'b-net': on('earth', (x) => { glowAt(x, 256, 256, 230, '#c08038', 0.7); man(x, 'crouch', { cx: 256, cy: 262, s: 300, col: '#ff4a34', foe: true }); net(x, 256, 250, 200); }),
    'b-fire': on('earth', (x) => { fireball(x, 350, 175, 96, { dir: 42, tail: 330, seed: 1 }); W(x, 'arrow', 235, 290, 42, 400); T(x, 'flask', { s: 120, cx: 335, cy: 195, rot: 48 }); }),
    'b-hoof': on('earth', (x) => { Sl(x, 256, 440, 110, 190, 350, 22, GOLD, 0.3); const J = man(x, { t: 30, hd: 20, a: [[40, 36], [-20, 110]], l: [[70, -40], [10, -60]] }, { cx: 225, cy: 160, s: 240, col: '#ffe4b8' }); for (const [u, v, d] of [[240, 360, -96], [330, 340, -72], [410, 280, -52]]) shot.fly(x, u, v, d, 180, EAR); bow(x, J.hand[0][0], J.hand[0][1], -66, 180, { arrow: false }); }),
    'b-bind': on('earth', (x) => { ground(x, 405, '#7a5e38', '#0f0a05'); T(x, 'boot', { s: 240, cx: 256, cy: 300 }); T(x, 'rope', { s: 190, cx: 262, cy: 265 }); W(x, 'arrow', 270, 235, -66, 400); F(x, 336, 402, 50, GOLD); }),
    'b-hour': on('earth', (x) => { for (const [u, v] of [[90, 130], [200, 80], [320, 90], [430, 140]]) { K(x, u - 25, v - 110, u, v, 6, GOLD); W(x, 'arrow', u, v, -76, 150); } for (const r of [215, 165, 115]) Sl(x, 160, 300, r, -42, 42, 18, GOLD); T(x, 'tusk', { s: 290, cx: 210, cy: 320, rot: 6 }); }),
    'b-rain': on('earth', (x) => { for (let i = 0; i < 15; i++) { const v = 60 + (i * 137) % 390, u = 110 + (i * 89) % 300; shot.fly(x, u, v, 10 - (v - 256) * 0.03, 130, GOLD); } shot.fly(x, 262, 256, 6, 340, GOLD, { halo: '#ffc040' }); }),
    'b-cord': on('earth', (x) => { ground(x, 400, '#7a5e38', '#0f0a05'); T(x, 'stake', { s: 260, cx: 140, cy: 300 }); cord(x, [[150, 255], [300, 262], [500, 235]], 13); T(x, 'trap', { s: 210, cx: 355, cy: 400 }); F(x, 355, 330, 74, ORG); }),
    'b-parth': on('earth', (x) => { rush(x, 0, EAR, 4, 230, 300); const J = man(x, 'rear', { cx: 300, cy: 285, s: 300, col: '#ffe4b8' }); bow(x, J.hand[0][0], J.hand[0][1], 180, 210); shot.fly(x, 95, J.hand[0][1] - 50, 176, 170, GOLD); }),
    'b-snap': pas((x) => { Sl(x, 256, 256, 215, 200, 340, 28, LEAF); bow(x, 256, 285, 40, 330); }),
    'b-yard': pas((x) => { T(x, 'target', { s: 190, cx: 385, cy: 160 }); path(x, [[60, 440], [335, 205]], 8, GOLD); for (let i = 0; i < 6; i++) { const t = i / 5, u = mix(75, 320, t), v = mix(427, 218, t); path(x, [[u - 16, v - 18], [u + 16, v + 18]], 8, GOLD); } W(x, 'arrow', 215, 250, 40, 230); }),
    'b-nerve': pas((x) => { T(x, 'skull', { s: 270, cx: 330, cy: 200 }); shot.fly(x, 195, 335, 45, 330, GOLD); F(x, 312, 218, 58, RED); }),
    'b-caught': pas((x) => { T(x, 'trap', { s: 400, cx: 262, cy: 350 }); W(x, 'arrow', 250, 200, -68, 330); F(x, 310, 340, 60, RED); }),
    'b-gallop': pas((x) => { rush(x, 0, LEAF, 3, 190, 360); const J = man(x, 'run', { cx: 220, cy: 280, s: 290, col: '#d8f8b0' }); bow(x, 335, 215, 12, 230); }),
    'i-draw': pas((x) => { bow(x, 235, 275, 45, 370, { out: 0 }); F(x, 380, 130, 60, GOLD); }),
  };

  // ---------- 拳 ----------
  const fists = (x, cx, cy, s, rot, o = {}) => T(x, 'fist', { s, cx, cy, rot, ...o });
  const fist = {
    'f-rush': on('ember', (x) => { for (const [u, v, s, a] of [[120, 160, 150, 0.5], [130, 350, 160, 0.6], [230, 110, 170, 0.75], [250, 390, 180, 0.85]]) { K(x, u - 130, v, u + 30, v, 10, ORG); x.save(); x.globalAlpha = a; fists(x, u + 40, v, s, 90); x.restore(); } K(x, 20, 256, 260, 256, 18, ORG); fists(x, 320, 254, 270, 90); F(x, 452, 254, 90, GOLD); }),
    'f-upper': on('ember', (x) => { Sl(x, 110, 230, 250, 75, -40, 74, ORG); fists(x, 285, 215, 290, 8); hit(x, 300, 90, 100, GOLD); }),
    'f-side': on('ember', (x) => { rush(x, 0, ORG, 3, 170, 300); man(x, 'kick', { cx: 235, cy: 262, s: 370, col: '#ffcf90' }); hit(x, 440, 240, 110, GOLD); }),
    'f-slip': on('ember', (x) => { K(x, 490, 110, 170, 150, 18, RED); const J = man(x, 'weave', { cx: 210, cy: 300, s: 300, col: '#ffcf90' }); Sl(x, 250, 290, 190, 60, -50, 44, ORG); fists(x, 390, 195, 150, 60); }),
    'f-body': on('ember', (x) => { man(x, { t: 34, a: [[70, 100], [40, 60]], l: [[10, 0], [-20, -24]] }, { cx: 365, cy: 240, s: 320, col: FOE, foe: true, flip: true }); man(x, 'body', { cx: 190, cy: 320, s: 270, col: '#ffcf90' }); hit(x, 318, 285, 100, GOLD); }),
    'f-crack': on('ember', (x) => { broken(x, 'cuirass', 360, ORG); fists(x, 170, 300, 260, 62); hit(x, 285, 240, 120, GOLD); }),
    'f-step': on('ember', (x) => { rush(x, 0, ORG, 5, 180, 262); man(x, 'punch', { cx: 245, cy: 270, s: 360, col: '#ffcf90' }); F(x, 425, 205, 70, GOLD); }),
    'f-weave': on('ember', (x) => { Sl(x, 256, 150, 170, 200, 340, 22, ORG, 0.5); for (const [u, a, f] of [[120, 0.4, true], [392, 0.4, false]]) ghost(x, 'weave', { cx: u, cy: 290, s: 260, col: ORG, a, flip: f }); man(x, 'guard', { cx: 256, cy: 285, s: 300, col: '#ffcf90' }); }),
    'f-brace': on('ember', (x) => { for (const [v0, v1] of [[70, 170], [200, 225], [350, 290]]) K(x, 495, v0, 330, v1, 14, RED); man(x, { t: 26, hd: -10, a: [[-10, 100], [-40, 60]], l: [[56, -10], [-50, -50]] }, { cx: 225, cy: 275, s: 330, col: '#ffcf90' }); Sl(x, 170, 240, 170, -60, 60, 26, GOLD); F(x, 330, 215, 74, GOLD); }),
    'f-ground': on('ember', (x) => { ground(x, 360, '#80502c', '#120804'); cracks(x, 256, 405, 235, ORG, { sq: 0.32, n: 11 }); chunks(x, 9, 256, 390, 130, 225, { s: 66 }); fists(x, 256, 270, 290, 180); hit(x, 256, 405, 110, GOLD); }),
    'f-hundred': on('ember', (x) => { for (let i = 0; i < 12; i++) { const d = i * 30 + 8, a = d * Math.PI / 180, r = 150 + (i % 3) * 28; K(x, 256, 256, 256 + Math.cos(a) * 235, 256 + Math.sin(a) * 235, 9, ORG); x.save(); x.globalAlpha = 0.72; fists(x, 256 + Math.cos(a) * r, 256 + Math.sin(a) * r, 100, d + 90); x.restore(); } fists(x, 256, 256, 240, 0, { halo: '#ff9a3a' }); }),
    'f-one': on('ember', (x) => { for (const r of [230, 180]) ringOf(x, 256, 256, r, 26, ORG); rays(x, 256, 256, 16, 110, 245, 14, GOLD); flame(x, 256, 470, 400, 440, { pal: 'fire', seed: 1, a: 0.85 }); fists(x, 256, 256, 330, 0, { halo: '#ffb040', bright: 1.3 }); }),
    'f-spin': on('ember', (x) => { for (const [y, r] of [[150, 200], [250, 222], [350, 190]]) Sl(x, 256, y, r, 190, 350, 28, ORG, 0.3); man(x, { t: -20, hd: 10, a: [[-60, 0], [80, 60]], l: [[92, 90], [-4, -8]] }, { cx: 245, cy: 262, s: 330, col: '#ffcf90' }); for (const [y, r] of [[150, 200], [250, 222], [350, 190]]) Sl(x, 256, y, r, 170, 14, 30, ORG, 0.3); }),
    'f-inch': on('ember', (x) => { T(x, 'cuirass', { s: 250, cx: 385, cy: 262 }); for (const r of [150, 105, 60]) Sl(x, 290, 256, r, -62, 62, 20, GOLD); fists(x, 165, 262, 270, 90); F(x, 300, 256, 110, '#fff0d0'); }),
    'f-throw': on('clay', (x) => { man(x, { t: 90, hd: 0, a: [[60, 90], [120, 100]], l: [[-80, -100], [-100, -70]] }, { cx: 256, cy: 130, s: 290, col: FOE, foe: true }); man(x, 'lift', { cx: 256, cy: 325, s: 300, col: '#ffc8a0' }); Sl(x, 256, 260, 225, -70, 50, 28, ORG); }),
    'f-lock': on('clay', (x) => { T(x, 'boot', { s: 300, cx: 290, cy: 235, rot: 16 }); Sl(x, 280, 200, 175, 160, 420, 30, RED); T(x, 'hand', { s: 260, cx: 170, cy: 350, rot: 30 }); F(x, 300, 300, 56, RED); }),
    'f-tackle': on('clay', (x) => { rush(x, 0, ORG, 4, 150, 270); man(x, 'back', { cx: 370, cy: 225, s: 280, col: FOE, foe: true, rot: 0 }); man(x, { t: 76, hd: -50, a: [[86, 92], [70, 88]], l: [[-60, -74], [-84, -88]] }, { cx: 205, cy: 300, s: 320, col: '#ffc8a0' }); F(x, 330, 285, 70, GOLD); }),
    'f-swing': on('clay', (x) => { for (const a of [10, 190]) Sl(x, 256, 300, 225, a, a + 170, 40, ORG, 0.42); man(x, 'horse', { cx: 200, cy: 270, s: 270, col: '#ffc8a0' }); man(x, { t: 84, hd: 10, a: [[100, 90], [80, 100]], l: [[-88, -90], [-94, -92]] }, { cx: 375, cy: 262, s: 210, col: FOE, foe: true }); Sl(x, 256, 300, 225, 25, 150, 34, ORG, 0.42); }),
    'f-pin': on('clay', (x) => { ground(x, 390, '#7a5442', '#100806'); man(x, 'down', { cx: 300, cy: 395, s: 300, col: FOE, foe: true }); Sl(x, 256, 400, 220, 190, 350, 24, ORG, 0.22); man(x, { t: 34, hd: 0, a: [[30, 24], [50, 40]], l: [[104, -40], [40, -96]] }, { cx: 215, cy: 245, s: 280, col: '#ffc8a0' }); F(x, 300, 350, 54, GOLD); }),
    'f-catch': on('clay', (x) => { K(x, 495, 170, 330, 236, 22, RED); fists(x, 350, 215, 190, 250); T(x, 'hand', { s: 340, cx: 195, cy: 290, rot: 14 }); F(x, 300, 225, 84, GOLD); }),
    'f-drop': on('clay', (x) => { ground(x, 410, '#7a5442', '#100806'); cracks(x, 256, 430, 220, ORG, { sq: 0.24 }); for (const u of [110, 170, 340, 400]) K(x, u, 20, u, 280, 11, ORG); man(x, { t: 172, hd: 0, a: [[60, 60], [-60, -60]], l: [[176, 182], [-176, 190]] }, { cx: 285, cy: 260, s: 260, col: FOE, foe: true }); man(x, { t: 168, hd: -20, a: [[100, 110], [80, 100]], l: [[150, 120], [-170, -130]] }, { cx: 215, cy: 235, s: 280, col: '#ffc8a0' }); hit(x, 256, 415, 110, GOLD); }),
    'f-forge': on('clay', (x) => { ground(x, 395, '#7a5442', '#100806'); cracks(x, 256, 430, 225, ORG, { sq: 0.22 }); Sl(x, 256, 350, 205, 185, 268, 38, ORG); Sl(x, 256, 350, 205, 355, 272, 38, ORG); man(x, 'down', { cx: 105, cy: 385, s: 170, col: FOE, foe: true }); man(x, 'down', { cx: 407, cy: 385, s: 170, col: FOE, foe: true, flip: true }); man(x, 'flung', { cx: 256, cy: 92, s: 165, col: FOE, foe: true }); man(x, 'lift', { cx: 256, cy: 290, s: 270, col: '#ffc8a0' }); hit(x, 105, 415, 56, GOLD); hit(x, 407, 415, 56, GOLD); }),
    'f-toss': on('clay', (x) => { Sl(x, 210, 270, 200, 60, -70, 26, ORG); man(x, 'flung', { cx: 270, cy: 120, s: 210, col: FOE, foe: true }); T(x, 'hand', { s: 280, cx: 230, cy: 360, rot: 4 }); K(x, 256, 330, 256, 200, 10, GOLD); }),
    'f-choke': on('clay', (x) => { man(x, { t: 18, hd: 16, a: [[60, 150], [40, 140]], l: [[24, -10], [-20, -30]] }, { cx: 300, cy: 400, k: 560, col: FOE, foe: true }); man(x, { t: 24, hd: -8, a: [[70, 60], [80, 110]], l: [[70, -10], [40, -30]] }, { cx: 165, cy: 330, k: 400, col: '#ffc8a0' }); for (const r of [60, 90]) Sl(x, 350, 150, r, -70, 40, 13, RED); }),
    'f-tempo': pas((x) => { for (const [u, a] of [[110, 0.4], [200, 0.65]]) { x.save(); x.globalAlpha = a; fists(x, u, 262, 210, 90); x.restore(); } fists(x, 320, 260, 250, 90); for (const y of [150, 370]) K(x, 40, y, 330, y, 10, ORG); }),
    'f-settle': pas((x) => { ringOf(x, 256, 410, 195, 28, GOLD, 0.26); ringOf(x, 256, 410, 120, 18, GOLD, 0.26); man(x, 'horse', { cy: 262, s: 340, col: '#ffcf90' }); }),
    'f-crater': pas((x) => { ground(x, 330, '#7a5a40', '#100906'); cracks(x, 256, 405, 230, ORG, { sq: 0.36, n: 10 }); man(x, 'down', { cx: 256, cy: 320, s: 270, col: FOE, foe: true }); chunks(x, 7, 256, 350, 150, 215, { s: 56 }); }),
    'f-sprain': pas((x) => { T(x, 'boot', { s: 300, cx: 256, cy: 262 }); T(x, 'bandage', { s: 150, cx: 180, cy: 190 }); for (const [u, v] of [[330, 150], [365, 190], [350, 240]]) K(x, 300, 215, u + 50, v - 10, 8, RED); }),
    't-grab': pas((x) => { T(x, 'hand', { s: 400, cx: 256, cy: 262 }); }),
    't-lock': pas((x) => { T(x, 'chain', { s: 400 }); T(x, 'hand', { s: 270, cx: 230, cy: 285, rot: 14 }); }),
    't-smash': pas((x) => { ground(x, 380, '#5a5e70', '#0a0a10'); cracks(x, 256, 415, 210, ORG, { sq: 0.28 }); for (const u of [150, 362]) K(x, u, 60, u, 280, 13, ORG); T(x, 'weight', { s: 270, cx: 256, cy: 250 }); F(x, 256, 395, 84, GOLD); }),
  };

  // ---------- 法杖 ----------
  const staff = {
    'w-fire': on('fire', (x) => { fireball(x, 310, 205, 120, { dir: 40, tail: 420, seed: 1 }); }),
    'w-pillar': on('fire', (x) => { ground(x, 400, '#6a3a24', '#100503'); sigil(x, 256, 425, 200, ORG, { sq: 0.28 }); flame(x, 256, 455, 250, 460, { seed: 2 }); flame(x, 220, 450, 170, 320, { seed: 0 }); flame(x, 300, 450, 170, 340, { seed: 1 }); }),
    'w-fwall': on('fire', (x) => { for (const [u, h, s] of [[70, 280, 0], [442, 280, 1], [150, 350, 2], [362, 350, 0], [256, 390, 1]]) flame(x, u, 440, 190, h, { seed: s }); ground(x, 415, '#6a3a24', '#100503'); }),
    'w-snake': on('fire', (x) => { for (let i = 0; i < 26; i++) { const t = i / 25, u = 70 + t * 330, v = 400 - t * 200 + Math.sin(t * 9) * 78, r = 34 + t * 26; flame(x, u, v + r * 0.7, r * 2.1, r * 2.9, { seed: i % 3 }); } fireball(x, 412, 172, 66, { seed: 1 }); for (const u of [396, 436]) F(x, u, 160, 20, '#ffffff'); }),
    'w-rain': on('fire', (x) => { ground(x, 420, '#6a3a24', '#100503'); for (const [u, v, r] of [[120, 160, 34], [240, 110, 40], [390, 130, 38], [190, 280, 44], [330, 270, 50], [430, 340, 36], [90, 370, 34]]) fireball(x, u, v, r, { dir: -112, tail: r * 4, seed: u % 2 }); }),
    'w-judge': on('fire', (x) => { sigil(x, 256, 380, 235, ORG, { sq: 0.36, w: 8 }); for (const [u, v, h, s] of [[90, 380, 210, 0], [422, 380, 210, 1], [165, 330, 260, 2], [347, 330, 260, 0], [256, 460, 420, 2]]) flame(x, u, v, h * 0.62, h, { seed: s }); F(x, 256, 300, 90, GOLD); }),
    'w-wind': on('gale', (x) => { for (const [r, w] of [[300, 50], [230, 42], [165, 34], [105, 26]]) Sl(x, 90, 256, r, -44, 44, w, TEA); for (const y of [150, 256, 362]) K(x, 60, y, 460, y, 8, '#d8fff8'); }),
    'w-blink': on('gale', (x) => { rush(x, 12, TEA, 5, 180, 290); Sl(x, 256, 400, 200, 185, 355, 26, TEA, 0.24); man(x, 'dash', { cx: 285, cy: 245, s: 320, col: '#c8fff4' }); }),
    'w-cloud': on('gale', (x) => { twister(x, 256, 455, 120, 36, 190, TEA); cloud(x, 256, 110, 450, 190, { hi: '#f0fffc', lo: '#3a6a70', seed: 3 }); }),
    'w-bolt': on('storm', (x) => { glowAt(x, 256, 256, 260, '#4a90ff', 0.6); K(x, 35, 460, 480, 42, 44, '#5aa8ff'); for (const o of [-30, 30]) bolt(x, [40 + o, 445 + o], [450 + o, 65 + o], 8, '#80c0ff', { fork: 4 }); F(x, 440, 82, 90, '#c0e4ff'); }),
    'w-strike': on('storm', (x) => { ground(x, 415, '#46527a', '#070915'); bolt(x, [285, 90], [246, 430], 24, '#80b8ff', { fork: 4 }); cloud(x, 256, 95, 440, 220, { hi: '#c8d4ec', lo: '#1c2440', seed: 4 }); F(x, 246, 425, 105, '#d8f0ff'); }),
    'w-storm': on('storm', (x) => { ground(x, 420, '#46527a', '#070915'); for (const [u, v, w] of [[110, 95, 12], [205, 185, 15], [320, 270, 18], [420, 410, 12]]) bolt(x, [u, 130], [v, 440], w, '#80b8ff', { fork: 3 }); cloud(x, 140, 120, 330, 230, { hi: '#9aa8c8', lo: '#141a30', seed: 5 }); cloud(x, 380, 115, 340, 230, { hi: '#a8b4d0', lo: '#141a30', seed: 6 }); cloud(x, 256, 90, 420, 220, { hi: '#c0cce4', lo: '#1a2038', seed: 7 }); }),
    'w-water': on('sea', (x) => { Sl(x, 40, 256, 400, -38, 38, 60, BLU); Sl(x, 40, 256, 340, -30, 30, 20, '#d0f4ff'); splash(x, 330, 256, 14, 60, 170, 26, 100, 260); }),
    'w-lance': on('sea', (x) => { for (const [v, l] of [[140, 400], [256, 460], [372, 400]]) { K(x, 30, v, 40 + l, v, 24, BLU); K(x, 260, v, 45 + l, v, 34, '#c8f0ff'); splash(x, 90, v, 5, 20, 80, 15, 130, 230); } }),
    'w-ice': on('frost', (x) => { ground(x, 390, '#a8d8f0', '#0c2434'); T(x, 'ice', { s: 400, cx: 256, cy: 255, halo: '#5ab8f0' }); Z(x, 26, '#e8faff'); }),
    'w-veil': on('sea', (x) => { for (const y of [130, 236, 342]) Sl(x, 256, y, 195, 188, 352, 36, BLU, 0.3); man(x, 'stand', { s: 330, col: '#c8ecff' }); for (const y of [160, 266, 372]) Sl(x, 256, y, 195, 172, 10, 44, BLU, 0.3); splash(x, 256, 256, 10, 170, 225, 17, 0, 360); }),
    'w-flood': on('sea', (x) => { for (const [cx, cy, r, w] of [[190, 330, 250, 120], [250, 380, 200, 90]]) Sl(x, cx, cy, r, 160, 330, w, BLU, 0.9); Sl(x, 300, 260, 130, 190, 400, 62, '#c8f0ff'); cloud(x, 330, 160, 280, 150, { hi: '#ffffff', lo: '#5aa8d8', seed: 8 }); for (const [y, u] of [[395, 0], [440, 30], [480, 60]]) Sl(x, 256 + u, y, 300, 190, 350, 34, BLU, 0.16); splash(x, 340, 190, 14, 60, 170, 22, 200, 380); }),
    'w-jail': on('sea', (x) => { T(x, 'orb', { s: 390, cx: 256, cy: 256, bright: 0.95 }); man(x, 'float', { cx: 256, cy: 262, s: 235, col: '#ff3a2a', foe: true }); ringOf(x, 256, 256, 198, 22, BLU); Sl(x, 256, 256, 165, 195, 265, 20, '#e0f6ff'); splash(x, 256, 256, 9, 205, 235, 15, 0, 360); }),
    'w-wall': on('stone', (x) => { T(x, 'slab', { s: 410, cx: 256, cy: 255 }); ground(x, 420, '#8a6a42', '#120c06'); }),
    'w-spikes': on('stone', (x) => { T(x, 'spikes', { s: 430, cx: 256, cy: 262 }); for (const [u, v, q] of [[90, 190, 50], [425, 200, 54], [175, 110, 40], [350, 105, 42]]) T(x, 'stone', { s: q, cx: u, cy: v, rot: u, bright: 1.35 }); ground(x, 432, '#8a6a42', '#120c06'); F(x, 256, 418, 60, EAR); }),
    'w-bog': on('stone', (x) => { ground(x, 210, '#7a5a34', '#140c05', 3); for (const [u, v, r] of [[170, 330, 120], [350, 380, 130], [330, 280, 80]]) ringOf(x, u, v, r, 16, '#c89858', 0.3); T(x, 'boot', { s: 260, cx: 250, cy: 230 }); ground(x, 325, '#7a5a34', '#140c05', 5); for (const [u, v, r] of [[120, 420, 22], [390, 440, 28], [300, 400, 16]]) { ringOf(x, u, v, r, 5, EAR, 0.7); } }),
    'w-crust': on('stone', (x) => { ringOf(x, 256, 430, 190, 24, EAR, 0.2); man(x, 'horse', { cx: 256, cy: 262, s: 340, col: '#ffcf80' }); for (const [u, v, q, r] of [[196, 200, 70, 60], [312, 206, 60, 130], [256, 262, 78, 20], [330, 318, 70, 200], [168, 330, 66, 90], [342, 402, 58, 280], [170, 410, 54, 10], [96, 220, 58, 40], [416, 200, 62, 150], [420, 340, 50, 70], [90, 350, 48, 250]]) T(x, 'stone', { s: q, cx: u, cy: v, rot: r, bright: 1.4 }); }),
    'w-grove': on('stone', (x) => { T(x, 'tower', { s: 420, cx: 256, cy: 250 }); man(x, 'crouch', { cx: 256, cy: 385, s: 130, col: FOE, foe: true }); ground(x, 432, '#8a6a42', '#120c06'); }),
    'w-quake': on('stone', (x) => { ground(x, 270, '#8a6a42', '#120c06'); cracks(x, 256, 395, 260, ORG, { sq: 0.42, n: 11, w: 15 }); chunks(x, 9, 256, 340, 120, 230, { s: 120 }); T(x, 'stone', { s: 210, cx: 256, cy: 190 }); F(x, 256, 380, 90, GOLD); }),
    'w-prime': pas((x) => { T(x, 'book', { s: 350, cx: 256, cy: 340 }); sigil(x, 256, 175, 125, VIO, { sq: 0.9 }); }),
    'w-resume': pas((x) => { T(x, 'book', { s: 320, cx: 256, cy: 285 }); Sl(x, 256, 262, 215, 120, 330, 30, GOLD); K(x, 440, 90, 462, 220, 18, GOLD); }),
    'i-cast': pas((x) => { T(x, 'book', { s: 400, cx: 256, cy: 300 }); for (const [k, u, v] of [[0, 150, 130], [3, 256, 90], [5, 362, 130]]) rune(x, k, u, v, 36, GOLD, 8); }),
    't-water': pas((x) => { drop(x, 256, 270, 190, { hi: '#c8f4ff', mid: '#2a8ce0', lo: '#06264e' }); }),
  };

  // ---------- 魔導具 ----------
  const relic = {
    'r-volley': on('star', (x) => { for (const [u, v, r] of [[430, 120, 26], [370, 215, 24], [410, 310, 22], [300, 130, 20], [320, 390, 20]]) { K(x, 170, 300, u, v, 9, VIO); orb(x, u, v, r, '#a060ff'); } T(x, 'relic', { s: 250, cx: 160, cy: 310 }); }),
    'r-prism': on('star', (x) => { beam(x, 15, 330, 235, 270, 13, '#ffffff'); T(x, 'prism', { s: 290, cx: 256, cy: 262 }); for (const [v, c] of [[130, '#ff6a7a'], [205, '#ffd060'], [285, '#70f0b0'], [365, '#8a90ff']]) beam(x, 292, 262, 500, v, 10, c); }),
    'r-repel': on('star', (x) => { rays(x, 256, 256, 14, 110, 245, 17, VIO); for (const r of [205, 150]) ringOf(x, 256, 256, r, 26, VIO); T(x, 'relic', { s: 220 }); }),
    'r-post': on('star', (x) => { ground(x, 415, '#4a4080', '#080618'); beam(x, 300, 200, 490, 110, 9, VIO); ringOf(x, 256, 430, 170, 24, VIO, 0.24); T(x, 'relic', { s: 350, cx: 246, cy: 225 }); F(x, 300, 200, 50, '#e0c8ff'); }),
    'r-press': on('star', (x) => { ringOf(x, 256, 410, 225, 34, VIO, 0.28); ringOf(x, 256, 410, 140, 22, VIO, 0.28); for (const [u, v] of [[110, 340], [185, 380], [327, 380], [402, 340]]) K(x, u, 60, u, v, 15, VIO); T(x, 'weight', { s: 250, cx: 256, cy: 270 }); }),
    'r-rock': on('star', (x) => { rush(x, 24, EAR, 4, 170, 320); T(x, 'stone', { s: 280, cx: 300, cy: 215, bright: 1.35 }); chunks(x, 5, 180, 330, 30, 130, { s: 48, a0: 90, a1: 270 }); }),
    'r-well': on('star', (x) => { for (let i = 0; i < 6; i++) Sl(x, 256, 256, 225 - i * 14, i * 60, i * 60 + 70, 24, VIO); orb(x, 256, 256, 95, '#7030e0'); const g = x.createRadialGradient(256, 256, 20, 256, 256, 92); g.addColorStop(0, '#000'); g.addColorStop(0.8, '#0a0218'); g.addColorStop(1, 'transparent'); x.fillStyle = g; x.fillRect(150, 150, 212, 212); }),
    'r-light': on('star', (x) => { Sl(x, 256, 420, 180, 190, 350, 24, VIO, 0.25); man(x, 'float', { cx: 235, cy: 245, s: 300, col: '#d8c4ff' }); T(x, 'feather', { s: 190, cx: 385, cy: 185, rot: 30 }); }),
    'r-ring': on('star', (x) => { const l = [0, 60, 120, 180, 240, 300].map((d) => [256 + Math.cos(d * Math.PI / 180) * 185, 262 + Math.sin(d * Math.PI / 180) * 105, d]); ringOf(x, 256, 262, 200, 20, VIO, 0.57); for (const [u, v, d] of l.filter((p) => p[2] >= 180)) T(x, 'stone', { s: 84, cx: u, cy: v, rot: d, bright: 1.3 }); man(x, 'stand', { cx: 256, cy: 245, s: 290, col: '#d8c4ff' }); for (const [u, v, d] of l.filter((p) => p[2] < 180)) T(x, 'stone', { s: 112, cx: u, cy: v, rot: d, bright: 1.35 }); }),
    'r-hail': on('star', (x) => { ground(x, 420, '#4a4080', '#080618'); for (const [u, v, s] of [[120, 90, 60], [210, 60, 66], [185, 180, 74], [290, 170, 84], [300, 300, 100]]) meteor(x, u, v, s * 1.25, -58, s * 2.4); F(x, 355, 408, 95, ORG); }),
    'r-fall': on('star', (x) => { ground(x, 420, '#4a4080', '#080618'); ringOf(x, 290, 435, 170, 22, RED, 0.24); meteor(x, 275, 250, 290, -66, 430); }),
    'r-comet': on('star', (x) => { ground(x, 425, '#6a4060', '#0c0614'); for (const [u, v, s] of [[90, 90, 90], [410, 80, 90], [150, 260, 110], [430, 250, 100]]) meteor(x, u, v, s, -66, s * 2.6); meteor(x, 285, 265, 250, -66, 430); F(x, 330, 415, 110, ORG); }),
    'r-black': on('star', (x) => { for (let i = 0; i < 9; i++) { const a = i * 40 * Math.PI / 180; K(x, 256 + Math.cos(a) * 250, 256 + Math.sin(a) * 250, 256 + Math.cos(a + 0.5) * 120, 256 + Math.sin(a + 0.5) * 120, 13, VIO); } hole(x, 256, 256, 112); }),
    'r-flip': on('star', (x) => { ringOf(x, 256, 430, 215, 32, VIO, 0.22); for (const [u, v] of [[80, 120], [160, 60], [352, 60], [432, 120]]) K(x, u, 430, u, v, 13, VIO); man(x, 'flung', { cx: 256, cy: 190, s: 250, col: FOE, foe: true, rot: 180 }); for (const [u, v, s] of [[130, 300, 60], [395, 290, 66], [256, 370, 50]]) T(x, 'stone', { s, cx: u, cy: v, bright: 1.35 }); }),
    'r-ray': on('rune', (x) => { beam(x, 120, 380, 505, 60, 34, '#ffd060'); T(x, 'relic', { s: 240, cx: 140, cy: 365 }); F(x, 190, 322, 90, '#fff0c0'); }),
    'r-aegis': on('rune', (x) => { sigil(x, 256, 256, 205, GOLD, { w: 9 }); T(x, 'shield', { s: 270, halo: '#ffc040' }); }),
    'r-seal': on('rune', (x) => { man(x, 'stand', { s: 370, col: FOE, foe: true }); sigil(x, 256, 235, 120, GOLD, { n: 3, w: 8 }); }),
    'r-pass': on('rune', (x) => { for (const [u, v] of [[405, 130], [405, 385]]) Sl(x, (u + 130) / 2, 256 + (v - 256) * 0.5, 160, v < 256 ? 200 : 160, v < 256 ? 320 : 40, 18, GOLD, 0.8); for (const [u, v, r] of [[135, 256, 105], [400, 130, 74], [400, 385, 74]]) sigil(x, u, v, r, GOLD, { n: 3, w: 7 }); }),
    'r-hex': on('rune', (x) => { flame(x, 256, 460, 420, 430, { pal: 'gold', seed: 2 }); T(x, 'skull', { s: 250, cx: 256, cy: 270 }); sigil(x, 256, 262, 200, RED, { n: 3, w: 7 }); }),
    'r-charm': on('rune', (x) => { glowAt(x, 256, 256, 240, '#ffc040', 0.6); T(x, 'charm', { s: 420, rot: 10 }); for (const [k, v] of [[1, 145], [4, 250], [7, 355]]) rune(x, k, 256 + (250 - v) * 0.17, v, 36, '#c01410', 13, 10, '#e03020'); }),
    'r-burst': on('rune', (x) => { rays(x, 256, 256, 18, 60, 250, 18, ORG); fireball(x, 256, 256, 135, { pal: 'gold', seed: 1 }); sigil(x, 256, 256, 200, GOLD, { n: 3, w: 9 }); F(x, 256, 256, 110, '#fff6d8'); }),
    'r-seven': on('rune', (x) => { sigil(x, 256, 405, 225, GOLD, { sq: 0.3, w: 7 }); for (const [u, v, c, w] of [[70, 390, '#ff6a6a', 17], [442, 390, '#8a80ff', 17], [130, 350, '#ff9a40', 15], [382, 350, '#50a0ff', 15], [195, 440, '#ffe060', 22], [317, 440, '#50e0a0', 22], [256, 400, '#ffffff', 18]]) beam(x, u, 30, u, v, w, c); }),
    'r-tie': on('rune', (x) => { for (const [u, f] of [[115, false], [397, true]]) man(x, 'stand', { cx: u, cy: 262, s: 290, col: FOE, foe: true, flip: f }); T(x, 'chain', { s: 235, cx: 256, cy: 240, rot: 43, halo: '#ffc040' }); for (const u of [115, 397]) sigil(x, u, 230, 58, GOLD, { n: 3, w: 5, runes: 5 }); }),
    'r-dome': on('rune', (x) => { ground(x, 390, '#7a6030', '#120c04'); const g = x.createRadialGradient(256, 400, 60, 256, 400, 215); g.addColorStop(0, 'rgba(255,200,80,.05)'); g.addColorStop(0.8, 'rgba(255,200,80,.28)'); g.addColorStop(1, 'rgba(255,240,190,.75)'); x.fillStyle = g; x.beginPath(); x.arc(256, 400, 210, Math.PI, 0); x.fill(); Sl(x, 256, 400, 216, 180, 360, 20, GOLD); ringOf(x, 256, 402, 212, 20, GOLD, 0.2); for (const u of [205, 305]) man(x, 'stand', { cx: u, cy: 335, s: 140, col: '#fff0c0' }); for (const [u, v] of [[90, 90], [256, 40], [420, 90]]) { T(x, 'stone', { s: 70, cx: u, cy: v, rot: u, bright: 1.3 }); } F(x, 256, 186, 56, '#fff0c0'); }),
    'r-pour': pas((x) => { for (const [u, l] of [[110, 0], [256, 0], [402, 0]]) T(x, 'gem', { s: 140, cx: u, cy: 370 }); for (const u of [110, 256, 402]) K(x, 256, 70, u, 320, 15, VIO); orb(x, 256, 90, 36, '#a060ff'); }),
    'i-gem': pas((x) => { Sl(x, 256, 256, 215, -60, 210, 26, VIO); T(x, 'gem', { s: 300, cx: 256, cy: 262, halo: '#8040ff' }); }),
    'i-drop': pas((x) => { ground(x, 400, '#5a5e70', '#0a0a10'); for (const u of [150, 362]) K(x, u, 40, u, 290, 13, VIO); man(x, { t: 160, hd: 0, a: [[120, 140], [-120, -140]], l: [[170, 140], [-160, -140]] }, { cx: 256, cy: 225, s: 270, col: FOE, foe: true }); F(x, 256, 405, 80, ORG); }),
    'i-pit': pas((x) => { ground(x, 260, '#6a6070', '#0a0810'); ringOf(x, 256, 380, 205, 34, ORG, 0.36); x.save(); x.fillStyle = '#060308'; x.beginPath(); x.ellipse(256, 382, 160, 56, 0, 0, 7); x.fill(); x.restore(); meteor(x, 285, 245, 170, -64, 300); }),
    'i-hop': pas((x) => { Sl(x, 256, 330, 170, 205, 335, 26, GOLD); sigil(x, 115, 330, 80, GOLD, { n: 3, w: 6, runes: 5 }); sigil(x, 397, 330, 80, GOLD, { n: 3, w: 6, runes: 5 }); F(x, 256, 165, 50, GOLD); }),
    'i-bank': pas((x) => { T(x, 'shield', { s: 360 }); T(x, 'gem', { s: 190, cx: 256, cy: 262, halo: '#8040ff' }); }),
    't-grav': pas((x) => { hole(x, 256, 256, 100); }),
    't-star': pas((x) => { T(x, 'planet', { s: 420 }); Z(x, 18, '#e0d0ff'); }),
    't-rune': pas((x) => { T(x, 'tablet', { s: 390 }); for (const [k, u, v] of [[0, 215, 180], [4, 300, 180], [6, 258, 290]]) rune(x, k, u, v, 40, GOLD, 9); }),
    't-ward': pas((x) => { T(x, 'shield', { s: 350 }); sigil(x, 256, 256, 200, GOLD, { w: 7 }); }),
  };

  // ---------- 了白 ----------
  const HOT = '#ff7a8a';
  const ryohaku = {
    rift: (x) => {      // 次元斬：以自己為中心，滿場又細又直的銀白刀痕，空間跟著碎開
      backdrop(x, ['#4a5880', '#141a30', '#03040a']);
      for (let i = 0; i < 15; i++) {      // 碎開的空間
        const a = i / 15 * Math.PI * 2 + rnd() * 0.3, r = 120 + rnd() * 95, u = 256 + Math.cos(a) * r, v = 256 + Math.sin(a) * r, q = 30 + rnd() * 42;
        x.save();
        x.beginPath();
        for (let k = 0; k < 3 + i % 2; k++) { const b = a + k * Math.PI * 2 / (3 + i % 2) + rnd() * 0.7; x.lineTo(u + Math.cos(b) * q, v + Math.sin(b) * q); }
        x.closePath();
        const g = x.createLinearGradient(u - q, v - q, u + q, v + q);
        g.addColorStop(0, 'rgba(215,228,255,.62)'); g.addColorStop(0.5, 'rgba(90,110,170,.22)'); g.addColorStop(1, 'rgba(170,190,240,.45)');
        x.fillStyle = g;
        x.fill();
        x.lineWidth = 2;
        x.strokeStyle = 'rgba(235,242,255,.7)';
        x.stroke();
        x.restore();
      }
      for (let i = 0; i < 16; i++) {
        const a = i * 0.72 + rnd() * 0.4, o = (rnd() - 0.5) * 230, l = 190 + rnd() * 70, u = 256 - Math.sin(a) * o, v = 256 + Math.cos(a) * o;
        K(x, u - Math.cos(a) * l, v - Math.sin(a) * l, u + Math.cos(a) * l, v + Math.sin(a) * l, i % 4 ? 5 : 9, '#b8ccf4');
      }
      W(x, 'dao', 256, 256, 46, 330, { halo: '#c8d8ff' });
      F(x, 262, 250, 78, '#e4ecff');
    },
    'y-echo': on('fate', (x) => { Sl(x, 170, 220, 260, -40, 60, 48, SIL); Sl(x, 200, 330, 230, 30, -70, 34, HOT); W(x, 'dao', 215, 235, 38, 360); T(x, 'boot', { s: 200, cx: 370, cy: 360, rot: -34 }); }),
    'y-knife': on('fate', (x) => { rush(x, 30, HOT, 4, 170, 330); W(x, D, 285, 225, 30, 380); F(x, 445, 135, 50, '#ffd8dc'); }),
    'y-slip': on('fate', (x) => { K(x, 495, 200, 60, 215, 20, RED); ghost(x, 'stand', { cx: 330, cy: 262, s: 300, col: '#a03048', a: 0.35 }); man(x, { t: 8, hd: 0, a: [[92, 10], [-30, 40]], l: [[40, 0], [-30, -30]] }, { cx: 190, cy: 285, s: 310, col: '#ffd0d6' }); F(x, 280, 210, 60, GOLD); }),
    'y-sweep': on('fate', (x) => { ground(x, 405, '#6a3a44', '#0e0508'); Sl(x, 262, 395, 220, 190, 350, 38, HOT, 0.24); man(x, { t: 34, hd: -14, a: [[-50, -40], [40, 90]], l: [[82, 86], [70, -66]] }, { cx: 256, cy: 300, s: 350, col: '#ffd0d6' }); Sl(x, 262, 395, 220, 20, 150, 32, HOT, 0.24); }),
    'y-cut': on('fate', (x) => { for (const [u, c, w] of [[130, '#a83a50', 11], [256, HOT, 17], [382, '#a83a50', 11]]) { K(x, u - 80, 440, u + 80, 72, w, c); } W(x, 'dao', 330, 340, -40, 270); F(x, 256, 256, 60, '#ffe0e4'); }),
    'y-omen': on('fate', (x) => { x.save(); x.beginPath(); x.ellipse(256, 165, 205, 118, 0, 0, 7); x.clip(); T(x, 'eye', { s: 420, cx: 256, cy: 165 }); x.restore(); K(x, 495, 395, 70, 330, 14, RED); const J = man(x, 'weave', { cx: 205, cy: 385, s: 190, col: '#ffd0d6' }); H(x, 'dao', J.hand[0], 20, 200); }),
    'y-debt': on('fate', (x) => { cutMark(x, 60, 420, 455, 70, 17, HOT); T(x, 'hourglass', { s: 310, cx: 256, cy: 256 }); F(x, 256, 250, 50, RED); }),
    'y-sever': on('fate', (x) => { for (const [a, b] of [[[20, 256], [226, 256]], [[286, 256], [492, 256]]]) line(x, [a, b], 13, RED, '#ffd0d0', 14); T(x, 'chain', { s: 200, cx: 100, cy: 262, rot: 43 }); T(x, 'chain', { s: 200, cx: 412, cy: 262, rot: 43 }); K(x, 330, 20, 180, 495, 22, SIL); W(x, 'dao', 296, 130, 252, 260); F(x, 256, 256, 105, '#ffe8ec'); }),
    'y-stone': on('stone', (x) => { rush(x, 14, EAR, 3, 270, 240); T(x, 'boot', { s: 260, cx: 150, cy: 340, rot: -34 }); T(x, 'stone', { s: 200, cx: 355, cy: 195, bright: 1.35 }); hit(x, 262, 268, 84, GOLD); chunks(x, 4, 300, 330, 40, 130, { s: 40, a0: 0, a1: 140 }); }),
    'y-dart': on('stone', (x) => { ground(x, 400, '#8a6a42', '#120c06'); W(x, D, 355, 305, -58, 280); rune(x, 1, 380, 120, 46, EAR, 9); K(x, 60, 330, 330, 345, 14, EAR); man(x, 'dash', { cx: 160, cy: 270, s: 240, col: '#ffe4b8' }); }),
    'y-mire': on('stone', (x) => { ground(x, 190, '#7a5a34', '#140c05', 3); sigil(x, 256, 350, 215, EAR, { sq: 0.42, n: 4, w: 8 }); rune(x, 6, 256, 345, 60, GOLD, 11); T(x, 'hand', { s: 170, cx: 256, cy: 150, rot: 180 }); }),
    'y-set': on('stone', (x) => { ground(x, 380, '#8a6a42', '#120c06'); man(x, 'crouch', { cx: 256, cy: 240, s: 230, col: FOE, foe: true }); for (const [u, r] of [[130, 30], [382, -30]]) T(x, 'spikes', { s: 290, cx: u, cy: 330, rot: r }); F(x, 256, 300, 74, EAR); }),
    'y-sink': on('stone', (x) => { ground(x, 130, '#7a5a34', '#140c05', 3); const g = x.createRadialGradient(256, 330, 20, 256, 330, 190); g.addColorStop(0, '#000'); g.addColorStop(0.75, '#0a0502'); g.addColorStop(1, 'transparent'); x.save(); x.translate(0, 165); x.scale(1, 0.5); x.fillStyle = g; x.fillRect(0, 0, 512, 700); x.restore(); T(x, 'slab', { s: 270, cx: 95, cy: 270, rot: 38 }); x.save(); x.translate(512, 0); x.scale(-1, 1); T(x, 'slab', { s: 270, cx: 95, cy: 270, rot: 38 }); x.restore(); sigil(x, 256, 415, 170, EAR, { sq: 0.3, n: 4, w: 7 }); rune(x, 6, 256, 200, 58, GOLD, 12); F(x, 256, 320, 74, ORG); }),
  };

  // ---------- 各武器共用的被動與動作 ----------
  const share = {
    'breath': pas((x) => { const J = man(x, { t: -2, hd: 0, a: [[14, 70], [-6, 60]], l: [[10, 0], [-12, -10]] }, { cx: 175, cy: 420, k: 560, col: '#c8e8ff' }); for (const [y, l, w] of [[120, 180, 20], [160, 230, 26], [205, 170, 20]]) Sl(x, 250, y + 150, l, 268, 330, w, SKY, 0.9); cloud(x, 385, 165, 220, 150, { hi: '#f0faff', lo: '#6a90b0', seed: 2, a: 0.85 }); }),
    'foot': pas((x) => { for (const y of [330, 370, 410]) K(x, 250 - (y - 330), y, 30, y, 10, SKY); T(x, 'boot', { s: 330, cx: 290, cy: 250, rot: -8 }); }),
    'atk': pas((x) => { Sl(x, 190, 300, 235, -85, 20, 60, ORG); fists(x, 262, 275, 280, 22); }),
    'g-rush': pas((x) => { rush(x, 0, ORG, 4, 170, 320); const J = man(x, 'run', { cx: 225, cy: 265, s: 300, col: '#ffd8a0' }); Sl(x, 250, 262, 205, -60, 50, 36, ORG); }),
    'g-chain': pas((x) => { for (const [u, a] of [[150, 0.55], [350, 1]]) { ringOf(x, u, 256, 122, 20, SKY); man(x, { t: 118, hd: 40, a: [[60, 110], [40, 90]], l: [[150, 40], [170, 70]] }, { cx: u, cy: 256, s: 150, col: '#a8dcff', a }); } }),
    'g-tech': pas((x) => { ground(x, 395, '#5a5e70', '#0a0a10'); Sl(x, 256, 270, 200, 130, 330, 34, SKY); man(x, { t: 30, hd: 0, a: [[28, 14], [60, 40]], l: [[110, -10], [60, -80]] }, { cx: 256, cy: 290, s: 260, col: '#a8dcff' }); F(x, 300, 395, 54, GOLD); }),
    'g-rising': pas((x) => { ground(x, 400, '#5a5e70', '#0a0a10'); for (const a of [195, 15]) Sl(x, 256, 385, 215, a, a + 165, 34, ORG, 0.26); K(x, 256, 380, 256, 60, 14, GOLD); man(x, 'crouch', { cx: 256, cy: 265, s: 270, col: '#ffd8a0' }); }),
    's-guard': pas((x) => { T(x, 'shield', { s: 330, cx: 240, cy: 262 }); W(x, 'sword', 290, 256, 60, 430); }),
    's-half': pas((x) => { W(x, 'greatsword', 256, 256, 46, 470); T(x, 'hand', { s: 190, cx: 300, cy: 262, rot: 40 }); }),
    'i-crit': pas((x) => { T(x, 'target', { s: 330, cx: 270, cy: 262 }); W(x, 'arrow', 190, 310, 32, 330); hit(x, 285, 252, 74, GOLD); }),
    'i-vs': pas((x) => { T(x, 'claw', { s: 260, cx: 300, cy: 190 }); W(x, 'sword', 215, 300, 46, 380); F(x, 285, 235, 66, RED); }),
    'i-rage': pas((x) => { flame(x, 256, 475, 400, 450, { pal: 'red', seed: 1 }); fists(x, 256, 285, 250, 0); }),
    'i-far': pas((x) => { path(x, [[70, 420], [360, 180]], 9, SKY); K(x, 60, 430, 400, 145, 13, SKY); T(x, 'target', { s: 170, cx: 385, cy: 160 }); T(x, 'boot', { s: 150, cx: 115, cy: 385 }); }),
    'i-near': pas((x) => { man(x, 'punch', { cx: 175, cy: 270, s: 270, col: '#ffd8a0' }); man(x, 'guard', { cx: 365, cy: 270, s: 270, col: FOE, foe: true, flip: true }); F(x, 292, 215, 66, ORG); }),
    'i-still': pas((x) => { for (const r of [205, 140]) ringOf(x, 256, 405, r, 20, SKY, 0.24); man(x, 'sit', { cx: 256, cy: 262, s: 310, col: '#c8e8ff' }); }),
    'i-dodge': pas((x) => { K(x, 495, 90, 60, 400, 20, RED); ghost(x, 'stand', { cx: 300, cy: 262, s: 290, col: '#7090b0', a: 0.4 }); man(x, { t: -30, hd: 14, a: [[60, 90], [-60, -20]], l: [[44, 10], [-20, -40]] }, { cx: 180, cy: 275, s: 300, col: '#a8dcff' }); }),
    'i-cd': pas((x) => { Sl(x, 256, 256, 218, -70, 200, 28, SKY); K(x, 178, 60, 330, 36, 16, SKY); T(x, 'hourglass', { s: 290 }); }),
    'i-time': pas((x) => { T(x, 'hourglass', { s: 390, halo: '#c88a30' }); }),
    'i-mp': pas((x) => { orb(x, 256, 285, 70, '#4090ff'); T(x, 'gem', { s: 1, cx: -9, cy: -9 }); drop(x, 256, 270, 170, { hi: '#c8d8ff', mid: '#3a5cf0', lo: '#0a1258' }); Z(x, 16, '#a8c0ff'); }),
    'i-core': pas((x) => { rays(x, 256, 256, 12, 150, 235, 12, RED); T(x, 'core', { s: 330, halo: '#e0263a' }); }),
    'i-cut': pas((x) => { T(x, 'cuirass', { s: 390 }); }),
    'i-stun': pas((x) => { T(x, 'helm', { s: 280, cx: 256, cy: 310 }); ringOf(x, 256, 135, 165, 16, GOLD, 0.3); for (const [u, v] of [[110, 140], [225, 175], [330, 165], [402, 120]]) F(x, u, v, 42, GOLD); }),
    'i-skull': pas((x) => { T(x, 'skull', { s: 380 }); }),
    'i-bleed': pas((x) => { cutMark(x, 80, 180, 440, 90, 18, RED); drop(x, 256, 310, 130); drop(x, 130, 290, 54); drop(x, 390, 260, 62); }),
    'i-burn': pas((x) => { flame(x, 256, 470, 340, 430, { seed: 1 }); }),
    'i-hp': pas((x) => { T(x, 'vial', { s: 370, halo: '#c01828' }); }),
    'i-lift': pas((x) => { K(x, 256, 470, 256, 270, 24, SKY); Sl(x, 256, 440, 150, 190, 350, 22, SKY, 0.3); man(x, 'leap', { cx: 256, cy: 200, s: 290, col: '#a8dcff' }); }),
    'i-back': pas((x) => { man(x, 'stand', { cx: 330, cy: 262, s: 340, col: FOE, foe: true }); W(x, 'dagger', 185, 235, 0, 270); F(x, 315, 235, 66, RED); }),
    'p-reach': pas((x) => { K(x, 20, 420, 490, 90, 14, SKY); W(x, 'spear', 256, 256, 35, 500); }),
    't-spin': pas((x) => { for (const [r, a] of [[215, 0], [215, 120], [215, 240]]) Sl(x, 256, 256, r, a, a + 95, 46, ORG); for (const [u, v] of [[256, 150], [165, 320], [347, 320]]) man(x, 'stand', { cx: u, cy: v, s: 110, col: FOE, foe: true }); }),
    't-dash': pas((x) => { rush(x, 0, SKY, 5, 190, 262); man(x, 'dash', { cx: 285, cy: 262, s: 320, col: '#a8dcff' }); }),
    't-thrust': pas((x) => { for (const [y, l] of [[150, 300], [362, 300]]) K(x, 40, y, 40 + l, y, 11, SKY); W(x, 'sword', 256, 256, 0, 460); F(x, 468, 256, 66, '#d8f0ff'); }),
    't-wave': pas((x) => { for (const [r, w] of [[330, 60], [250, 44], [175, 32]]) Sl(x, 90, 256, r, -40, 40, w, B.MOON ? '#9db4ff' : SKY); }),
    't-moon': pas((x) => { moon(x, 256, 256, 130); for (const a of [0, 120, 240]) Sl(x, 256, 256, 222, a, a + 80, 38, '#9db4ff'); }),
    't-wind': pas((x) => { for (const a of [0, 120, 240]) { Sl(x, 256, 256, 215, a, a + 100, 40, GRN); Sl(x, 256, 256, 130, a + 40, a + 140, 28, GRN); } }),
    't-earth': pas((x) => { T(x, 'stone', { s: 360, bright: 1.35 }); }),
    'off-none': pas((x) => { T(x, 'hand', { s: 370 }); }),
  };

  // 捕獸夾是短劍與弓都有的招式，放在一直都在的那張
  const base = {
    'b-trap': on('earth', (x) => { ground(x, 330, '#7a5e38', '#0f0a05'); T(x, 'trap', { s: 440, cx: 262, cy: 270 }); F(x, 180, 215, 40, GOLD); }),
  };
  return { '': base, share, dao, greatsword, sword, spear, dagger, bow: bowp, fist, staff, relic, ryohaku };
}
