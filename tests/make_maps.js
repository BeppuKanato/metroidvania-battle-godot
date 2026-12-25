// JavaScript版で地図を作り、Godot版と比べるための答えを書き出す。
// 使い方: node tests/make_maps.js ../metroidvania-dungeon-generator 種の数 tests/maps.json
const path = require('path'), fs = require('fs'), crypto = require('crypto'); const [, , source, count, out] = process.argv, target = path.resolve(out), root = path.resolve(source);
const G = require(path.join(root, 'gen.js')); G.setWorld(true); const { prepare } = require(path.join(root, 'walk.js'));
const md5 = list => crypto.createHash('md5').update(Array.from(list).join(',')).digest('hex'), kinds = { 11: 'crack', 12: 'target', 13: 'seal' };
const list = [];
for (let seed = 1; seed <= +count; seed++) {
  const d = G.generate(G.GENES.map(g => g[3]), seed, true); if (!d || !d.check.ok) { list.push({ seed, plan: null }); continue; }
  const plan = { rooms: d.rooms.map(r => [r.type, r.x, r.y, r.w, r.h, r.solid.length].join(' ')), paths: md5(d.edges.flatMap(e => e.path)) };
  const q = prepare(d); if (!q.ok) { list.push({ seed, plan, map: null }); continue; }
  const edges = d.edges.map(e => [kinds[e.lock] || { cut: 'shortcut', secret: 'secret' }[e.kind] || 'door', e.a.idx, e.b.idx, e.path.length, e.lock === 12 ? e.eye.x + '/' + e.eye.y : ''].join(' '));
  list.push({ seed, plan, map: { edges, tile: md5(q.w.tile), shut: md5(q.w.shut), cells: q.nav.out.size, links: [...q.nav.out.values()].reduce((a, o) => a + o.length, 0), spots: md5(d.rooms.map(r => q.spots.get(r).length)) } });
}
fs.writeFileSync(target, JSON.stringify(list, null, 1)); console.log(`${list.length}枚、うち歩ける地図 ${list.filter(l => l.map).length}`);
