# 探索ビルド対戦（Godot版）

2〜4人（自分とCPU）が同じ迷宮に散らばり、技と通貨を集めて奪い合い、最後に乱闘する2Dゲーム。Godot 4.8（通常版）で動く。
[JavaScript版](https://github.com/BeppuKanato/metroidvania-dungeon-generator) から移した。同じ種なら同じ地図になる。

## 遊び方
Godotで `project.godot` を開き、右上の ▶（F5）を押す。

| 操作 | キーボード | コントローラー（Switch の名前） |
|---|---|---|
| 移動 | ← → | 左スティック・十字 |
| ジャンプ（空中でもう1回） | スペース・↑ | B |
| 足場から降りる | ↓ | 下 |
| 近接 | X | X |
| 魔法 1・2 | Z・C | Y・A |
| 投擲 1・2 | A・S | L・R |
| 鎖（横を押しながらだと斜め上） | D | ZL |
| ステップ | Shift | ZR |
| 地図・中断 | M・Esc | ＋・− |

## 流れ
1. **探索**: 技の玉、通貨、宝箱を集める。倒すと、相手の技と通貨を半分奪える
2. **乱闘**: 長く残った人ほど得点が高い。最後のラウンドは2倍
3. **店**: 体力・攻撃・速さと、技の強化（★3つまで）を買う

これを3回。持ち物と開いた道は、次のラウンドに持ち越す。宝の部屋は3つのラウンドに分けて開く（まだの扉は鉄格子）。
ひびの壁は近接、封印は魔法、的の扉は投擲で開く。

## 自分で調整できるところ
Godotで `scenes/main.tscn` を開き、左の一覧で選ぶと、右の「インスペクター」に値が出る。
- `Discovery` … 宝を見つけたときの演出　`Camera` … 映す大きさ　`Darkness` … 全体の暗さ

数字を直すだけでよいファイル
- `scripts/battle/skills.gd` … 技の待ち時間と説明　`scripts/battle/shop.gd` … 店の値段と効き目
- `scripts/battle/match.gd` の先頭 … 通貨の額　`scripts/world/genes.gd` … 地図を作る40個の遺伝子

## フォルダ
- `scripts/world` … 地図。`generator.gd`（設計図）→ `finisher.gd`（歩けるように仕上げる）。`scout.gd` が、ゲームと同じ動き（`mover.gd`）で本当に行けるか調べる
- `scripts/battle` … 試合のルール。画面のことは知らない。`battle.gd`（技と当たり）、`match.gd`（ラウンド）、`cpu.gd`、`foe.gd`（番人と弱い敵）
- `scripts/view` … 見た目と演出。試合の状態を読んで描くだけで、ルールは変えない
- `scripts/ui` … 設定、店、結果、画面の文字
- `scripts/main.gd` … 全体の進行

新しい地図は1枚作るのに十数秒かかるので、遊んでいる裏で作っておく（`map_maker.gd`）。間に合わなければ `maps` の作り置きから出す。

## 検査
どれも `godot --headless --path . --script ファイル名` で動く。
- `tests/test_maps.gd` … JavaScript版と同じ地図になるか（3分ほどかかる）
- `tests/test_walk.gd` … JavaScript版と同じ動きになるか
- `tests/test_match.gd` … CPUだけの試合を通して、得点や通貨を数える
- `tests/test_play.gd` … 本物の画面で、設定から結果まで通す

比べる答えは `tests/make_maps.js` と `tests/make_walk.js` が、JavaScript版から作る。

## まだないもの
遺伝による地図の進化と採点、オンライン対戦、音楽、試し場
