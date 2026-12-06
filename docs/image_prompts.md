# 素材の画像プロンプト

ゲームの画像を作ったときのプロンプト。

## 共通の設定

- NovelAI Diffusion V5。Euler Ancestral / karras、guidance 7.5。steps は 23。
- キャラクターの位置は、断りがなければ「AIにおまかせ」。
- ロゼは成人の女性。赤いアイラインは指定しない。

## 一覧

| 素材 | 置き場所 | サイズ | 背景 |
|---|---|---|---|
| ロゼの寝そべり立ち絵と表情 | `assets/room/rose/` | 1216×832 | 透過 |
| 部屋の小物 | `assets/room/` | 1024×1024 / 1216×832 | 透過 |
| 技のカットイン | `assets/cutin/` | 1536×512 | 透過 |
| 居酒屋の背景 | `assets/izakaya/` | 1216×832 | あり |
| ご褒美の絵 | `assets/reward/` | 1216×832 | あり |
| タイトルの絵 | `assets/title/` | 1216×832 | あり |
| 起動時の注意書きの絵 | `assets/notice/` | 1216×832 | あり |

## ロゼの寝そべり立ち絵

部屋の画面に出る本体。`assets/room/rose/base.webp`。

シード 3648156565

```
solo, full body, whole body in frame, wide margins around character,
casual loungewear, oversized soft T-shirt covering shoulders, comfortable shorts, bare feet,
lying on stomach, propped up on both elbows, chin resting on hands,
knees bent, feet up in the air, both lower legs raised behind her, legs apart, both feet clearly visible,
facing viewer, from front, slightly from above,
calm cheerful smile,
clean lineart, soft cel shading, flat even lighting,
simple background, transparent background,
very aesthetic, masterpiece, no text,
Slightly tipsy: rosy cheeks, relaxed half-lidded eyes, soft happy smile, head tilted a little.
```

キャラクタープロンプト:

```
girl, very long hair, silver white hair pink tint, hair over eye, small side twin tails with ribbon, purple-pink eyes, small body, [[medium breasts]], asymmetrical bangs, fox ears, no tail
```

除外プロンプト:

```
nsfw, loli, child, cleavage, off shoulder, lowres, artistic error, worst quality, bad quality, jpeg artifacts, chromatic aberration, multiple views, logo, watermark, text, cropped, out of frame, cut off feet, cut off ears, crossed legs, crossed ankles, hair over legs, motion blur, glow, floor, shadow, objects
```

### 表情の差分

上の絵の顔だけを部分修正（inpaint）で描き直し（耳と手は塗らない）、顔の部分を `faces.webp` にまとめている。

ベースプロンプト:

```
solo, full body, whole body in frame, wide margins around character,
casual loungewear, oversized soft T-shirt covering shoulders, comfortable shorts, bare feet,
lying on stomach, propped up on both elbows, chin resting on hands,
knees bent, feet up in the air, both lower legs raised behind her, legs apart, both feet clearly visible,
facing viewer, from front, slightly from above,
<表情>,
clean lineart, soft cel shading, flat even lighting,
simple background, transparent background,
very aesthetic, masterpiece, no text
```

キャラクタープロンプト:

```
girl, very long hair, silver white hair pink tint, hair over eye, small side twin tails with ribbon, purple-pink eyes, small body, [[medium breasts]], asymmetrical bangs, fox ears, no tail
```

除外プロンプト（共通）:

```
nsfw, loli, child, cleavage, off shoulder, lowres, artistic error, worst quality, bad quality, jpeg artifacts, chromatic aberration, multiple views, logo, watermark, text, cropped, out of frame, cut off feet, cut off ears, crossed legs, crossed ankles, hair over legs, motion blur, glow, floor, shadow, objects
```

| 表情 | シード | `<表情>` のタグ | 除外の追加 |
|---|---|---|---|
| `blink` | 559135203 | `closed eyes, relaxed eyebrow, gentle closed mouth smile, calm face` | `open eyes` |
| `happy` | 1612200072 | `big happy smile, open mouth, :d, closed eyes, ^_^, smiling eyes, light blush` | `open eyes` |
| `troubled` | 506095079 | `troubled expression, furrowed brow, upset, wavy mouth, sweatdrop, light blush, open eye looking at viewer` |  |
| `scheme` | 2363799263 | `smug, mischievous grin, half-closed eye, fang, confident teasing look, looking at viewer` |  |
| `tipsy` | 824965319 | `slightly drunk, rosy cheeks, relaxed half-closed eye, soft loose smile, parted lips` |  |
| `drunk` | 1714819004 | `drunk, {{full-face blush}}, {half-closed eye}, heavy eyelid, hazy eye, large iris, happy loose open mouth smile, relaxed eyebrow` | `red eyeliner, red eyeshadow, tears, teardrop, sanpaku, small pupils` |
| `passed_out` | 2479555573 | `sleeping, closed eyes, peaceful sleeping face, slightly open mouth, relaxed eyebrow, heavy blush` | `open eyes` |

## 部屋の小物

家具や小物は1点ずつ作り、透明な余白を切り落として縮小した。床の影と配置はゲーム側が付ける。

### `bed_side.webp`

シード 1142266607

```
no humans, still life, single object, 1.4::from side::, 1.3::side view::,
single bed, long side facing viewer, horizontal, wide,
headboard on the left, low footboard on the right,
eye level, straight-on, camera slightly above the mattress,
two fluffy pillows on the left, rumpled blanket draped over the front side,
white bedding, pastel pink blanket, dark gray wooden bed frame,
whole bed in frame, centered,
clean lineart, soft cel shading, warm indirect lighting,
simple background, transparent background,
very aesthetic, masterpiece, no text
```

除外の追加:

```
1.3::from above::, high angle, top-down view, foot of bed, front view, isometric, fisheye, vanishing point, blue theme, room, wall, floor, 1girl, person, text
```

### `curtain.webp`

シード 655256565

```
no humans, still life, single object, pink curtain, one side curtain panel,
gathered with tieback, soft folds, full length from top to floor,
straight-on, front view, eye level,
clean lineart, soft cel shading, warm indirect lighting,
simple background, transparent background,
very aesthetic, masterpiece, no text
```

除外の追加:

```
1.3::from above::, high angle, top-down view, foot of bed, front view, isometric, fisheye, vanishing point, blue theme, room, wall, floor, 1girl, person, text
```

### `cushion.webp`

シード 3543239479

```
large pastel pink cushion
,no humans, single object, from above, simple background, transparent background, clean lineart, soft cel shading
```

除外の追加:

```
wide shot, very wide shot, isometric, diorama, cutaway, room overview, fisheye, ceiling, multiple walls, transparent background, black background, 1girl, person, text
```

### `crackers.webp`

シード 2050940884

```
assorted crackers, sliced cheese, small plate
,no humans, single object, from above, simple background, transparent background, clean lineart, soft cel shading
```

除外の追加:

```
wide shot, very wide shot, isometric, diorama, cutaway, room overview, fisheye, ceiling, multiple walls, transparent background, black background, 1girl, person, text
```

### `fox.webp`

シード 2851980973

```
stuffed fox plush toy,plush doll, button eyes
,no humans, single object, from above, simple background, transparent background, clean lineart, soft cel shading
```

## 技のカットイン

- ファイル名は `<技>_<段階>`。段階はロゼの酔いで、`0` = 35%未満、`1` = 35%以上、`2` = 65%以上。
- 帯の色、紙吹雪、泡はゲーム側が描くので、背景なし（透過）で作る。
- ロゼは左寄り（キャラクターの位置をカスタム、x 0.255 / y 0.498）。右半分には文字が重なる。
- ベタ塗りのアニメ調になった絵は作り直し、除外に `anime screencap, anime coloring, flat color, thick outlines` を足す。
- 注ぎ替えはプレイヤーが使うとロゼが取られる側になるので、`pour_*` を作り直すときはどちらでも不自然でない表情にする。

キャラクタープロンプト:

```
girl, adult woman, mature female, very long hair, silver white hair pink tint, hair over one eye, small side twin tails with ribbon, purple-pink eyes, asymmetrical bangs, fox ears, no tail
```

除外プロンプト（共通）:

```
nsfw, loli, child, cleavage, scenery, indoors, bed, curtains, lowres, artistic error, worst quality, bad quality, jpeg artifacts, very displeasing, chromatic aberration, dithering, halftone, screentone, film grain, scan artifacts, multiple views, multiple girls, logo, watermark, text, signature, speech bubble, extra fingers, bad hands, both eyes visible
```

### `toast_0`

シード 3261075103

```
solo, upper body, sitting upright, dynamic angle, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, holding wine glass, toast (gesture), outstretched arm, glass toward viewer, white wine, grin, looking at viewer, clean lineart, soft cel shading, flat even lighting, simple background, transparent background, very aesthetic, masterpiece, no text
```

### `toast_1`

シード 39265912

```
solo, upper body, sitting upright, dynamic angle, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, holding wine glass, toast (gesture), outstretched arm, white wine, blush, open mouth, big happy smile, closed eyes, ^_^, clean lineart, soft cel shading, flat even lighting, simple background, transparent background, very aesthetic, masterpiece, no text
```

### `toast_2`

シード 1459664866

```
solo, upper body, sitting upright, dynamic angle, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, holding wine glass, toast (gesture), arm up, spilling, wine splash, white wine, drunk, heavy blush, half-closed eye, laughing, wide open mouth, messy hair, clean lineart, soft cel shading, flat even lighting, simple background, transparent background, very aesthetic, masterpiece, no text
```

### `bottomless_0`

シード 2997084708

```
solo, upper body, sitting upright, from front, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, holding wine bottle with both hands, hugging bottle to chest, corked wine bottle, red wine, smirk, confident, looking at viewer, clean lineart, soft shading, simple background, transparent background, very aesthetic, masterpiece, no text
```

除外の追加:

```
anime screencap, anime coloring, flat color, thick outlines
```

### `bottomless_1`

シード 7181839

```
solo, upper body, sitting upright, from front, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, holding wine bottle in one hand, holding wine glass in other hand, red wine, blush, grin, open mouth, excited, sparkling eye, looking at viewer, clean lineart, soft cel shading, flat even lighting, simple background, transparent background, very aesthetic, masterpiece, no text
```

### `bottomless_2`

シード 353946424

```
solo, upper body, sitting upright, from front, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, hugging wine bottle, cheek against bottle, red wine, drunk, heavy blush, half-closed eye, open mouth, laughing, messy hair, head tilt, clean lineart, soft cel shading, flat even lighting, simple background, transparent background, very aesthetic, masterpiece, no text
```

### `pour_0`

シード 2395284062

```
solo, upper body, sitting upright, from front, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, {pouring wine into wine glass}, wine glass in left hand, wine bottle in right hand, bottle mouth directly above glass, red wine, smug, :p, tongue out, looking at viewer, clean lineart, soft cel shading, flat even lighting, simple background, transparent background, very aesthetic, masterpiece, no text
```

### `pour_1`

シード 1291069350

```
solo, upper body, sitting upright, from front, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, {pouring wine into wine glass}, wine glass in left hand, wine bottle in right hand, bottle mouth directly above glass, red wine, blush, mischievous smile, fang, half-closed eye, looking at viewer, clean lineart, soft cel shading, flat even lighting, simple background, transparent background, very aesthetic, masterpiece, no text
```

### `pour_2`

シード 1291069350

```
solo, upper body, sitting upright, from front, character on left side, copy space on right, casual loungewear, oversized soft T-shirt covering shoulders, clean white shirt, clutching wine glass with both hands, full glass of red wine, drunk, heavy blush, pout, teary eye, wavy mouth, troubled eyebrows, messy hair, clean lineart, soft cel shading, flat even lighting, simple background, transparent background, very aesthetic, masterpiece, no text
```

除外の追加:

```
anime screencap, anime coloring, flat color, thick outlines
```

## 居酒屋の背景

`assets/izakaya/background.webp`。画面には上下が少し切れて表示され、下半分の中央（横 29〜71%、縦 53〜89%）は説明の枠に隠れる。

シード 2960812159

```
no humans, scenery, background, indoors, izakaya, {old japanese pub}, showa retro, narrow shop, diagonal view along counter, depth, {long thick wooden counter}, glossy amber wood, {row of green round vinyl stools}, black stool legs, wood panel wall, {plain wooden wall}, one row of small paper menus, open kitchen, white square tiles, stainless range hood, charcoal grill, shelves with plates, large sake bottles, two beer mugs, yakitori on plate, chopsticks holder, soy sauce bottle, tissue box, fluorescent lamp, square japanese ceiling lamp, warm yellow lighting, lived-in, night, wide angle, soft shading, anime background, detailed background
```

除外プロンプト:

```
1girl, 1boy, people, silhouette, noren, paper lantern, red lantern, chinese lantern, chalkboard, tatami, zashiki, low table, floor cushion, sliding door, {many posters}, {wall covered in paper}, many signs, flyers, sticky notes, cluttered wall, {range hood}, exhaust duct, {grill}, stove, kitchen equipment, smoke, wine glass, wine bottle, stemware, bar counter with liquor shelf, luxury, modern, minimalist, spacious, crowd, lively, festive, bright lighting, full glasses, feast, signature, watermark, logo, speech bubble, lowres, blurry, fisheye, pitch black, horror, photorealistic
```

## ご褒美の絵

- 透過背景はオフ。画面の下側に台詞が重なるので、顔は上半分に置く。
- 服は対戦画面と同じ部屋着（白いオーバーサイズの半袖Tシャツとグレーのショートパンツ）で、性的でない場面にする。胸は控えめにする。
- ファイル名の `night_N` の番号は、出る順ではない。

キャラクタープロンプト:

```
girl, adult woman, mature female, adult proportions, {small breasts}, very long hair, silver white hair pink tint, hair over one eye, small side twin tails with black ribbon, purple-pink eyes, asymmetrical bangs, fox ears, no tail
```

除外プロンプト（共通）:

```
nsfw, loli, child, cleavage, underwear, panties, chibi, large breasts, huge breasts, medium breasts, breast rest, tight clothes, long sleeves, sweatshirt, sweater, long pants, 1boy, multiple girls, lowres, artistic error, worst quality, bad quality, jpeg artifacts, very displeasing, chromatic aberration, dithering, halftone, screentone, film grain, scan artifacts, multiple views, logo, watermark, text, signature, speech bubble, extra fingers, bad hands, both eyes visible, anime screencap, anime coloring, flat color, thick outlines
```

### `cup_1`　お水でひと息（1杯目）

シード 1121432267

```
solo, upper body, sitting on floor, pink rug, {drinking water}, {drinking from plastic water bottle}, {holding pet bottle with one hand}, one arm raised, other hand resting on lap, bottle to lips, clear plastic bottle, {open eye}, looking at viewer, happy, relieved, refreshed, indoors, {tidy cozy bedroom}, {detailed background}, window with night city lights, curtains, bed with pillows, floor lamp, sharp focus, night, warm lighting, white oversized t-shirt, crew neck, covered shoulders, short sleeves, grey shorts, clean lineart, soft shading, very aesthetic, masterpiece, no text
```

除外の追加:

```
off shoulder, animal nose, snout, :3, wine glass, drinking glass, cup, pitcher, wine bottle, bottle cap, wet clothes, see-through, closed eyes, one eye closed, wink, holding with both hands, tongue, saliva, teeth, drinking straw, melting, deformed, bad perspective, blurry
```

### `night_2`　もう一回、乾杯（2杯目）

シード 2003169622

```
solo, upper body, sitting on floor, pink rug, pov, holding wine glass out toward viewer, toast (gesture), red wine, {smile}, competitive smile, raised eyebrows, small open mouth, small nose, blush, tipsy, indoors, {tidy cozy bedroom}, {detailed background}, window with night city lights, curtains, bed with pillows, wooden bookshelf, floor lamp, sharp focus, night, warm lighting, white oversized t-shirt, crew neck, covered shoulders, short sleeves, grey shorts, clean lineart, soft shading, very aesthetic, masterpiece, no text
```

除外の追加:

```
off shoulder, animal nose, snout, :3, champagne, gift ribbon, gift wrapping, melting, deformed, bad perspective, blurry
```

### `night_3`　夜風（3杯目）

シード 1744289807

```
solo, upper body, balcony, leaning back on railing, holding wine glass, looking back at viewer, gentle smile, wind, floating hair, night sky, city lights, white oversized t-shirt, loose shirt, short sleeves, grey shorts, clean lineart, soft shading, detailed background, very aesthetic, masterpiece, no text
```

### `night_4`　秘密のおつまみ（4杯目）

シード 2569876573

```
solo, upper body, kitchen, apron, holding plate with cheese and crackers, presenting plate, smug grin, fang, looking at viewer, late night, white kitchen light, white oversized t-shirt, short sleeves, grey shorts, clean lineart, soft shading, detailed background, very aesthetic, masterpiece, no text
```

### `night_5`　空が白んできた（5杯目）

シード 4283151263

```
solo, upper body, sitting by window, blanket over shoulders, holding glass of water with both hands, sleepy, half-closed eye, soft smile, dawn, sunrise, orange and blue sky, backlighting, white oversized t-shirt, short sleeves, grey shorts, clean lineart, soft shading, detailed background, very aesthetic, masterpiece, no text
```

### `night_1`　とっておきの一本（6杯目（クリア））

シード 1259993340

```
solo, upper body, sitting on floor, pink rug, {holding wine bottle with both hands}, presenting bottle to viewer, one vintage red wine bottle, elegant cream label with gold trim, gold foil capsule, {open wooden wine box with straw packing on floor}, cheese platter, two wine glasses, candlelight, happy proud smile, open mouth, sparkling eye, indoors, cozy bedroom, night, warm lighting, white oversized t-shirt, short sleeves, grey shorts, clean lineart, soft shading, detailed background, very aesthetic, masterpiece, no text
```

除外の追加:

```
off shoulder, animal nose, snout, :3, champagne, gift ribbon, gift wrapping, melting, deformed, bad perspective, blurry
```

### `night_6`　朝のぐでぐで添い寝（最後の酔度のクリア）

シード 1425301515

```
solo, {{wrapped in fluffy blanket}}, {blanket covering body}, lying on side, on rug, head on pillow, fully clothed, facing viewer, pov, upper body, sleepy, droopy eye, drooling, happy loose smile, empty wine bottles in background, messy room, morning, bright sunlight through window, lazy atmosphere, indoors, white oversized t-shirt, short sleeves, clean lineart, soft shading, detailed background, very aesthetic, masterpiece, no text
```

## タイトルの絵

- コミカルな漫画調。ちびキャラにはせず、大人の頭身にする。
- メニューは画面の右側に出るので、ロゼは左寄り（キャラクターの位置をカスタム、x 0.255 / y 0.498）、小物は右に散らす。
- 横長で2人に分裂したら、`cowboy shot, standing` ではなく `wide shot, scenery` を使う。
- ワインオセロの盤はうまく描けないので入れず、ラグ、ワイングラス、ボトルで雰囲気を出す。

キャラクタープロンプト:

```
girl, adult woman, mature female, adult proportions, {small breasts}, very long hair, silver white hair pink tint, hair over one eye, small side twin tails with black ribbon, purple-pink eyes, asymmetrical bangs, fox ears, no tail
```

除外プロンプト（共通）:

```
nsfw, loli, child, cleavage, underwear, panties, chibi, large breasts, huge breasts, medium breasts, breast rest, tight clothes, long sleeves, sweatshirt, sweater, long pants, 1boy, multiple girls, lowres, artistic error, worst quality, bad quality, jpeg artifacts, very displeasing, chromatic aberration, dithering, film grain, scan artifacts, multiple views, logo, watermark, signature, text, extra fingers, bad hands, realistic, border, split screen, blank space, comic panel, framed
```

### `run_early`　中断中（一〜三杯目）

シード 1471912207

```
solo, {{comedy}}, {{thick outlines}}, flat color, bright vivid colors, {exaggerated expression}, wide shot, sitting on floor, one knee up, wooden floor, pink rug, {holding red wine glass out toward viewer}, {{smug}}, doyagao, wide confident grin, fang, anger vein, emphasis lines, colorful background, cozy room, red wine bottle and white wine bottle on floor, white oversized t-shirt, short sleeves, grey shorts, barefoot, full background, very aesthetic, masterpiece, no text
```

除外の追加:

```
off shoulder, ass focus, animal nose, snout, :3, table, low table, chair, board game, game board, grid, go stones, melting, deformed
```

### `run_late`　中断中（四〜六杯目）

シード 2515160586

```
solo, {{comedy}}, {{thick outlines}}, flat color, bright vivid colors, {exaggerated expression}, wide shot, sitting on floor, swaying, {{@_@}}, dizzy, drunk, red face, wavy mouth, flying sweatdrops, holding wine glass tightly with both hands, surrounded by empty wine bottles, bottles lying on floor, colorful background, purple and orange swirl background, white oversized t-shirt, short sleeves, grey shorts, barefoot, full background, very aesthetic, masterpiece, no text
```

### `all`　六夜クリア

シード 2352660405

```
solo, {{comedy}}, {{thick outlines}}, flat color, bright vivid colors, {exaggerated expression}, wide shot, from above, {{lying on back}}, one arm outstretched, hugging wine bottle, sleeping, {closed eyes}, big happy smile, open mouth, drooling, snot bubble, sleep bubbles, empty wine bottles, confetti, colorful background, yellow polka dot rug, white oversized t-shirt, short sleeves, grey shorts, barefoot, full background, very aesthetic, masterpiece, no text
```

### `some`　一夜以上クリア

シード 3672973163

```
solo, {{comedy}}, {thick outlines}, flat color, bright vivid colors, {exaggerated expression}, {{mature female}}, {{adult proportions}}, slender, long legs, wide shot, {{lying on stomach}}, on pink rug, wooden floor, {hugging cushion}, legs up, kicking feet, {frustrated}, shouting, open mouth, tears in one eye, anger vein, motion lines, empty wine glass on floor, red wine bottle and white wine bottle on floor, colorful background, red and yellow emphasis lines, white oversized t-shirt, short sleeves, grey shorts, barefoot, full background, very aesthetic, masterpiece, no text
```

除外の追加:

```
off shoulder, ass focus, animal nose, snout, :3, table, low table, chair, board game, game board, grid, go stones, melting, deformed
```

### `new`　未クリア

シード 365924188

```
{{solo}}, {{comedy}}, {thick outlines}, flat color, bright vivid colors, {exaggerated expression}, {mature female}, {adult proportions}, wide shot, scenery, dutch angle, holding wine bottle up high, {{outstretched hand toward viewer}}, {beckoning}, {big open mouth smile}, fang, tipsy, blush, sparkles, outdoors, night street with lamp posts and shop windows on right side, warm lights, bokeh, starry sky, white oversized t-shirt, short sleeves, grey shorts, sandals, full background, very aesthetic, masterpiece, no text
```

## 起動時の注意書きの絵

### `notice`　お水で乾杯

コミカルな漫画調。キャラクタープロンプト、位置（x 0.255 / y 0.498）、共通の除外プロンプトはタイトルの絵と同じ。文章は右側に重なる。

シード 3032558312

```
solo, {{comedy}}, {{thick outlines}}, flat color, bright vivid colors, {{exaggerated expression}}, wide shot, sitting on floor, wooden floor, pink rug, {{holding glass of water up high}}, {hand on own hip}, {{smug}}, doyagao, closed eyes, wide open mouth, fang, proud, sparkle, emphasis lines, colorful background, simple cozy room, water pitcher on floor, red wine bottle on floor, white oversized t-shirt, short sleeves, grey shorts, barefoot, full background, very aesthetic, masterpiece, no text
```

除外の追加:

```
off shoulder, animal nose, snout, :3, table, chair, board game, speech bubble, signboard, melting, deformed
```

`sitting on floor` を指定したが、絵は立ちポーズになった。保存時にアルファは捨てて、不透明にしている。
