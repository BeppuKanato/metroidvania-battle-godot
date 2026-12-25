// JavaScript版で、でたらめに操作した軌跡を書き出す。test_walk.gd が、Godot版で同じ操作をして比べる。
// 使い方: node tests/make_walk.js ../metroidvania-dungeon-generator tests/walk_map.json tests/walk.json
const path = require('path'), fs = require('fs'); const [, , source, mapFile, out] = process.argv, target = path.resolve(out);
const map = JSON.parse(fs.readFileSync(mapFile)), root = path.resolve(source);
const G = require(path.join(root, 'gen.js')); G.setWorld(true); const { step, newPlayer } = require(path.join(root, 'walk.js'));
const bytes = l => Uint8Array.from(l.join(''), Number), w = { tile: bytes(map.tile), crawl: bytes(map.crawl), shut: bytes(map.shut) }, W = map.width;
let s = 7; const R = () => (s = s * 48271 % 2147483647) / 2147483647;
// 立てる場所、つた、細い道から始める
const cells = []; for (let c = W; c < w.tile.length - W; c++) if (w.tile[c] === 3 || w.crawl[c] && !w.shut[c] || w.tile[c] === 0 && w.tile[c + W] % 3 && R() < .1) cells.push(c);
const runs = [];
for (let i = 0; i < 400; i++) {
  const c = cells[Math.floor(R() * cells.length)], p = newPlayer(c % W + .5, (c / W | 0) + .55), keys = [], track = []; let k = { dir: 0, jump: false, down: false };
  p.ground = w.tile[c] === 0 && !w.crawl[c]; const start = [p.x, p.y, p.ground];
  for (let f = 0; f < 300; f++) {
    const was = k.jump; if (R() < .12) k = { dir: Math.floor(R() * 3) - 1, jump: R() < .5, down: R() < .2 };
    step(p, { ...k, press: k.jump && !was }, w, true); keys.push((k.dir + 1) + (k.jump ? 3 : 0) + (k.jump && !was ? 6 : 0) + (k.down ? 12 : 0)); if (f % 10 === 9) track.push([+p.x.toFixed(5), +p.y.toFixed(5)]);
  }
  runs.push({ start, keys, track });
}
fs.writeFileSync(target, JSON.stringify(runs)); console.log(`${runs.length}本の軌跡を書き出した`);
