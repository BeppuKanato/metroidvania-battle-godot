// JavaScript版で作った地図を1枚、Godotで読めるJSONに書き出す。
// 使い方: node tools/export_map.js ../metroidvania-dungeon-generator 種 開始部屋の番号 maps/map_1.json
const path = require('path'), fs = require('fs');
const [, , source, seed, startRoom, out] = process.argv;
const target = path.resolve(out), root = path.resolve(source);
const G = require(path.join(root, 'gen.js')); G.setWorld(true);
const { prepare } = require(path.join(root, 'walk.js'));

const d = G.generate(G.GENES.map(g => g[3]), +seed, true), q = d && d.check.ok && prepare(d);
if (!q || !q.ok) throw new Error('この種では、歩ける地図にならない');
const { tile, crawl, shut, room } = q.w, { W, H } = d;

// 部屋の中央に近い、立てる場所
const middle = r => {
  const cx = r.x + r.w / 2, cy = r.y + r.h;
  const [cell] = q.spots.get(r).filter(c => tile[c] !== 3).sort((a, b) => Math.hypot(a % W - cx, (a / W | 0) - cy) - Math.hypot(b % W - cx, (b / W | 0) - cy));
  return [cell % W, cell / W | 0];
};
const lines = (list, text = String) => Array.from({ length: H }, (_, y) => Array.from(list.slice(y * W, y * W + W), text).join(''));
const kindOf = e => e.lock === 11 ? 'crack' : e.lock ? 'sealed' : e.path.some(c => crawl[c]) ? 'crawl' : e.path.some(c => shut[c]) ? 'shortcut' : 'door';

const map = {
  seed: +seed, width: W, height: H,
  start: middle(d.rooms[+startRoom]),
  rooms: d.rooms.map(r => ({ type: r.type, x: r.x, y: r.y, w: r.w, h: r.h })),
  // passages: 部屋どうしをつなぐもの。cells は通り道のマス
  passages: d.edges.map(e => ({ kind: kindOf(e), a: e.a.idx, b: e.b.idx, side: !!(e.door && e.door.side), cells: e.path.map(c => [c % W, c / W | 0]) })),
  treasures: [...d.edges.filter(e => e.lock === 11).map(e => e.b), ...d.secrets].filter(r => q.spots.get(r).length).map(r => ({ room: r.idx, cell: middle(r), secret: r.type === '秘境' })),
  // 0=空き 1=岩 2=下から抜けられる足場 3=つた
  tile: lines(tile), crawl: lines(crawl), shut: lines(shut),
  // 各マスの部屋の番号（部屋でなければ -1）。行ごとにカンマ区切り
  room: Array.from({ length: H }, (_, y) => Array.from(room.slice(y * W, y * W + W)).join(',')),
};
fs.writeFileSync(target, JSON.stringify(map, null, 1));
console.log(`${out}: ${map.rooms.length}部屋、壊せる壁 ${map.passages.filter(p => p.kind === 'crack').length}、宝 ${map.treasures.length}`);
