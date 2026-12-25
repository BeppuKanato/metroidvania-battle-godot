# 探索ビルド対戦（Godot版）

[JavaScript版](https://github.com/BeppuKanato/metroidvania-dungeon-generator) を、Godot 4.8 に移すための試作。
今あるのは、JavaScript版で作った地図1枚を歩いて、大槌で壁を壊し、隠された宝を見つけるところまで。

## 遊び方
Godotで `project.godot` を開き、右上の ▶（F5）を押す。

| 操作 | キーボード | コントローラー（Switch の名前） |
|---|---|---|
| 移動 | ← → | 左スティック・十字 |
| ジャンプ（空中でもう1回） | スペース・↑ | B |
| 足場から降りる | ↓ | 下 |
| 大槌 | X | X |
| 鎖（横を押しながらだと斜め上） | D | ZL |
| ステップ | Shift | ZR |
| 地図 | M | ＋ |

## 自分で調整できるところ
`scenes/main.tscn` を開き、左の一覧で選ぶと、右の「インスペクター」に値が出る。
- `Discovery` … 宝を見つけたときの演出（カメラの寄り、暗さ、揺れ、止まる長さ）
- `Camera` … ふだんの大きさ、向いている側を広く映す量
- `Darkness` … 全体の暗さ

## ファイル
- `scripts/main.gd` … 1コマの流れ
- `scripts/maze.gd` … 地図のデータ
- `scripts/mover.gd` … 体の動きの計算（JavaScript版の `walk.js` と同じ式）
- `scripts/player.gd` … 技と、人の見た目
- `scripts/discovery.gd` … 「見つけた！」の演出
- `scripts/maze_view.gd`・`room_view.gd`・`passage_view.gd`・`treasure.gd` … 地図の見た目
- `scripts/effects.gd`・`lights.gd`・`follow_camera.gd`・`hud.gd`・`mini_map.gd` … 揺れ、音、光、カメラ、画面の文字
- `tools/export_map.js` … JavaScript版の地図を書き出す　`tools/make_sounds.py` … 効果音を作る

## 検査
- `godot --headless --path . --script tests/test_walk.gd` … JavaScript版と同じ動きになるか
- `godot --headless --path . --script tests/test_discovery.gd` … 壁を壊して宝を開けるまで
- `godot --headless --path . --script tests/test_buttons.gd` … ボタンの割り当てと、でたらめ操作

## まだないもの
地図の自動生成、敵、CPU、ほかの技、ラウンド、店
