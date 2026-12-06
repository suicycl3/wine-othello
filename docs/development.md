# 開発メモ

## どこを直すか

| 直したいもの | ファイル |
|---|---|
| 物語の文章、勝負の前後のセリフ、ご褒美の絵の対応（`PICTURES`） | `scripts/story.gd` |
| 対局中のロゼのセリフ | `scripts/opponent.gd` |
| ゲーム内の「遊び方」5ページ（`RULES`）、起動時の注意書き（`NOTICE`）、画面とUI | `scripts/main.gd` |
| 勝負の構成と強化の数値 | `scripts/run.gd` |
| 酔いと技の数値 | `scripts/match.gd` |
| AIの強さ | `scripts/ai.gd` |
| 盤のルール | `scripts/othello.gd` |
| 部屋の配置、増えていくボトル（`CLUTTER`） | `scripts/room_view.gd` |
| 盤とグラスの表示 | `scripts/board_view.gd`、`scripts/glass_piece.gd` |
| ロゼの表情ごとの動き | `scripts/room_character.gd`、`shaders/character_motion.gdshader` |
| ロゼの素材の加工 | `tools/bake_rose.py` |
| 技のカットイン | `scripts/cutin.gd` |
| 音の管理（音量とミュート、音源の探し方、SE の一覧） | `scripts/sound.gd` |
| 音を鳴らす場面、設定の音量 | `scripts/main.gd`（`_play_move_sounds`、`_show_cutin`、`_check_end`、`_button`、`_say`、`_volume_section`） |
| ゲーム内のクレジット | `scripts/credits.gd` |
| 言語の切り替えと対応言語の一覧（`LIST`） | `scripts/locales.gd` |
| 英語などの訳 | `locale/en.po`（`<コード>.po`） |
| セーブと対戦履歴 | `scripts/save_data.gd`（保存先は `user://save.cfg`） |

起動するシーンは `scenes/main.tscn`。

## テストと計測

`godot` は Godot 4.7.2 の実行ファイルに読み替える。画像を追加・差し替えたら、先に `--import` で取り込む。

```powershell
godot --headless --path . --import
```

```powershell
godot --headless --path . -s tests/run_tests.gd
```

AI同士の対局で酔いつぶれ決着の比率を測る（引数は 局数・盤の大きさ・1杯の酔い）。

```powershell
godot --headless --path . -s tests/simulate.gd -- 150 6 2.0
```

ランがどこまで進むかを測る（引数はラン数）。

```powershell
godot --headless --path . -s tests/simulate_run.gd -- 90
```

## 言語

コードの文字は日本語（原文）で書いてあり、ほかの言語は `locale/<コード>.po` の `msgid`（原文）→ `msgstr`（訳）で出す。タイトルの「設定」で言語を切り替えられ、選んだ言語は保存される（初回は実行環境の言語。対応していなければ英語）。いまは日本語と英語（`locale/en.po`）。

- 文字を足す・直すときは、日本語の文字列をそのまま `tr("…")` に通す。`%s` `%d` を入れる文は、`tr("…") % [引数]` のように **先に訳してから** 埋める。ボタンやラベルにそのまま入れる文字は自動で訳されるので、`tr` は要らない。
- 技の名前（`Match.SKILLS`）や物語（`story.gd`）のように、定数に持っている文字は、定数は日本語のまま、表示するところで `tr(定数)` にする。
- 文字を足したら `locale/en.po` に同じ `msgid` で訳を足す。テスト（`tests/run_tests.gd`）が、コードにある日本語の文字列に訳がないものと、`%s` `%d` の数が原文と違う訳を見つける。ただし、ふつうの文字列に切り出していない文（`+` でつなぐなど）は見つけられない。
- 言語を増やすには、`locale/<コード>.po` を作り、`project.godot` の `internationalization/locale/translations` に足し、`scripts/locales.gd` の `LIST` に1行足す。訳がない文字は原文（日本語）で出る。
- `.po` を足したら `--import` する。ブラウザ版には日本語フォントが要る（web 用のビルドは `web-sound` ブランチ）。

## 画像

画像を作ったときのプロンプトは [image_prompts.md](image_prompts.md)。

| 置き場所 | 内容 | ファイル名と使う場面 |
|---|---|---|
| `assets/room/` | 部屋の小物 | `bed_side` / `curtain` / `cushion` / `crackers` / `fox` |
| `assets/room/rose/` | 部屋のロゼ | `base`（一枚絵）、`faces`（表情の顔を横に並べたもの）、`weight_a`〜`c`（揺らす部位の重み） |
| `assets/cutin/` | 技のカットイン | `<技>_<0-2>` |
| `assets/izakaya/` | 居酒屋の背景 | `background` |
| `assets/reward/` | ご褒美の絵 | 対応は `scripts/story.gd` の `PICTURES`。ないときは文章だけ |
| `assets/notice/` | 起動時の注意書きの絵 | `notice`。ないときは文章だけ |
| `assets/sound/` | 音源（公開版には入れていない） | `bgm/` `se/` `voice/` の下に `<id>.ogg`。くわしくは下の「音の入れ方」 |
| `assets/title/` | タイトルの絵 | 中断中のランがあれば `run_early`（一〜三杯目）か `run_late`（四杯目以降）、なければ `all`（六夜クリア）/ `some`（一夜以上クリア）/ `new`（未クリア） |

カットイン、居酒屋、ご褒美の絵、注意書きの絵、タイトルの絵は `png` / `webp` / `jpg` のどれでもよい。

### 音の入れ方

音は BGM・SE（効果音）・ボイスの3つに分かれていて、「設定」で音量とミュートを変えられる（バス名は `BGM` / `SE` / `Voice`）。
このリポジトリには音源を入れていない。音源のファイルがない音は鳴らさない。
音源は `assets/sound/<種類>/<id>.ogg`（`mp3` / `wav` でもよい）に置いて、`--import` する。コードは変えなくてよい。

| 種類 | 置き場所 | id | 鳴る場面 |
|---|---|---|---|
| BGM | `assets/sound/bgm/` | `title`、`match` | タイトルと、対局の開始。ループする（`ogg` か `mp3`） |
| SE | `assets/sound/se/` | `scripts/sound.gd` の `SES`（音量の補正もここ） | `click` ボタン、`place` 置く、`flip` 裏返る、`toast` / `pour` / `bottomless` 技、`knock` 酔いつぶれ、`win` / `lose` 決着 |
| ボイス | `assets/sound/voice/` | `scripts/opponent.gd` の `LINES` のキー | ロゼがそのセリフを言うとき。新しい声が前の声を止める |

第三者の素材を使うときは、`scripts/credits.gd` の `ENTRIES` に名称とリンクを足す。1件でもあると、タイトルに「クレジット」ボタンが出る。
### ロゼの表情

`faces.webp` のコマの並びは `scripts/room_character.gd` の `FACES`。

| 表情 | 使う場面 |
|---|---|
| `normal` | 通常 |
| `blink` | まばたき |
| `happy` | 大量に裏返した・角を取った・勝利 |
| `troubled` | 大量に裏返された・角を取られた・敗北 |
| `scheme` | 技を予告している |
| `tipsy` | 酔い 35% 以上 |
| `drunk` | 酔い 65% 以上 |
| `passed_out` | 酔いつぶれた |

### ロゼの素材の作り方

一枚絵はパーツに切り分けず、部位ごとの重みに沿ってシェーダーで曲げて動かす。元絵と表情の差分は、このリポジトリに含めていない。

1. **元絵を作る。** 寝そべりの全身を、透過背景の 1216×832 で生成する。脚が交差せず、耳と足先が切れず、髪が脚に重ならない絵を選ぶ。
2. **表情の差分を作る。** 元絵の顔（目、口、頬）だけを部分修正（inpaint）する。耳と手は塗らない。全身を生成し直すと体や髪まで変わり、同じ重みで動かせない。
   `blink` / `happy` / `troubled` / `scheme` / `tipsy` / `drunk` / `passed_out` の名前の `png` にして、1つのフォルダに置く。
3. **素材を作る。** 次のスクリプトを実行する（Python と `numpy`、`Pillow` が要る）。

   ```powershell
   python tools/bake_rose.py <元絵.png> <表情の差分のフォルダ>
   ```

   - 表情ごとに変わった画素だけを元絵へ重ね、顔の範囲を横に並べて `faces.webp` にする。
   - 通常の目の赤いアイラインを、まつ毛の濃い茶色に置き換えて `base.webp` にする。
   - 揺らす部位の範囲を座標で指定して、`weight_a`〜`c` にする。
4. **ゲームに合わせる。** 表示された `FACE_RECT` を `scripts/room_character.gd` に反映して、`--import` する。
   新しく取り込んだときは、`faces.webp` と `weight_*.png` の `.import` が `compress/mode=0`、`detect_3d/compress_to=0` になっていることを確かめる。

絵を差し替えたら、次の座標も合わせ直す。

| 場所 | 座標 |
|---|---|
| `tools/bake_rose.py` | 揺らす部位の範囲、赤いアイラインの範囲 |
| `shaders/character_motion.gdshader` | 曲げる支点、呼吸の範囲、まばたきで重ねる目の周り、頬の赤み |
| `scripts/room_character.gd` | `ANCHOR`（床に接する位置）、`FACE_RECT` |

### See-through でのパーツ分離（ゲームでは使っていない）

[see-through](https://github.com/shitagaki-lab/see-through) で元絵のレイヤー分離を試した。環境の用意は配布元の手順に従う。初回はモデル（約5.7GB）を取得する。

```powershell
python inference/scripts/inference_psd_quantized.py --srcp <元絵.png> --save_dir workspace/layerdiff_output --save_to_psd --resolution 1280 --no_group_offload --tblr_split
```

| 部位 | 分離の結果 |
|---|---|
| 前髪、後ろ髪、両腕、黒リボン、顔と目 | きれいに分かれた |
| 狐耳 | レイヤーが空で、丸ごと欠けた |
| 脚、足 | 左右が1枚にまとまった |
| ショートパンツ | T シャツのレイヤーに混ざった |

耳が欠け、絵全体も元より少しぼやけたので、分離したパーツは組み立てに使わず、元絵を曲げる方式にした。
試作ではまばたきの目の位置決めに分離結果を使ったが、今のまばたきは部分修正した閉じ目の絵（`blink`）を使う。

## 部屋の3D配置

盤の中心が原点。手前（あなた側）が +z、右が +x。1単位は約7.5cm（盤の一辺 6.4 = 約48cm）。

```
 z=-23  ━━━━━━━━━━━━━━━ 壁 ━━━━━━━━━━━━━━━
        カーテン ┌──────── ベッド ────────┐ カーテン
 z=-11.5         └────── ベッド手前の面 ──────┘
                          （床。腰から約35cmの余白）
 z=-10        ┌────────────── ラグの奥端 ──────────────┐
 z=-7         │                     相手の腰・脚（斜め右奥） │
 z=-3.4       │ ぬいぐるみ   相手の肘          クッション   │
              │          ┌──────── 盤 ────────┐          │
 z=0          │   ボトル  │                    │ おつまみ   │
 z=+3.4       │          └────────────────────┘          │
 z=+6         └──────────────── ラグの手前端 ──────────────┘
 z=+9.2                      あなた（カメラ、床から約65cm）
```

| もの | 位置と大きさ | 作り方 |
|---|---|---|
| カメラ | 高さ 8.6、z=9.2、約30度の見下ろし | 3D |
| 盤 | 原点、約48cm角 | 3D |
| ラグ | 横 約100cm、z=-10〜+6 | 3D |
| 対戦相手 | 肘が盤の奥の縁。腹ばいで右奥へ体が伸びる | カメラに正対する絵 |
| ベッド | 長い側面をこちらに向け、手前が z=-11.5（肘から約65cm奥） | 奥に立てた絵 |
| カーテン | z=-15.5、左右 | 立てた絵 |
| 壁 | z=-23 | 3D |

- 相手の体はラグの上に収め、ベッドとの間に床が見えるようにする。
- 画面上でキャラがベッドに重なるのは、手前にいるからで、接触はしていない。
- 数値は `scripts/room_view.gd` の先頭。
