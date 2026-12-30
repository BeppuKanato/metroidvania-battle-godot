# 探索ビルド対戦（Godot版）

2〜4人（自分とCPU）が同じ迷宮に散らばり、技と通貨を集めて奪い合い、最後に乱闘する2Dゲーム。Godot 4.8（通常版）で動く。
[JavaScript版](https://github.com/BeppuKanato/metroidvania-dungeon-generator) から移した。同じ種なら同じ地図になる。

## ストーリー「君はどう暮らす？」（試作）
最初の画面で「新しく暮らし始める」。国が開く迷宮の大会で稼ぎ、街で好きに使う。操作は試合と同じで、近くに印が出たら武器のボタン（X）。
1回の暮らしは大会5回。大会は、確かめやすいように1ラウンド（約2分半）に縮めてある。

- **道具屋** … 武器とスキル。最初から全部並び、値段は全部同じ。お金で強さは買えず、戦い方の種類だけが増える
- **パン屋・庭師・楽隊** … お願いを聞くと、街の景色や音が変わる。お金や強さの見返りはない
- **カジノ** … ポーカー（5枚、取り替えは1回）。上乗せで相手を降ろせる。手持ちがなくなると100ずつ借りられる
- **丘の屋敷** … 500で買える

**ED** は、条件を満たすと街の中の場所として現れる（表彰台、お祭り、屋敷）。行かなければ暮らしは続く。大会が全部終わったら、家で眠って終えることもできる。文と絵は、それまでの暮らし方で変わる。EDに上下は付けない。

| 直したいもの | ファイル |
|---|---|
| 値段、賞金、大会の数、EDの条件 | `scripts/life/life.gd` の先頭 |
| ポーカーのルールと相手の強さ | `scripts/life/poker.gd` |
| EDの文 / 絵 | `scripts/life/ending.gd` / `scripts/ui/ending_screen.gd` |
| 街の形・場所 / 景色 | `scripts/life/village.gd` / `village_back.gd` |
| 住民の見た目 | `scripts/view/folk_art.gd` |

記録は `user://life.cfg`。検査は `godot --headless --fixed-fps 60 --path . --script tests/test_life.gd`。

## 見た目の試作: 街の全体
`scenes/town_trial.tscn`。手前の海から、広場・高台・王城へと奥に向かって高くなる街。店や王城は `scripts/diorama/shops.gd`、置き場所と住民・明かりは `town_trial.gd`。`TownTrial.evening` を `true` にして組むと夜になる。眺めるためのもので、まだ歩けない。

ギルドの中は `scenes/guild_room.tscn`（`scripts/diorama/guild_room.gd`）。手前の壁を外した箱庭で、これも眺めるだけ。

自分の部屋は `scenes/my_room.tscn`（`scripts/diorama/my_room.gd`）。`MyRoom.lived` で、暮らし始めた日としばらく暮らした後、`MyRoom.evening` で朝と夜が切り替わる。

キャラクリは `scenes/mirror_trial.tscn`。鏡の枠の向こうに自分の部屋と人形を置いて「映った姿」に見せる `scripts/diorama/mirror_trial.gd` と、選ぶ紙の `mirror_panel.gd`。体の色・頭の形・目は `doll.gd` の `SKINS`・`HEADS`・`EYES`。声はまだ音がない。

穴に飛び込んで着地するまでは `scenes/dive_trial.tscn`（`scripts/diorama/dive_trial.gd`、紙とボタンは `dive_card.gd`）。縦穴と着地する部屋は1枚の迷宮として組んであり、経過秒だけで全員の場所が決まる。検査は `tests/test_dive.gd`。

帰ってきて換金するまでは `scenes/return_trial.tscn`（`scripts/diorama/return_trial.gd`、文字と紙は `return_card.gd`）。宝と値段は `LOOT` の表。選ぶ所も、決まった選び方で自動で進む。検査は `tests/test_return.gd`。

夜の道具屋は `scenes/shop_trial.tscn`（`scripts/diorama/shop_trial.gd`、紙は `shop_card.gd`、品物の形と棚の並びは `shops.gd` の `WARES`・`weapon`・`charm`）。放っておくと決まった順に見て回り、矢印キーを押すと自分で動かせる。決定キーで買う。検査は `tests/test_shop.gd`。

スロットの「とどめの一撃」は `scenes/slot_finish.tscn`（`scripts/diorama/slot_finish.gd`、手前の絵は `slot_face.gd`、ランプ・稲妻・虹・花火などの光は `slot_lights.gd`、光る文字は `slot_words.gd` と `shine.gdshader`）。経過秒だけで決まり、音は `python3 tools/make_slot_sound.py 出力.wav` が同じ秒で作る。場面ではまだ音が鳴らない（動画に重ねて確かめている段階）。

スロットの「ふだん」と「扉の前」は `scenes/slot_walk.tscn`（`scripts/diorama/slot_walk.gd`、台は `slot_panel.gd`、光は `slot_door_lights.gd`）。1回まわすごとに1階おり、灯り10個で扉へ。終わりが `slot_finish.tscn` の始まりにつながる。音は `python3 tools/make_slot_walk_sound.py 出力.wav`、2つの音の部品は `tools/slot_sound_kit.py`。

## 見た目の試作: 立体の広場
`scenes/plaza_trial.tscn` を開いて F6（今のシーンだけ実行）。矢印キーか左スティックで、上下左右に歩ける。X=槌を振る、スペース=跳ぶ、Z=やられる、C=喜ぶ（動きは `scripts/diorama/doll.gd` の `MOVES` の表）。街とダンジョンを作り直す前に、質感を確かめるためのもので、ゲーム本体とはまだつながっていない。
部品は `scripts/diorama/kit.gd`、塗りは `paint.gdshader`、広場は `plaza_trial.gd`、人形は `doll.gd`（紙人形だった頃の絵は `tools/make_paper_people.py` と `paper_person.gd`）。

## 見た目の試作: 立体のダンジョン
`scenes/dungeon_trial.tscn` を開いて F6。操作はゲーム本体と同じ（矢印、スペース、X）。Tab で、自動生成の迷宮に切り替わる。
床・壁・柱・つた・ランタン・窓は、`scripts/diorama/maze_stage.gd` が部屋の形を読んで自動で並べる。カメラは遠めで固定（`dungeon_trial.gd` の `view_tall`、キャラの大きさは `doll_size`）。

## 夜市（対戦の合間の街）
最初の画面で「対戦する」を選ぶと、門の前の夜市に出る。
- **門** … 次の試合の設定へ
- **仕立て屋** … 宝石で着る物を買う
- **壁画** … 12枚のかけらに1つずつお題がある。はまったかけらの隣だけ、次のお題が見える

**宝石（探索報酬）** は、試合が終わったときに、歩いた部屋・倒した敵・開けた宝箱・見つけた宝などに応じてもらえる。途中でやめるともらえない。
試合中のコインとは別のお金にしている。同じにすると、パッシブを買わずに貯めた方が得になるため。
**夜市で手に入る物は、どれも見た目だけ**で、強さは変わらない（対戦を公平に保つため）。

| 直したいもの | ファイル（`scripts/town/`） |
|---|---|
| 着る物の値段・種類 | `wardrobe.gd`（絵は `scripts/view/costume.gd`） |
| お題 | `deeds.gd` |
| 宝石の量 | `diary.gd` の `PAY` |
| 街の形・場所 | `town.gd`（景色は `town_back.gd`） |

記録は `user://town.cfg` に残る。消すと最初から。

## 音
曲は5つで、**全部同じメロディー**（夜市・探索・残り30秒・試合・カジノ）。`scripts/view/music.gd` が場面ごとに切り替える。大きさは中断画面（Esc）で変えられる。

効果音は、聞いただけで意味が分かるように決まりを守る。足すときも、これに合わせる。
- 良いことは音が上がり、悪いことは下がる
- 同じ物にはいつも同じ楽器。宝=鐘と鉄琴、時間=木の音、イベント=角笛、危険=半音でぶつかる高い弦
- 重い武器ほど、低くて長い
- 大きな手柄ほど、曲のメロディーが長く続く（宝1個目 → 3個目 → お題 → 優勝）
- 自分に起きたことははっきり、ほかの人に起きたことは短く控えめに

作り直すとき: `python3 tools/make_music.py music`、`python3 tools/make_effects.py sounds`（mido・numpy・fluidsynth・ffmpeg と、音色集 FluidR3 GM が要る）。
音色は FluidR3 GM（© Frank Wen、MITライセンス）を使っている。

## 2つのモード
門で選ぶ。どちらの方向が面白いかを、遊び比べて決めるため。
- **A 3ラウンド対戦** … 探索→乱闘→店を3回。技15種類（下の「技」から「流れ」までの説明は、こちらのもの）
- **B お宝集め** … 店 → 探索 → 試合 を3回。迷宮でビルドを作りながら、宝を奪い合う（1試合 約10分）

## モードB: お宝集め
**得点 = 持っている宝の数 + 試合の点**（ラウンド1・2は1位2点・2位1点、最後は1位4点・2位2点・3位1点）

1. **店（20秒）**: 次の試合のルールを見て、コインでパッシブを買う。自分専用のランダムな3つ。何個でも買えて、持てるのは5つまで。店のたびに全員へ30コイン配る
2. **探索（2分）**: 武器・スキル・かけら・コイン・宝を集める。迷宮は3回とも同じで、中身はラウンドごとに置き直す
3. **試合（45〜60秒）**: 3つのルールが1回ずつ、毎回違う順で来る

| ルール | 勝ち方 |
|---|---|
| 乱闘 | 最後まで残る |
| 旗取り競走 | 迷宮に1本ずつ立つ旗へ、一番早く着く |
| 王冠の取り合い | 王冠を一番長く持つ。ダメージを受けると落とす |

- **宝は全部で12個**（探索2分のとき）。ラウンドの始めに2個、イベントのたびに1個。地図の「？」の輪の中のどこかにある
- **コイン**は敵・宝箱・中ボスから出る。**かけら**は拾った瞬間に能力が上がる
- 倒されると宝を1個、コインを半分落とす。武器・スキル・パッシブ・かけらは減らない
- 宝を3個以上持つと、居場所が全員の地図に出る

### ビルド = キャラ・武器1つ・スキル2つ・パッシブ5つまで
- **キャラ**: ルカ・ノエル・ガルド・ネロ。体力・速さ・跳躍と、スペシャルが違う
- **武器種**（始める前に選ぶ）: 剣=攻め続ける、槌=読んで1発当てる、弓=近づかせない。拾う武器は、威力・射程・手数・身軽さ・リスクだけが違う。特別な効果は付けない（見た目で読み合えるように）
- **スキル10種**: 「倒しきるのは武器、スキルはきっかけ」。待ち時間は8〜12秒
- **パッシブ15種**: 「〇〇したら△△」で武器とスキルをつなぐ。店で買う
- **スペシャル**: 切り札。宝が少ない人ほど早くたまる。最後の試合では全員が1回使える
- **イベント**: 1ラウンドに2回。6種類が1回ずつ起きる。10秒前に予告が出て、宝も一緒に現れる
- 一度に受けるダメージには上限がある（`hunt.gd` の `ONE_HIT`）

**画面の文字**は、読めないと困るもの（時間・ボタン・性能と効果・イベントで何が起きるか・上がった能力）だけ。ほかは絵と動きと音で伝える。

操作: 武器 X・スキル Z/C・スペシャル S・鎖 D・ステップ Shift（ほかはAと同じ）

### 数字を直すファイル
`scripts/battle/` の中: `arms.gd`（キャラと武器）、`skills.gd` の `HUNT`（スキル）、`perks.gd`（パッシブ）、`vendor.gd`（店の値段）、`contest.gd`（試合のルール）、`special.gd`（スペシャル）、`hunt_events.gd`（イベントの時刻）、`hunt.gd` の先頭（宝の数、点数、コインの量、持てるスキルの数）、`hunter.gd`（CPUの考え方）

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
| 特別なアイテム（乱闘で） | V | 十字キー上 |

## 技（15種類）
枠は近接1・魔法2・投擲2。道は種類で開くので、どの技でも探索では困らない。
- 近接: 大槌（溜めている間は軽い攻撃でひるまない）、連続斬り、槍（空中で下を押しながらだと真下へ）、爪（当てると回復）、居合（駆け抜けて斬る）
- 魔法: 炎、氷、カウンター、雷（凍った相手には大ダメージ）、引力の玉（敵を吸い寄せる）
- 投擲: 弓、爆弾、罠（踏むと動けない）、ブーメラン（2回当たる）、毒の瓶（床に毒が残る）

## 中ボスとかけら
迷宮には中ボスが3体いて、いつも同じ部屋にいる。ラウンドごとに復活する。隣の部屋からも足音と揺れで分かる。
- 衝撃波（両腕を上げる）は跳ぶ。突進（低く構える）はステップで抜けると、壁にぶつかって隙ができる。弾（頭上が光る）は走り続ける
- 体力が半分を切ると、赤く光って速くなる
- 倒すと、★2の技とかけら2つ、通貨の山が出る

**かけら**は拾った瞬間に強くなる（緑=体力 赤=攻撃 青=速さ）。枠は使わない。弱い敵も時々落とす。

## イベント
2ラウンド目に1回、3ラウンド目に2回起きる。20秒前に予告が出て、場所は全員に知らされる（矢印と地図の印）。
- **特別なアイテム**: 毎試合必ず1回。次の乱闘で1回だけ使える。持っている人は全員に見え、倒すと奪える
  - 天の雷（相手全員に雷）、巨大化（8秒）、身代わり（1回だけ復活）
- **番人の王**: 体力が中ボスの2倍。★3の技とかけら5つ　**ボーナス部屋**: 25秒間、通貨が出続ける
- **宝の復活**: 開けた宝箱に、また宝が入る　**賞金**: 1位を倒すと通貨60　**逆転の光**: 最下位だけが取れる強化

時刻や強さは `scripts/battle/happening.gd` の先頭にある。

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
- `scripts/battle/boss.gd` … 中ボスの体力、攻撃の速さと強さ
- `scripts/battle/match.gd` の先頭 … 通貨の額　`scripts/world/genes.gd` … 地図を作る40個の遺伝子

## フォルダ
- `scripts/world` … 地図。`generator.gd`（設計図）→ `finisher.gd`（歩けるように仕上げる）。`scout.gd` が、ゲームと同じ動き（`mover.gd`）で本当に行けるか調べる
- `scripts/battle` … 試合のルール。画面のことは知らない。`battle.gd`（技と当たり）、`match.gd`（ラウンド）、`cpu.gd`、`boss.gd`（中ボス）、`foe.gd`（弱い敵）。モードBは `hunt.gd`（Match を引き継ぎ、違うところだけ書く）、`arms.gd`、`hunter.gd`（CPUの目標選び）
- `scripts/view` … 見た目と演出。試合の状態を読んで描くだけで、ルールは変えない
- `scripts/ui` … 設定、店、結果、画面の文字
- `scripts/main.gd` … 全体の進行

新しい地図は1枚作るのに十数秒かかるので、遊んでいる裏で作っておく（`map_maker.gd`）。間に合わなければ `maps` の作り置きから出す。

## 検査
どれも `godot --headless --path . --script ファイル名` で動く。
- `tests/test_maps.gd` … JavaScript版と同じ地図になるか（3分ほどかかる）
- `tests/test_walk.gd` … JavaScript版と同じ動きになるか
- `tests/test_character_sprites.gd` … キャラ画像42コマ、歩き・待機・落下、反転、中断、足元、状態表示と4人目の既存描画
- `tests/test_action_feel.gd` … 命中時の停止、空振り時に止まらないこと、停止中の入力保持、既存ダメージ・硬直の維持
- `tests/test_skills.gd` … 15種類の技が、当たるか、正しい道だけを開くか、組み合わせが効くか
- `tests/test_boss.gd` … 中ボスの攻撃がかわせるか、ごほうびが出るか、復活するか
- `tests/test_events.gd` … イベント6種と、特別なアイテム3種
- `tests/test_balance.gd` … CPU同士を何百回も乱闘させて、技ごとの勝率を出す
- `tests/test_match.gd` … CPUだけの試合を通して、得点や通貨を数える
- `tests/test_hunt.gd`・`tests/test_hunt_match.gd`・`tests/test_hunt_play.gd` … モードBのルール、CPUだけの試合、画面の通し
- `tests/test_tempo.gd` … モードBの走りと攻撃の速さ、CPUが詰まらないこと
- `tests/test_sound.gd` … 使っている音が全部あるか、場面ごとの曲、知らせの音、音量
- `tests/test_town.gd` … 夜市。お題の判定、報酬、賭けの勝率、着替え、街を歩いて全部の場所に行けるか
- `tests/test_play.gd` … 本物の画面で、設定から結果まで通す

比べる答えは `tests/make_maps.js` と `tests/make_walk.js` が、JavaScript版から作る。

## キャラクター画像（試作）
プレイヤーの見た目は、自分が縦長の目と赤いマフラーのシンプルなキャラ、CPU1がメイジ、CPU2が騎士。4人目は元の描画。
歩き・待機は各6コマ。見た目による性能差はなく、移動・当たり判定・戦闘・地図生成はそのまま。
中断時には画像の再生も止まる。自分のキャラには落下用6コマもあり、落下し始めにマフラーが上へ持ち上がり、その後は上向きに揺れる。着地すると待機・歩きへ戻る。
ジャンプ上昇中・登り・専用画像のないキャラの空中や攻撃中は、静止フレームに既存の変形・技演出を重ねる。
自分のキャラは武器を描き込まず、マフラーと裾が揺れる。CPUの杖・盾などはまだ分離していないため、別の技を使っても画像内に残る。
画像や再生速度の調整先は `art/characters/` の `frames.tres`、表示の大きさは `scripts/view/character_sprite.gd`。

## アクションの手応え（試作調整）
軽い命中は3コマ、重い命中は7コマのヒットストップ。停止中はキャラのアニメーション・布・表示反動も止め、命中の光や火花は動かす。
近接・大槌・弓・魔法・爆弾に表示だけの溜め・振り抜きを追加。ダッシュと連続斬りには現在のポーズを使った短い残像、命中には鋭い光と表示上の反動、着地には足元の輪を追加した。
カメラの揺れは短い振動に変更。強さはCameraの `impact_shake_scale` で調整できる。
ダメージ・攻撃範囲・発生タイミング・待ち時間・移動計算は変更していない。ヒットストップの値は `scripts/battle/battle.gd` の先頭で調整できる。

## まだないもの
モードBの決戦の残り2種（旗取り競走・王冠の取り合い）、遺伝による地図の進化と採点、オンライン対戦、音楽、試し場

スロットの回せる試作は `tools/slot_trial/index.html`（ブラウザで開く）。当たりやすさと戻りは `node tools/slot_trial/odds.js`、賭ける枚数ごとの破産のしやすさは `node tools/slot_trial/bust.js`。

スロットの「ボス戦」は `scenes/slot_boss.tscn`（`scripts/diorama/slot_boss.gd`、リールは `slot_boss_bar.gd`、光は `slot_boss_lights.gd`）。動く場所とカメラは、秒の表（`ME_AT`・`FOE_AT`・`SHOTS`）で決まる。音は `python3 tools/make_slot_boss_sound.py 出力.wav`。順番は slot_walk → slot_boss → slot_finish。

スロットの「進撃」は `scenes/slot_rush.tscn`（`slot_rush.gd`、台は `slot_rush_panel.gd`、光は `slot_rush_lights.gd`、文字は `slot_rush_words.gd`）、「街への帰還」は `scenes/slot_home.tscn`（`slot_home.gd` ほか）。ほかのボス3体の姿は `slot_beasts.gd`。音は `python3 tools/make_slot_end_sound.py 進撃.wav 帰還.wav`。順番は slot_walk → slot_boss → slot_finish → slot_rush → slot_home。

「住民のお願い」の1つ目（橋）は `scenes/favor_trial.tscn`（`scripts/diorama/favor_trial.gd`、紙とボタンは `favor_card.gd`、光は `favor_lights.gd`）。音は `python3 tools/make_favor_sound.py 出力.wav`。

お願いの「灯台」は `scenes/lighthouse_trial.tscn`（`scripts/diorama/lighthouse_trial.gd`、橋の場面を土台にしている）。音は `python3 tools/make_lighthouse_sound.py 出力.wav`。

「貢献」のEDは `scenes/end_give_trial.tscn`（`scripts/diorama/end_give_trial.gd`、橋の場面を土台にしている）。真っ暗な街に灯りがともり、助けてきた人たちが「出すよ！」と言って、みんなでごはんを食べる。音は `python3 tools/make_end_give_sound.py 出力.wav`。

残りの3つのEDは `scripts/diorama/end_trial.gd` を土台にしている。

- 成長: `scenes/end_grow_trial.tscn`。新人に戦い方を教え、2人の動きがそろう。音は `tools/make_end_grow_sound.py`
- 資産: `scenes/end_voyage_trial.tscn`。船で街を出て、知らない島に着く。音は `tools/make_end_voyage_sound.py`
- 破産: `scenes/end_broke_trial.tscn`。部屋の物が運び出され、つぎの朝は食堂で皿洗い。音は `tools/make_end_broke_sound.py`

起動してから街を歩き始めるまでは `scenes/opening_trial.tscn`（`scripts/diorama/opening_trial.gd`、題とボタンは `opening_card.gd`）。題は「アナポルカ」。街には観戦のシアターを置いている。音は `python3 tools/make_opening_sound.py 出力.wav`。

ダンジョン観戦のシアターは `scenes/watch_trial.tscn`（`scripts/diorama/watch_trial.gd`）。布の映像は、別に組んだダンジョンをその場で撮って映している。音は `python3 tools/make_watch_sound.py 出力.wav`。住民の声は `tools/voice_kit.py`（口を閉じてもごもご話す声）にまとめた。

ダンジョンに潜っている間の画面表示は `scenes/explore_trial.tscn`（表示は `scripts/diorama/explore_hud.gd`、見せるための一連の探索は `explore_trial.gd`）。表示の側は値を受け取って描くだけなので、実際のゲームにもそのままつなげられる。地図の部屋の並びは仮。音は `python3 tools/make_explore_sound.py 出力.wav`。
映る広さは今のゲームに近い横28マス、走りは秒速13.5マス（`WAY` の表で決まる）。剣を振り切ったまま止まる動きの後は、走り出すときに `Doll.rest()` を呼んで姿勢を戻す。

モードBの速さは `scripts/battle/hunt.gd` の `TEMPO`（走り）と `HASTE`（攻撃とスキル）で変える。地図の「届くか」の検査は元の `Mover.RUN` のままなので、速さを変えても地図は変わらない。道をたどるCPUは、同じ動きを早回しして人に合わせる（`_hurry`）。

カジノに入って台に座るまでは `scenes/casino_trial.tscn`（`scripts/diorama/casino_trial.gd`）。外のテントは `casino_tent.gd`（街の場面でも同じ物を使う）、中の部屋は `casino_room.gd`、色を1個ずつ変えられる電球は `bulbs.gd`。大きな台の画面には `slot_walk.gd` をその場で映しているので、寄りきるとそのままスロットの画面になる。音は `python3 tools/make_casino_sound.py 出力.wav スロットの道中.wav`。

食堂の中で住民の話を聞き、みんなにごちそうするまでは `scenes/diner_trial.tscn`（`scripts/diorama/diner_trial.gd`）。部屋と料理は `diner_room.gd`、ボタンと吹き出しは `diner_card.gd`。席と人は `SEATS` の表。台所は、破産のEDと同じタイルと鍋にしている。音は `python3 tools/make_diner_sound.py 出力.wav`。

## 遊べる街（作り直し中のストーリー）
`scenes/play.tscn` を開いて F6。矢印キー（スティック）で歩く、Shift（右トリガー）で走る、スペース（下のボタン）で決定。
今できるのは、夜の街を歩く、住民と話す、食堂でごはん（20枚）か、みんなにごちそう（200枚）、道具屋で武器とスキルを買う、街の穴からダンジョンに潜る、帰って換金する、まで。ほかの店は名前だけ出る。

ダンジョンの操作: 矢印キーで走る、スペースで跳ぶ（空中でもう1回）、X で斬る、Z・C でスキル、S で必殺技（左上の輪がたまったら）、Shift でダッシュ、D で鎖、M を押している間だけ地図、Esc で一時停止。
探索の長さは、穴のふちで X を押すと、2分・2分30秒・3分から選べる（`DiveRun.LENGTHS`）。宝は始めに5個、出来事のたびに1個増える。

1回潜る流れは「探索 → 試合 → 買い物」を3回（最後は買い物なしで街へ）。

- **試合**: 乱闘・旗取り・王冠が、違う順で1回ずつ。乱闘と王冠は客席のある闘技場、旗取りは探索とは別の迷宮（青緑）
- **賞金**: 順位で 40・30・20・10 枚。最後の試合は2倍（`DiveRun.PRIZE_COINS`）
- **買い物**: 15秒。パッシブ3つから1つまで。使った分だけ持ち帰りが減る
- **宝の値段**: `DiveRun.KINDS`

- `scripts/play/play.gd` … 街と食堂の入れ替え、丸い幕、お金の表示
- `play_place.gd` … 歩き、ひとことの吹き出しなど、共通の土台
- `play_town.gd` … 街。店の場所は `DOORS`、住民の言葉は `LINES`
- `play_shop.gd`、`play_shop_card.gd` … 道具屋。棚と試しは `shop_trial.gd` と同じ物。買った物と持っている物は `play_state.gd` の `owned`・`arm`・`skills`。潜るときに `DiveRun.set_kit` で渡す
- `play_diner.gd` … 食堂。話の中身は `_what_to_say`。食べた回数、ごちそうした回数、お金で変わる
- `dive_run.gd` … 1回潜るときの決まり。長さ、宝の数と値段、いちばんの活躍の選び方。中身はモードBの探索（`hunt.gd`）と同じ
- `play_maze.gd` … ダンジョンの見た目と音と操作。`maze_props.gd` は宝や火花などの細かい物、`dive_hud.gd` は画面表示と地図
- `maze_loom.gd` … 迷宮を裏で少しずつ立体に組む係。街を歩いている間に進める
- `arena_stage.gd` … 闘技場、`arena_hud.gd` … 試合中の表示、結果、買い物の紙。`maze_loom.gd` は迷宮2つを裏で組む
- `play_guild.gd`、`guild_card.gd` … 帰ってきて換金する窓口
- `strider.gd` … 歩ける所の判定。街の家や木の表（`TownTrial.HOUSES` など）からそのまま作る
- 音は `python3 tools/make_play_sound.py`（`music/play_*.ogg` と `sounds/play/*.wav`）
- 検査は `tests/test_play_town.gd`。全部の店と住民まで歩いて行けるか、物の中に入りこまないか。`tests/test_play_maze.gd` は、潜って帰って換金するまでを2回続けて試す（`--fixed-fps 60` を付ける）。`tests/test_play_shop.gd` は、道具屋で買って持ち替えて潜るまでと、全部の武器とスキルがダンジョンで使えるか。`tests/test_brawl_places.gd` は、試合の順位に4人が1回ずつ入るか
