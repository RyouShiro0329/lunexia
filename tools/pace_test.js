// 檢查 tools/web/pace.js：各種更新率的螢幕上，畫的次數不超過上限太多、間隔固定，同一次更新裡的其他人也都輪得到。用法：node tools/pace_test.js
const src = require('fs').readFileSync(__dirname + '/web/pace.js', 'utf8');
let bad = 0;
for (const hz of [59.94, 60, 60.05, 90, 119.88, 120, 144, 165]) for (const cap of [30, 60, 120, 0]) {
  let queue = [], other = 0;
  const w = { requestAnimationFrame(cb) { queue.push(cb); } }, at = [];
  new Function('window', src)(w);
  w.LunPace.cap(cap);
  const main = (t) => { at.push(t); w.requestAnimationFrame(main); }, side = () => { other++; w.requestAnimationFrame(side); };
  w.requestAnimationFrame(main);
  w.requestAnimationFrame(side);
  for (let i = 1; i <= hz * 20; i++) {
    const t = i * 1000 / hz + Math.sin(i * 7.3) * 0.1, now = queue;
    queue = [];
    for (const f of now) f(t);
  }
  const step = at.slice(3).map((t, i) => Math.round((t - at[i + 2]) * hz / 1000));
  const fps = at.length / 20, want = cap && cap < hz ? cap : hz;
  const ok = fps > want * 0.9 && fps < want * 1.21 && Math.max(...step) - Math.min(...step) <= 1 && Math.abs(other - at.length) <= 1;
  if (!ok) { bad++; console.log(`✗ 螢幕 ${hz}、上限 ${cap}：每秒 ${fps.toFixed(1)}，間隔 ${Math.min(...step)}～${Math.max(...step)} 次更新，另一個 ${other / 20}`); }
}
if (bad) process.exit(1);
console.log('影格率上限檢查通過');
